import {
  AdminBrowserSession,
  ApiError,
  apiRequest,
  clearAdminAccessToken,
  refreshAdminAccessToken,
  setAdminAccessToken,
} from '../../platform/api/client';
import { AdminPermission } from './adminPermissions';

export type AdminUser = {
  id: string;
  name: string;
  phone: string | null;
  email: string | null;
  role: string;
  adminRole: 'SUPER_ADMIN' | 'OPERATIONS' | 'MODERATOR' | 'SUPPORT' | null;
  adminPermissions: AdminPermission[];
  status: string;
  avatarUrl?: string | null;
  createdAt?: string;
  updatedAt?: string;
};

export type OtpDeliveryStatus =
  | 'LOCAL_DEV'
  | 'DELIVERED'
  | 'PENDING'
  | 'UNCERTAIN';

export type AdminLoginChallenge = {
  mfaRequired: true;
  challengeToken: string;
  expiresAt: string;
  delivery: 'LOCAL_DEV' | 'WHATSAPP';
  deliveryStatus: OtpDeliveryStatus;
  /** Present only when the backend itself is in local development OTP mode. */
  code?: string;
};

export type AdminPasswordResetChallenge = {
  accepted: true;
  challengeToken: string;
  expiresAt: string;
  retryAfterSeconds: number;
  deliveryStatus: OtpDeliveryStatus;
};

type AdminPasswordResetVerification = {
  verified: true;
  expiresAt: string;
};

type AdminPasswordResetResult = {
  reset: true;
};

type AdminSession = AdminBrowserSession<AdminUser>;

/**
 * Starts admin sign-in. A device remembered after a code-verified sign-in
 * gets the session straight away ({ user }); otherwise a WhatsApp code
 * challenge is returned.
 */
export async function startAdminLogin(
  phone: string,
  password: string,
): Promise<AdminLoginChallenge | { user: AdminUser }> {
  let response: AdminLoginChallenge | (AdminSession & { mfaRequired: false });
  try {
    response = await apiRequest<
      AdminLoginChallenge | (AdminSession & { mfaRequired: false })
    >('/api/v1/auth/admin/login', {
      method: 'POST',
      auth: false,
      body: { phone, password },
    });
  } catch (error) {
    throw mapLoginError(error);
  }
  if (response.mfaRequired === false) {
    return { user: acceptAdminSession(response) };
  }
  try {
    if (
      response.mfaRequired !== true ||
      !/^[a-f0-9]{64}$/.test(response.challengeToken) ||
      !isOtpDeliveryStatus(response.deliveryStatus)
    ) {
      throw new Error('لم نتمكن من بدء التحقق بخطوتين');
    }
    return response;
  } catch (error) {
    throw mapLoginError(error);
  }
}

/** RA-AD-11 (D97): the browser is remembered only when the admin asks. */
export async function completeAdminLogin(
  challengeToken: string,
  code: string,
  rememberDevice = false,
) {
  let response: AdminSession;
  try {
    response = await apiRequest<AdminSession>('/api/v1/auth/admin/login/complete', {
      method: 'POST',
      auth: false,
      body: { challengeToken, code, ...(rememberDevice ? { rememberDevice: true } : {}) },
    });
  } catch (error) {
    throw mapMfaError(error);
  }

  return acceptAdminSession(response);
}

export async function requestAdminPasswordReset(
  phone: string,
): Promise<AdminPasswordResetChallenge> {
  try {
    const response = await apiRequest<AdminPasswordResetChallenge>(
      '/api/v1/auth/admin/password-reset/request',
      {
        method: 'POST',
        auth: false,
        body: { phone },
      },
    );
    if (
      response.accepted !== true ||
      !/^[a-f0-9]{64}$/.test(response.challengeToken) ||
      !Number.isFinite(Date.parse(response.expiresAt)) ||
      !Number.isInteger(response.retryAfterSeconds) ||
      response.retryAfterSeconds < 0 ||
      !isOtpDeliveryStatus(response.deliveryStatus)
    ) {
      throw new Error('لم نتمكن من بدء استعادة كلمة المرور');
    }
    return response;
  } catch (error) {
    throw mapPasswordResetRequestError(error);
  }
}

function isOtpDeliveryStatus(value: unknown): value is OtpDeliveryStatus {
  return (
    value === 'LOCAL_DEV' ||
    value === 'DELIVERED' ||
    value === 'PENDING' ||
    value === 'UNCERTAIN'
  );
}

/** Step 1: proves the WhatsApp code; the password can then be chosen calmly. */
export async function verifyAdminPasswordReset(
  challengeToken: string,
  code: string,
): Promise<void> {
  try {
    const response = await apiRequest<AdminPasswordResetVerification>(
      '/api/v1/auth/admin/password-reset/verify',
      {
        method: 'POST',
        auth: false,
        body: { challengeToken, code },
      },
    );
    if (response.verified !== true) {
      throw new Error('لم نتمكن من التحقق من الرمز');
    }
  } catch (error) {
    throw mapPasswordResetVerifyError(error);
  }
}

/** Step 2: sets the new password on the verified recovery. */
export async function confirmAdminPasswordReset(
  challengeToken: string,
  newPassword: string,
): Promise<void> {
  try {
    const response = await apiRequest<AdminPasswordResetResult>(
      '/api/v1/auth/admin/password-reset/confirm',
      {
        method: 'POST',
        auth: false,
        body: { challengeToken, newPassword },
      },
    );
    if (response.reset !== true) {
      throw new Error('لم نتمكن من تغيير كلمة المرور');
    }
    clearAdminAccessToken();
  } catch (error) {
    throw mapPasswordResetConfirmError(error);
  }
}

export async function restoreAdminSession(): Promise<AdminUser> {
  const response = await refreshAdminAccessToken<AdminUser>();
  return acceptAdminSession(response);
}

/**
 * RA-AD-06: out only when the server says so. A logout it never got (no
 * answer, a server error) leaves the refresh cookie and the session on this
 * browser, so it fails and the panel stays signed in, saying why; a session
 * the server no longer knows (401) is already out.
 */
export async function logoutAdmin(): Promise<void> {
  try {
    await apiRequest('/api/v1/auth/admin/logout', { method: 'POST', auth: false });
  } catch (error) {
    if (!(error instanceof ApiError && error.status === 401)) throw error;
  }
  clearAdminAccessToken();
}

function acceptAdminSession(response: AdminSession): AdminUser {
  if (response.user?.role !== 'ADMIN') {
    clearAdminAccessToken();
    throw new Error('ليس لديك صلاحية الدخول إلى لوحة الإدارة');
  }
  if (!response.accessToken) {
    clearAdminAccessToken();
    throw new Error('لم نتمكن من الاتصال بالخادم');
  }
  setAdminAccessToken(response.accessToken);
  return response.user;
}

function mapLoginError(error: unknown): Error {
  if (error instanceof ApiError) {
    if (isOtpDeliveryUnavailable(error)) {
      return new Error(otpDeliveryUnavailableMessage);
    }
    if (error.status === 401 || error.status === 400) {
      return new Error('بيانات الدخول غير صحيحة');
    }
    if (error.status === 429) {
      // The admin route answers 429 for repeated wrong passwords and also
      // while the one-minute gap between two WhatsApp codes is running.
      return new Error('انتظر دقيقة ثم أعد المحاولة.');
    }
    return new Error('لم يكمل الخادم الطلب. أعد المحاولة بعد قليل.');
  }
  if (error instanceof Error && error.message === 'لم نتمكن من بدء التحقق بخطوتين') {
    return error;
  }
  return new Error('لم نتمكن من الاتصال بالخادم');
}

function mapMfaError(error: unknown): Error {
  if (error instanceof ApiError && isOtpDeliveryUnavailable(error)) {
    return new Error(otpDeliveryUnavailableMessage);
  }
  if (error instanceof ApiError && [400, 401, 409].includes(error.status ?? 0)) {
    return new Error('رمز التحقق غير صحيح أو انتهت صلاحيته');
  }
  if (error instanceof ApiError && error.status === 429) {
    return new Error('محاولات تحقق كثيرة. انتظر قليلًا ثم أعد المحاولة.');
  }
  return new Error('لم نتمكن من إكمال التحقق. أعد المحاولة.');
}

function mapPasswordResetRequestError(error: unknown): Error {
  if (error instanceof ApiError && isOtpDeliveryUnavailable(error)) {
    return new Error(otpDeliveryUnavailableMessage);
  }
  if (error instanceof ApiError && error.status === 429) {
    return new Error('طلبات استعادة كثيرة. انتظر قليلًا ثم أعد المحاولة.');
  }
  if (error instanceof ApiError && error.status === 400) {
    return new Error('تحقق من رقم الجوال ثم أعد المحاولة.');
  }
  if (error instanceof ApiError) {
    return new Error('لم يكمل الخادم الطلب. أعد المحاولة بعد قليل.');
  }
  if (
    error instanceof Error &&
    error.message === 'لم نتمكن من بدء استعادة كلمة المرور'
  ) {
    return error;
  }
  return new Error('لم نتمكن من الاتصال بالخادم');
}

function mapPasswordResetVerifyError(error: unknown): Error {
  if (
    error instanceof ApiError &&
    [400, 401, 409].includes(error.status ?? 0)
  ) {
    return new Error('رمز الاستعادة غير صحيح أو انتهت صلاحيته.');
  }
  if (error instanceof ApiError && error.status === 429) {
    return new Error('محاولات تحقق كثيرة. انتظر قليلًا ثم ابدأ طلبًا جديدًا.');
  }
  if (error instanceof ApiError) {
    return new Error('لم يكمل الخادم الطلب. أعد المحاولة بعد قليل.');
  }
  if (error instanceof Error && error.message === 'لم نتمكن من التحقق من الرمز') {
    return error;
  }
  return new Error('لم نتمكن من الاتصال بالخادم');
}

function mapPasswordResetConfirmError(error: unknown): Error {
  if (
    error instanceof ApiError &&
    [400, 401, 409].includes(error.status ?? 0)
  ) {
    return new Error('انتهت مهلة تعيين كلمة المرور. ابدأ طلب استعادة جديدًا.');
  }
  if (error instanceof ApiError && error.status === 429) {
    return new Error('محاولات تحقق كثيرة. انتظر قليلًا ثم ابدأ طلبًا جديدًا.');
  }
  if (error instanceof ApiError) {
    return new Error('لم يكمل الخادم الطلب. أعد المحاولة بعد قليل.');
  }
  if (
    error instanceof Error &&
    error.message === 'لم نتمكن من تغيير كلمة المرور'
  ) {
    return error;
  }
  return new Error('لم نتمكن من الاتصال بالخادم');
}

const otpDeliveryUnavailableMessage =
  'خدمة رمز التحقق غير متاحة الآن. أعد المحاولة بعد قليل.';

// D160: OTP_CHANNEL_UNAVAILABLE is the WhatsApp channel down on the server's
// side (nothing sent or spent); the same words fit both.
function isOtpDeliveryUnavailable(error: ApiError): boolean {
  return (
    error.code === 'OTP_DELIVERY_UNAVAILABLE' ||
    error.code === 'OTP_CHANNEL_UNAVAILABLE'
  );
}
