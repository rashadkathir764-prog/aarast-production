import { HttpException, HttpStatus } from '@nestjs/common';
import { OTP_COPY } from '../../../shared-kernel/copy/otp.ar';

export const AuthErrorCode = {
  INVALID_CREDENTIALS: 'INVALID_CREDENTIALS',
  PHONE_VERIFICATION_REQUIRED: 'PHONE_VERIFICATION_REQUIRED',
  ACCOUNT_ALREADY_EXISTS: 'ACCOUNT_ALREADY_EXISTS',
  ADMIN_APP_PASSWORD_ALREADY_SET: 'ADMIN_APP_PASSWORD_ALREADY_SET',
  ADMIN_APP_PASSWORD_REQUIRED: 'ADMIN_APP_PASSWORD_REQUIRED',
  OTP_INVALID_OR_EXPIRED: 'OTP_INVALID_OR_EXPIRED',
  ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF: 'ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF',
  ACCOUNT_DISABLED_AFTER_PHONE_PROOF: 'ACCOUNT_DISABLED_AFTER_PHONE_PROOF',
  INVITE_NOT_FOUND_FOR_PHONE: 'INVITE_NOT_FOUND_FOR_PHONE',
  INVITE_ACCOUNT_SETUP_REQUIRED: 'INVITE_ACCOUNT_SETUP_REQUIRED',
  ADMIN_RESET_INVALID_OR_EXPIRED: 'ADMIN_RESET_INVALID_OR_EXPIRED',
  OTP_DELIVERY_UNAVAILABLE: 'OTP_DELIVERY_UNAVAILABLE',
  OTP_CHANNEL_UNAVAILABLE: 'OTP_CHANNEL_UNAVAILABLE',
} as const;

export type AuthErrorCode = (typeof AuthErrorCode)[keyof typeof AuthErrorCode];

/**
 * A stable auth error body `{ statusCode, code, message }`. `details` adds
 * top-level fields the client acts on (for example `phoneProof`); it can
 * never replace the three fixed fields.
 */
export function authError(
  statusCode: HttpStatus,
  code: AuthErrorCode,
  message: string,
  details: Record<string, unknown> = {},
): HttpException {
  return new HttpException({ ...details, statusCode, code, message }, statusCode);
}

// The WhatsApp channel cannot tell a number without WhatsApp from a channel
// outage, so the message names both causes the user can act on.
export const OTP_DELIVERY_UNAVAILABLE_MESSAGE =
  'لم نتمكن من إرسال الرمز على واتساب. يجب أن يكون الرقم صحيحًا وعليه واتساب، والمحاولة مجددًا تنجح غالبًا.';

export function otpDeliveryUnavailableError(): HttpException {
  return authError(
    HttpStatus.SERVICE_UNAVAILABLE,
    AuthErrorCode.OTP_DELIVERY_UNAVAILABLE,
    OTP_DELIVERY_UNAVAILABLE_MESSAGE,
  );
}

/**
 * D160 step 2: the channel is down on our side (its breaker is open, or the
 * message was certainly not attempted). Nothing was sent, no quota was
 * spent, and the request ended none of the number's codes (one it replaced
 * is given back while it lives). Unlike
 * OTP_DELIVERY_UNAVAILABLE it does not end the code the phone was waiting
 * for. Identical for every number, so it reveals nothing about accounts.
 */
export function otpChannelUnavailableError(retryAfterSeconds?: number): HttpException {
  return authError(
    HttpStatus.SERVICE_UNAVAILABLE,
    AuthErrorCode.OTP_CHANNEL_UNAVAILABLE,
    OTP_COPY.channelUnavailable,
    retryAfterSeconds === undefined ? {} : { retryAfterSeconds },
  );
}
