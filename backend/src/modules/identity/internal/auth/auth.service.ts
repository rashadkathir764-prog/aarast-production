import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpStatus,
  Inject,
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
  HttpException,
  UnauthorizedException,
} from "@nestjs/common";
import { JwtService } from "@nestjs/jwt";
import {
  MESSAGING_REALTIME_PORT,
  MessagingRealtimePort,
} from "../../../messaging/public/messaging-realtime.port";
import {
  COLLABORATION_PERMISSION_PORT,
  type CollaborationPermissionPort,
} from "../../../collaboration/public/collaboration-permission.port";
import type { AuthenticatedUser } from "../../public/identity-session.types";
import {
  IdentityAuthPort,
  InviteOtpVerifyInput,
  OtpDispatchContext,
} from "../../public/identity-auth.port";
import {
  AuthSessionScope,
  NotificationPriority,
  NotificationType,
  OtpCode,
  OtpPurpose,
  Prisma,
  User,
  UserRole,
  UserStatus,
} from "@prisma/client";
import * as bcryptjs from "bcryptjs";
import { createHash, randomBytes } from "crypto";
import {
  otpDeliveryOutcomesTotal,
  otpRequestsTotal,
  otpVerificationsTotal,
} from "../../../../platform/observability/metrics";
import { PhoneNormalizer } from "../../../../shared-kernel/phone/phone-normalizer";
import { runSerializableTransaction } from "../../../../platform/database/serializable-transaction";
import { PrismaService } from "../../../../platform/database/prisma.service";
import { RegisterDto } from "../../api/auth-dto/register.dto";
import { CompleteRegistrationDto } from "../../api/auth-dto/complete-registration.dto";
import { LoginDto } from "../../api/auth-dto/login.dto";
import { RequestOtpDto } from "../../api/auth-dto/request-otp.dto";
import { VerifyOtpDto } from "../../api/auth-dto/verify-otp.dto";
import { LogoutDto } from "../../api/auth-dto/logout.dto";
import { RefreshDto } from "../../api/auth-dto/refresh.dto";
import { SetPasswordDto } from "../../api/auth-dto/set-password.dto";
import { PasswordResetRequestDto } from "../../api/auth-dto/password-reset-request.dto";
import { PasswordResetConfirmDto } from "../../api/auth-dto/password-reset-confirm.dto";
import { AdminPasswordResetRequestDto } from "../../api/auth-dto/admin-password-reset-request.dto";
import { AdminPasswordResetConfirmDto } from "../../api/auth-dto/admin-password-reset-confirm.dto";
import { AdminPasswordResetVerifyDto } from "../../api/auth-dto/admin-password-reset-verify.dto";
import {
  adminTrustedDeviceTokenHash,
  isAdminTrustedDeviceRecord,
  issueAdminTrustedDevice,
} from "./admin-trusted-device";
import { JwtPayload } from "../../public/jwt-payload.interface";
import { isPhoneProofFor, signPhoneProof } from "./phone-proof";
import {
  DevEchoOtpChannel,
  generateProductionOtpCode,
  OtpChannel,
} from "./otp-channel";
import {
  type OtpDeliveryResult,
  OtpDeliveryNotAttemptedError,
  OtpDeliveryUncertainError,
  otpValidMinutes,
} from "../../../../platform/otp-transport/otp-delivery";
import { OpenWaOtpChannel } from "../../../../platform/otp-transport/openwa-otp.channel";
import type { BreakerAdmission } from "../../../../platform/otp-transport/channel-circuit-breaker";
import {
  openWaCircuitBreaker,
  openWaDeliveryMonitor,
} from "../../../../platform/otp-transport/openwa-channel-health";
import { WhatsAppOtpChannel } from "../../../../platform/otp-transport/whatsapp-otp.channel";
import {
  createOpaqueTokenValue,
  createRefreshTokenValue,
  hashRefreshToken,
  isRefreshTokenForScope,
  REFRESH_REUSE_GRACE_MS,
  refreshTokenExpiry,
  RefreshTokenScope,
} from "./refresh-token-policy";
import { SafeUser } from "../../public/safe-user";
import { toSafeUser } from "../safe-user.presenter";
import {
  LoginThrottleRealm,
  LoginThrottleService,
} from "./login-throttle.service";
import {
  OtpDispatchQuotaService,
  type OtpQuotaReceipt,
} from "./otp-dispatch-quota.service";
import {
  authError,
  AuthErrorCode,
  otpChannelUnavailableError,
  otpDeliveryUnavailableError,
} from "../../public/auth-error";
import {
  lockUserLifecycleRowsForUpdateInTransaction,
} from "../../public/user-lifecycle-lock";
import {
  enqueuePushInstallationsReleased,
  enqueueUserSessionsRevoked,
} from "../../../../platform/outbox/realtime-revocation";
import { AccountMethodsRepository, type AccountMethod, type AdminAccountMethod } from "../../infrastructure/account-methods.repository";
import type { AccountProviderDto } from "../../api/auth-dto/account-methods.dto";
import { accountEmailEnabled, accountEmailUnavailable, checkAccountEmailTransport, sendAccountEmailCode } from "./account-email-transport";
import { accountProviders, verifyAccountProvider } from "./account-provider";
import { adminFirebaseOptions, invalidAdminMethod, verifyAdminFederatedCredential } from "./admin-account-provider";
import { canStartAccountSession, emailCodeDigest, emailCodeKey, emailCodeSecret, normalizeSignInEmail } from "./account-sign-in-policy";
import {
  NOTIFICATIONS_PORT,
  type NotificationsPort,
} from "../../../notifications/public/notifications.port";
import { requestAppleRevocationInTransaction } from "./apple-revocation";
import {
  SIGN_IN_COPY,
  type AccountEmailCodeUse,
  type SignInMethodName,
} from "../../../../shared-kernel/copy/sign-in.ar";
import { noticeRoutes } from "../../../../shared-kernel/routes/notification-routes";
import { AuthUserRepository } from "../../infrastructure/auth-user.repository";
import { AuthOtpRepository, type OtpClaimResult } from "../../infrastructure/auth-otp.repository";
import { AuthChallengeRepository } from "../../infrastructure/auth-challenge.repository";
import { AuthSessionRepository, type LockedRefreshTokenRow, type LockedRefreshTokenFamily } from "../../infrastructure/auth-session.repository";
import { AdminTrustedDeviceRepository } from "../../infrastructure/admin-trusted-device.repository";
import type { IdentityTransientDeliveryAdapter } from "../identity-transient-delivery.adapter";
import { IDENTITY_TRANSIENT_DELIVERY_IMPLEMENTATION } from "../identity-transient-delivery.internal.module";
import { PHONE_CHANGED_NOTICE } from "./phone-change-notice";
import {
  hashOtpCode,
  hashPassword,
  passwordHashNeedsUpgrade,
} from "./password-hash";

export interface AuthResponse {
  user: SafeUser;
  accessToken: string;
  refreshToken: string;
  refreshTokenExpiresAt: Date;
  /** Set on a code-verified admin sign-in: the browser remembers this device. */
  adminTrustedDevice?: { token: string; expiresAt: Date };
}

/**
 * `POST /auth/register/complete`. A phone that already has an activated
 * application account is signed in by its valid sign-up code instead of being
 * refused: `existingAccount` is true and the account's name and password are
 * left as they were. A new account answers `existingAccount: false`.
 */
export interface RegistrationAuthResponse extends AuthResponse {
  existingAccount: boolean;
}

/** Admin sign-in from a remembered device: password only, no code. */
export interface AdminLoginTrustedResponse {
  mfaRequired: false;
  auth: AuthResponse;
}

export interface OtpRequestResponse {
  phone: string;
  purpose: OtpPurpose;
  expiresAt: Date;
  delivery: "LOCAL_DEV" | "WHATSAPP";
  deliveryStatus: "LOCAL_DEV" | "DELIVERED" | "PENDING" | "UNCERTAIN";
  code?: string;
  message?: string;
}

interface IssuedOtpResponse extends OtpRequestResponse {
  otpId: string;
}

export interface RegistrationPendingResponse extends OtpRequestResponse {
  registrationPending: true;
}

export interface OtpVerifyResponse {
  verified: true;
  phone: string;
  purpose: OtpPurpose;
  user?: SafeUser;
  accessToken?: string;
  refreshToken?: string;
  refreshTokenExpiresAt?: Date;
}

export interface AdminLoginPendingResponse {
  mfaRequired: true;
  challengeToken: string;
  expiresAt: Date;
  delivery: "LOCAL_DEV" | "WHATSAPP";
  deliveryStatus: "LOCAL_DEV" | "DELIVERED" | "PENDING" | "UNCERTAIN";
  code?: string;
}

export interface AdminPasswordResetPendingResponse {
  accepted: true;
  challengeToken: string;
  expiresAt: Date;
  retryAfterSeconds: number;
  deliveryStatus: "LOCAL_DEV" | "DELIVERED" | "PENDING" | "UNCERTAIN";
}

type RegistrationResult =
  | { auth: RegistrationAuthResponse }
  | { error: ReturnType<typeof authError> }
  | { otpInvalid: true };

type PasswordResetResult =
  | { reset: true; userId: string }
  | { error: ReturnType<typeof authError> }
  | { otpInvalid: true };

type InviteOtpVerificationResult =
  | { auth: AuthResponse }
  | { error: ReturnType<typeof authError> }
  | { otpInvalid: true };

interface OtpChannelSelection {
  channel: OtpChannel;
  generateCode: () => string;
}

/**
 * The longest an OTP request's HTTP answer waits for the channel's delivery
 * receipt. OpenWA answers only after WhatsApp confirms the device received the
 * message, which can take longer than a phone keeps a request open. Past this
 * bound the code is reported as possibly delivered (UNCERTAIN) and the receipt
 * is recorded in the background when it lands.
 */
export const OTP_DELIVERY_RESPONSE_BOUND_MS = 4_000;

/** How a channel's delivery attempt ended, once it ended. */
type SettledOtpDelivery =
  | { outcome: "sent"; result: OtpDeliveryResult }
  | { outcome: "uncertain" }
  | { outcome: "rejected" }
  | { outcome: "not_attempted" };

/** Turns a channel's attempt into an outcome; the returned promise never rejects. */
function settleOtpDelivery(
  attempt: Promise<OtpDeliveryResult>,
): Promise<SettledOtpDelivery> {
  return attempt.then(
    (result): SettledOtpDelivery => ({ outcome: "sent", result }),
    (error: unknown): SettledOtpDelivery =>
      error instanceof OtpDeliveryUncertainError
        ? { outcome: "uncertain" }
        : error instanceof OtpDeliveryNotAttemptedError
          ? { outcome: "not_attempted" }
          : { outcome: "rejected" },
  );
}

/**
 * D160 step 2: what a code request has settled before its code exists, in
 * this order: the channel, its breaker (a refusal there spends nothing and
 * ends no code), then the quota, kept as a receipt to give back if the
 * message is never attempted.
 */
interface OtpDispatch {
  selection: OtpChannelSelection;
  /** Through OpenWA: the channel with a breaker and a monitor. */
  monitored: boolean;
  /** Ends the breaker's admission; does nothing once an outcome was recorded. */
  release: () => void;
  quota: OtpQuotaReceipt | null;
}

/** The code just issued, and the live code it replaced (and when), if any. */
interface IssuedOtpRecord {
  otpId: string;
  replacedOtpId: string | null;
  phone: string;
  purpose: OtpPurpose;
  planInviteId: string | null;
  replacedAt: Date;
}

/** The outcome if it settles within the bound, otherwise null. */
async function withinOtpResponseBound(
  delivery: Promise<SettledOtpDelivery>,
): Promise<SettledOtpDelivery | null> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const bound = new Promise<null>((resolve) => {
    timer = setTimeout(() => resolve(null), OTP_DELIVERY_RESPONSE_BOUND_MS);
  });
  try {
    return await Promise.race([delivery, bound]);
  } finally {
    clearTimeout(timer);
  }
}

/** D139: the methods `POST /auth/methods/remove` takes, by their column. */
const ACCOUNT_METHOD_FIELDS = {
  google: "googleSubject",
  apple: "appleSubject",
  email: "loginEmail",
} as const satisfies Record<string, AccountMethod>;

const METHOD_NAMES: Readonly<Record<AccountMethod, SignInMethodName>> = {
  googleSubject: "google",
  appleSubject: "apple",
  loginEmail: "email",
};

function methodNameOf(method: AccountMethod): SignInMethodName {
  return METHOD_NAMES[method];
}

/** D139: a number is one of the account's ways in once it is verified. */
function hasVerifiedPhone(user: User): user is User & { phone: string } {
  return user.phone !== null && user.phoneVerifiedAt !== null;
}

/**
 * When a change of sign-in methods needs the session's sign-in of the last
 * 10 minutes. `unlessPhone`: an account with a verified number proves each
 * change by the `ACCOUNT_METHOD` code to that number, a fresh proof of
 * holding it (the number is its sign-in factor, D75), so the session's age
 * does not matter; an account without one has its recent sign-in alone.
 * `always`: the first number of an account without one. `never`: the
 * confirmation that renews the sign-in itself.
 */
type AccountMethodsRecency = "always" | "unlessPhone" | "never";

function signInMethodCount(user: User): number {
  return [
    hasVerifiedPhone(user),
    user.googleSubject !== null,
    user.appleSubject !== null,
    user.loginEmail !== null,
  ].filter(Boolean).length;
}

@Injectable()
export class AuthService implements IdentityAuthPort, OnModuleInit, OnModuleDestroy {
  private readonly accountMethods = new AccountMethodsRepository();
  private readonly users = new AuthUserRepository();
  private readonly otps = new AuthOtpRepository();
  private readonly challenges = new AuthChallengeRepository();
  private readonly sessions = new AuthSessionRepository();
  private readonly trustedDevices = new AdminTrustedDeviceRepository();
  private readonly logger = new Logger(AuthService.name);
  /** Deliveries still running after their request was answered. */
  private readonly lateOtpDeliveries = new Set<Promise<void>>();
  private static readonly otpDeliveryUncertainMessage =
    "قد يستغرق وصول الرمز لحظات. إذا وصلك الرمز فأدخله، وإن لم يصل فأعد الإرسال بعد انتهاء المهلة.";
  /** After the code is proven, the admin has this long to choose a password. */
  private static readonly adminResetPasswordWindowMs = 15 * 60_000;
  /** Compared when there is no password, at the passwords' cost (RA-BE-149). */
  private static readonly dummyPasswordHash =
    "$2b$12$PtFtxKzdM6q6s1u/HBnUmetEkF.BeoCfw0XZKNvOBGehCCiWLWw8q";
  /** Compared when there is no code, at the codes' cost (10). */
  private static readonly dummyOtpCodeHash =
    "$2b$10$jnsLrksGKUtGyEjkRk/CeO5zUi9WwfPpG6.bREun6R8yXlN85DEq6";

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwtService: JwtService,
    private readonly loginThrottle: LoginThrottleService,
    private readonly otpDispatchQuota: OtpDispatchQuotaService,
    @Inject(MESSAGING_REALTIME_PORT)
    private readonly realtime: MessagingRealtimePort,
    @Inject(COLLABORATION_PERMISSION_PORT)
    private readonly collaboration: CollaborationPermissionPort,
    // RA-BE-141: the WhatsApp notice to the number an account left, on the
    // WhatsApp messages' own daily budget. Identity's own adapter, reached by
    // the one token its internal module exports (R6); the public port stays
    // Collaboration's.
    @Inject(IDENTITY_TRANSIENT_DELIVERY_IMPLEMENTATION)
    private readonly transientDelivery: IdentityTransientDeliveryAdapter,
    // D139 (5): the account's owner is told of each sign-in method linked
    // or removed, through Notifications' own port.
    @Inject(NOTIFICATIONS_PORT)
    private readonly notifications: NotificationsPort,
  ) {}

  /**
   * Lets every delivery that outlived its HTTP answer finish its bookkeeping
   * before the database connection closes. Each one is bounded by its
   * channel's own request timeout.
   */
  /** The mail server's login is checked once at start: a refusal hides the email way. */
  onModuleInit(): void {
    void checkAccountEmailTransport();
  }

  async onModuleDestroy(): Promise<void> {
    await Promise.allSettled([...this.lateOtpDeliveries]);
  }

  accountSignInOptions() {
    return { ...accountProviders(), email: accountEmailEnabled() };
  }

  async signInWithAccountProvider(input: AccountProviderDto) {
    const verified = await verifyAccountProvider(input);
    try {
      return await this.completeMethodSignIn(verified.method, verified.subject, {
        displayName: verified.name,
        appleRevocationCredential: verified.revocationCredential,
        verifiedGoogleEmail: verified.verifiedEmail,
      });
    } catch (error) {
      await this.revokeUnkeptAppleCredential(verified.revocationCredential);
      throw error;
    }
  }

  /**
   * `GET /auth/methods/linked` (D139): the account's sign-in methods. The
   * number counts once it is verified; an email is the account's own
   * mailbox, so it is said. An administrator's application identity has
   * its number only (its other methods are the administration's).
   */
  async linkedAccountMethods(currentUser: AuthenticatedUser) {
    const user = await this.users.findById(this.prisma, currentUser.id);
    if (!user || user.status !== UserStatus.ACTIVE) throw this.accountSignInAgain();
    const administrator = user.role === UserRole.ADMIN;
    return {
      phone: user.phoneVerifiedAt ? user.phone : null,
      google: !administrator && user.googleSubject !== null,
      apple: !administrator && user.appleSubject !== null,
      email: administrator ? null : user.loginEmail,
    };
  }

  /**
   * `POST /auth/methods/proof/code` (D139 (5)): a WhatsApp code to the
   * account's own number, the proof a sign-in method is linked or removed
   * by its holder and not by whoever holds a signed-in phone.
   */
  async requestAccountMethodProofCode(
    currentUser: AuthenticatedUser,
    context: OtpDispatchContext = {},
  ): Promise<OtpRequestResponse> {
    // The code itself is the proof, whatever the session's age; an account
    // without a number is told so at once.
    const user = await this.accountMethodsUser(this.prisma, currentUser, "never");
    if (!hasVerifiedPhone(user)) {
      throw new ConflictException({
        statusCode: 409, code: "ACCOUNT_HAS_NO_PHONE", message: SIGN_IN_COPY.accountHasNoPhone,
      });
    }
    const { otpId: _otpId, ...response } = await this.issueOtp(
      user.phone,
      OtpPurpose.ACCOUNT_METHOD,
      context,
    );
    return response;
  }

  /** `POST /auth/methods/provider`: links Google or Apple to the signed-in account. */
  async linkAccountProvider(
    currentUser: AuthenticatedUser,
    input: AccountProviderDto,
    phoneCode?: string,
  ): Promise<{ linked: true }> {
    // The proof is asked before Apple's code is redeemed: a refusal here
    // leaves no fresh Apple credential behind.
    this.assertAccountMethodProofGiven(
      await this.accountMethodsUser(this.prisma, currentUser, "unlessPhone"),
      phoneCode,
    );
    const verified = await verifyAccountProvider(input);
    let outcome: "linked" | "invalid";
    try {
      outcome = await this.withAccountMethodTransaction(async (tx) => {
        const user = await this.accountMethodsUser(tx, currentUser, "unlessPhone");
        const proof = await this.claimAccountMethodProof(tx, user, phoneCode);
        if (proof.outcome === "invalid") return "invalid" as const;
        if (await this.linkVerifiedMethod(tx, user, verified.method, verified.subject, verified.revocationCredential)) {
          await this.tellAccountMethodChange(tx, user.id, "linked", methodNameOf(verified.method));
        }
        return "linked" as const;
      });
    } catch (error) {
      await this.revokeUnkeptAppleCredential(verified.revocationCredential);
      throw error;
    }
    if (outcome === "invalid") {
      await this.revokeUnkeptAppleCredential(verified.revocationCredential);
      throw this.otpInvalid();
    }
    return { linked: true };
  }

  async requestAccountEmailCode(
    emailInput: string,
    scope: "login" | "delete" | AuthenticatedUser,
    context: OtpDispatchContext,
  ) {
    if (!accountEmailEnabled()) throw accountEmailUnavailable();
    const email = normalizeSignInEmail(emailInput);
    if (typeof scope === "string") {
      return this.issueAccountEmailCode(email, scope, scope, context);
    }
    const user = await this.accountMethodsUser(this.prisma, scope, "unlessPhone");
    return this.issueAccountEmailCode(email, "link", `link:${user.id}`, context);
  }

  /** [use] counts the code against its own allowance; [scope] keys its challenge. */
  private async issueAccountEmailCode(
    email: string,
    use: AccountEmailCodeUse,
    scope: string,
    context: OtpDispatchContext,
  ) {
    await this.otpDispatchQuota.consumeEmail(email, use, context);
    return this.sendAccountEmailChallenge(email, use, scope);
  }

  private async sendAccountEmailChallenge(email: string, use: AccountEmailCodeUse, scope: string) {
    const secret = emailCodeSecret();
    const now = new Date();
    const expiresAt = new Date(now.getTime() + 10 * 60_000);
    const key = emailCodeKey(secret, email, scope);
    const code = generateProductionOtpCode();
    const digest = emailCodeDigest(secret, key, code);
    const ready = await runSerializableTransaction(this.prisma, (tx) =>
      this.accountMethods.issueChallenge(tx, key, digest, now, expiresAt));
    if (!ready) {
      throw new HttpException(
        { statusCode: 429, code: "AUTH_EMAIL_CODE_LIMIT", message: SIGN_IN_COPY.emailCodeWait },
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    const deliveryStatus = await sendAccountEmailCode(email, code, use);
    return { expiresAt, deliveryStatus };
  }

  async signInWithEmail(emailInput: string, code: string) {
    const email = normalizeSignInEmail(emailInput);
    return this.completeMethodSignIn("loginEmail", email, { emailCode: code });
  }

  /** `POST /auth/methods/email/verify`: the mailbox's code links it to the signed-in account. */
  async linkAccountEmail(
    currentUser: AuthenticatedUser,
    emailInput: string,
    code: string,
    phoneCode?: string,
  ): Promise<{ linked: true }> {
    const email = normalizeSignInEmail(emailInput);
    this.assertAccountMethodProofGiven(
      await this.accountMethodsUser(this.prisma, currentUser, "unlessPhone"),
      phoneCode,
    );
    const linked = await this.withAccountMethodTransaction(async (tx) => {
      const user = await this.accountMethodsUser(tx, currentUser, "unlessPhone");
      const now = new Date();
      // The number's code is claimed first, so a guess at it counts
      // whatever the mailbox's code says (as `confirmPhoneChange`).
      const proof = await this.claimAccountMethodProof(tx, user, phoneCode, now);
      if (proof.outcome === "invalid") return false;
      if (!(await this.claimAccountEmail(tx, email, code, `link:${user.id}`))) {
        // The number's proof holds for the mailbox code's retry.
        if (proof.outcome === "verified") await this.otps.releaseClaim(tx, proof.otpId, now);
        return false;
      }
      if (await this.linkVerifiedMethod(tx, user, "loginEmail", email)) {
        await this.tellAccountMethodChange(tx, user.id, "linked", "email");
      }
      return true;
    });
    if (!linked) throw this.otpInvalid();
    return { linked: true };
  }

  /**
   * `POST /auth/methods/remove` (D139 (5)): removes Google, Apple or the
   * email from the signed-in account, never its last way in (the verified
   * number is one). Apple's access is revoked; every other session of the
   * account ends and this one stays.
   */
  async removeAccountMethod(
    currentUser: AuthenticatedUser,
    method: "google" | "apple" | "email",
    phoneCode?: string,
  ): Promise<{ removed: boolean }> {
    const field = ACCOUNT_METHOD_FIELDS[method];
    const sessionId = currentUser.sessionId;
    this.assertAccountMethodProofGiven(
      await this.accountMethodsUser(this.prisma, currentUser, "unlessPhone"),
      phoneCode,
    );
    const outcome = await this.withAccountMethodTransaction(async (tx) => {
      const user = await this.accountMethodsUser(tx, currentUser, "unlessPhone");
      if (user[field] === null) return { removed: false as const };
      if (signInMethodCount(user) <= 1) {
        throw new ConflictException({
          statusCode: 409, code: "ACCOUNT_LAST_METHOD", message: SIGN_IN_COPY.lastMethod,
        });
      }
      const now = new Date();
      const proof = await this.claimAccountMethodProof(tx, user, phoneCode, now);
      if (proof.outcome === "invalid") return { invalid: true as const };
      const appleCredential = field === "appleSubject" ? user.appleRevocationCredential : null;
      await this.accountMethods.unlink(tx, user.id, field);
      await requestAppleRevocationInTransaction(tx, appleCredential);
      const revoked = await this.sessions.revokeOtherActiveSessions(
        tx, user.id, AuthSessionScope.APPLICATION, sessionId!, now,
      );
      await this.tellAccountMethodChange(tx, user.id, "removed", method);
      return { removed: true as const, revoked };
    });
    if ("invalid" in outcome) throw this.otpInvalid();
    if (!outcome.removed) return { removed: false };
    for (const revoked of outcome.revoked) this.realtime.disconnectSession(revoked);
    return { removed: true };
  }

  /**
   * `POST /auth/methods/confirm` (D139 (5)): whoever holds this session
   * proves again that the account is theirs, by one of its own methods, and
   * this very session counts as signed in now. It opens no session and
   * creates no account; the user leaves nothing unsent behind.
   */
  async confirmAccountSignIn(
    currentUser: AuthenticatedUser,
    input:
      | { provider: AccountProviderDto["provider"]; credential: string; name?: string }
      | { email: string; code: string },
  ): Promise<{ confirmed: true }> {
    await this.accountMethodsUser(this.prisma, currentUser, "never");
    if ("provider" in input) {
      const verified = await verifyAccountProvider(input);
      let matched: boolean;
      try {
        matched = await runSerializableTransaction(this.prisma, async (tx) => {
          const user = await this.accountMethodsUser(tx, currentUser, "never");
          if (user[verified.method] !== verified.subject) return false;
          // Apple's newest credential replaces the kept one, as a sign-in does.
          if (verified.revocationCredential) {
            await this.accountMethods.link(tx, user.id, verified.method, verified.subject, verified.revocationCredential);
          }
          await this.renewAccountSignIn(tx, user.id, currentUser.sessionId!);
          return true;
        });
      } catch (error) {
        await this.revokeUnkeptAppleCredential(verified.revocationCredential);
        throw error;
      }
      if (!matched) {
        await this.revokeUnkeptAppleCredential(verified.revocationCredential);
        throw this.accountConfirmMismatch();
      }
      return { confirmed: true };
    }

    const email = normalizeSignInEmail(input.email);
    const outcome = await runSerializableTransaction(this.prisma, async (tx) => {
      const user = await this.accountMethodsUser(tx, currentUser, "never");
      // The code is claimed first, so a guess counts whoever's mailbox it is.
      if (!(await this.claimAccountEmail(tx, email, input.code, "login"))) return "invalid" as const;
      if (user.loginEmail !== email) return "mismatch" as const;
      await this.renewAccountSignIn(tx, user.id, currentUser.sessionId!);
      return "confirmed" as const;
    });
    if (outcome === "invalid") throw this.otpInvalid();
    if (outcome === "mismatch") throw this.accountConfirmMismatch();
    return { confirmed: true };
  }

  private async renewAccountSignIn(tx: Prisma.TransactionClient, userId: string, sessionId: string) {
    const renewed = await this.accountMethods.renewSignIn(tx, userId, sessionId, new Date());
    if (renewed.count !== 1) throw this.accountSignInAgain();
  }

  private accountConfirmMismatch() {
    return new ForbiddenException({
      statusCode: 403, code: "ACCOUNT_CONFIRM_MISMATCH", message: SIGN_IN_COPY.confirmMismatch,
    });
  }

  async claimWebDeletionEmailCode(emailInput: string, code: string): Promise<string> {
    const email = normalizeSignInEmail(emailInput);
    const userId = await runSerializableTransaction(this.prisma, async (tx) => {
      if (!(await this.claimAccountEmail(tx, email, code, "delete"))) return null;
      const user = await this.accountMethods.findAccount(tx, "loginEmail", email);
      return user?.role !== UserRole.ADMIN && user?.appAccountActivatedAt ? user.id : null;
    });
    if (!userId) throw this.otpInvalid();
    return userId;
  }

  /** `POST /auth/methods/phone/code`: the first number of an account that has none. */
  async requestFirstPhoneCode(currentUser: AuthenticatedUser, phone: string, context: OtpDispatchContext) {
    const user = await this.accountMethodsUser(this.prisma, currentUser, "always");
    if (user.phone) throw this.phoneAlreadyLinked();
    return this.requestPhoneChange(currentUser, phone, context);
  }

  /** `POST /auth/methods/phone/verify`: its code links the number. */
  async linkFirstPhone(currentUser: AuthenticatedUser, phoneInput: string, code: string) {
    const phone = PhoneNormalizer.normalizeRequired(phoneInput);
    let linked: boolean;
    try {
      linked = await runSerializableTransaction(this.prisma, async (tx) => {
        const user = await this.accountMethodsUser(tx, currentUser, "always");
        if (user.phone) throw this.phoneAlreadyLinked();
        const now = new Date();
        const claim = await this.claimOtpCodeInTransaction(tx, {
          phone, purpose: OtpPurpose.VERIFY_PHONE, code, now,
        });
        if (claim.outcome === "invalid") return false;
        // RA-BE-21: said only now, to whoever holds the number.
        await this.assertPhoneFree(tx, user.id, phone);
        const result = await this.users.changePhone(tx, user.id, phone, now);
        if (result.count !== 1) throw this.accountSignInAgain();
        await this.tellAccountMethodChange(tx, user.id, "linked", "phone");
        return true;
      });
    } catch (error) {
      // Another account took the number between the check and the write.
      if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") {
        throw this.phoneInUse();
      }
      throw error;
    }
    if (!linked) throw this.otpInvalid();
    return { linked };
  }

  private async claimAccountEmail(tx: Prisma.TransactionClient, email: string, code: string, scope: string) {
    const secret = emailCodeSecret();
    const key = emailCodeKey(secret, email, scope);
    return this.accountMethods.claimCode(tx, key, emailCodeDigest(secret, key, code), new Date());
  }

  private async completeMethodSignIn(
    method: AccountMethod,
    proof: string,
    options: {
      displayName?: string;
      emailCode?: string;
      appleRevocationCredential?: string;
      verifiedGoogleEmail?: string;
    },
  ) {
    const { appleRevocationCredential, verifiedGoogleEmail } = options;
    const result = await this.withAccountMethodTransaction(async (tx) => {
      if (method === "loginEmail" && (!options.emailCode || !(await this.claimAccountEmail(tx, proof, options.emailCode, "login")))) return null;
      const now = new Date();
      const existing = await this.accountMethods.findAccount(tx, method, proof);
      if (existing) {
        await lockUserLifecycleRowsForUpdateInTransaction(tx, [existing.id]);
        const user = await this.users.requireById(tx, existing.id);
        if (user.role === UserRole.ADMIN || user[method] !== proof || !canStartAccountSession(user, false)) {
          throw new UnauthorizedException("Account cannot sign in");
        }
        // Apple's newest credential replaces the kept one. The kept one is
        // not revoked: revoking any of them ends the app's access to the
        // Apple account, the new one's too.
        if (appleRevocationCredential) await this.accountMethods.link(tx, user.id, method, proof, appleRevocationCredential);
        const updated = await this.users.touchLastLogin(tx, user.id, now);
        return { ...(await this.createAuthResponse(updated, false, tx)), existingAccount: true };
      }
      if (verifiedGoogleEmail && await this.accountMethods.findAccount(tx, "loginEmail", verifiedGoogleEmail)) {
        // D139 (2): no automatic merge.
        throw new ConflictException({
          statusCode: 409, code: "AUTH_LINK_FROM_EMAIL", message: SIGN_IN_COPY.linkFromEmail,
        });
      }
      const name = options.displayName?.replace(/[\p{Cc}\p{Cf}]/gu, " ").trim().slice(0, 100) ||
        SIGN_IN_COPY.defaultAccountName;
      const user = await this.accountMethods.createAccount(tx, method, proof, name, now, appleRevocationCredential, verifiedGoogleEmail);
      return { ...(await this.createAuthResponse(user, false, tx)), existingAccount: false };
    }, true);
    if (!result) throw this.otpInvalid();
    return result;
  }

  /**
   * Links [proof] as [user]'s [method]; true when it was not linked before
   * (the same one again only takes Apple's newest credential).
   */
  private async linkVerifiedMethod(
    tx: Prisma.TransactionClient,
    user: User,
    method: AccountMethod,
    proof: string,
    appleRevocationCredential?: string,
  ): Promise<boolean> {
    if (user[method] === proof) {
      if (appleRevocationCredential) await this.accountMethods.link(tx, user.id, method, proof, appleRevocationCredential);
      return false;
    }
    if (await this.accountMethods.findAccount(tx, method, proof)) {
      throw this.accountMethodConflict(SIGN_IN_COPY.methodOfAnotherAccount);
    }
    if (user[method] !== null) throw this.accountMethodConflict(SIGN_IN_COPY.methodKindTaken);
    await this.accountMethods.link(tx, user.id, method, proof, appleRevocationCredential);
    return true;
  }

  /**
   * The signed-in application account whose methods change: active, not
   * an administrator's application identity, and, as [recency] asks, signed
   * in within the last 10 minutes on this very session. In a transaction its
   * lifecycle row is locked first, as every account change does.
   */
  private async accountMethodsUser(
    client: PrismaService | Prisma.TransactionClient,
    currentUser: AuthenticatedUser,
    recency: AccountMethodsRecency,
  ): Promise<User> {
    if (client !== this.prisma) {
      await lockUserLifecycleRowsForUpdateInTransaction(client as Prisma.TransactionClient, [currentUser.id]);
    }
    const user = await this.users.findById(client, currentUser.id);
    if (!user || user.status !== UserStatus.ACTIVE || user.deletionScheduledFor ||
        currentUser.sessionScope !== "application" || !currentUser.sessionId) {
      throw this.accountSignInAgain();
    }
    if (user.role === UserRole.ADMIN) {
      throw new ForbiddenException({
        statusCode: 403, code: "ADMIN_ACCOUNT_METHODS_REFUSED", message: SIGN_IN_COPY.adminMethodsRefused,
      });
    }
    const recent = recency === "always" || (recency === "unlessPhone" && !hasVerifiedPhone(user));
    if (recent && !(await this.accountMethods.recentSession(client, user.id, currentUser.sessionId, new Date()))) {
      throw this.accountSignInAgain();
    }
    return user;
  }

  /** D139 (5): an account with a number gives its code; one without it, its recent sign-in alone. */
  private assertAccountMethodProofGiven(user: User, phoneCode: string | undefined): void {
    if (hasVerifiedPhone(user) && !phoneCode) {
      throw new ForbiddenException({
        statusCode: 403, code: "ACCOUNT_METHOD_PROOF_REQUIRED", message: SIGN_IN_COPY.proofRequired,
      });
    }
  }

  /** Claims the `ACCOUNT_METHOD` code of [user]'s number; nothing to claim without a number. */
  private async claimAccountMethodProof(
    tx: Prisma.TransactionClient,
    user: User,
    phoneCode: string | undefined,
    now: Date = new Date(),
  ): Promise<{ outcome: "none" } | { outcome: "verified"; otpId: string } | { outcome: "invalid" }> {
    if (!hasVerifiedPhone(user)) return { outcome: "none" };
    this.assertAccountMethodProofGiven(user, phoneCode);
    const claim = await this.claimOtpCodeInTransaction(tx, {
      phone: user.phone, purpose: OtpPurpose.ACCOUNT_METHOD, code: phoneCode!, now,
    });
    return claim.outcome === "verified"
      ? { outcome: "verified", otpId: claim.otp.id }
      : { outcome: "invalid" };
  }

  /** D139 (5): the account's owner reads what changed, and what to do if it was not them. */
  private async tellAccountMethodChange(
    tx: Prisma.TransactionClient,
    userId: string,
    change: "linked" | "removed",
    method: SignInMethodName,
  ): Promise<void> {
    await this.notifications.createNotificationInTransaction(tx, {
      userId,
      type: NotificationType.ACCOUNT_SIGN_IN_CHANGED,
      priority: NotificationPriority.HIGH,
      title: change === "linked" ? SIGN_IN_COPY.notice.linkedTitle : SIGN_IN_COPY.notice.removedTitle,
      body: change === "linked"
        ? SIGN_IN_COPY.notice.linkedBody(method)
        : SIGN_IN_COPY.notice.removedBody(method),
      routeTarget: noticeRoutes.home(),
      data: { change, method },
    });
  }

  /**
   * An Apple credential redeemed for a sign-in or a link that did not keep
   * it (a refusal, a method of another account, a wrong code) is revoked,
   * so no access to the Apple account is left that nobody holds.
   */
  private async revokeUnkeptAppleCredential(credential: string | undefined): Promise<void> {
    if (!credential) return;
    try {
      await requestAppleRevocationInTransaction(this.prisma, credential);
    } catch (error) {
      this.logger.error(
        `An unkept Apple credential was not queued for revocation (${
          error instanceof Error ? error.name : "unknown error"
        })`,
      );
    }
  }

  private async withAccountMethodTransaction<T>(
    operation: (tx: Prisma.TransactionClient) => Promise<T>,
    retryUnique = false,
  ): Promise<T> {
    try {
      return await runSerializableTransaction(this.prisma, operation);
    } catch (error) {
      if (!(error instanceof Prisma.PrismaClientKnownRequestError) || error.code !== "P2002") throw error;
      if (retryUnique) return this.withAccountMethodTransaction(operation);
      throw this.accountMethodConflict(SIGN_IN_COPY.methodOfAnotherAccount);
    }
  }

  private accountMethodConflict(message: string) {
    return new ConflictException({
      statusCode: 409, code: "ACCOUNT_METHOD_ALREADY_LINKED", message,
    });
  }

  private accountSignInAgain() {
    return new ForbiddenException({
      statusCode: 403, code: "ACCOUNT_SIGN_IN_AGAIN", message: SIGN_IN_COPY.signInAgain,
    });
  }

  private phoneAlreadyLinked() {
    return new ConflictException({
      statusCode: 409, code: "PHONE_ALREADY_LINKED", message: SIGN_IN_COPY.phoneAlreadyLinked,
    });
  }

  async startRegistration(
    dto: RegisterDto,
    context: OtpDispatchContext = {},
  ): Promise<RegistrationPendingResponse> {
    const phone = PhoneNormalizer.normalizeRequired(dto.phone);
    const otp = await this.requestOtp(
      {
        phone,
        purpose: OtpPurpose.REGISTER,
      },
      context,
    );
    return { registrationPending: true, ...otp };
  }

  async completeRegistration(
    dto: CompleteRegistrationDto,
  ): Promise<RegistrationAuthResponse> {
    const phone = PhoneNormalizer.normalizeRequired(dto.phone);
    const phoneVariants = PhoneNormalizer.lookupVariants(phone);
    const now = new Date();
    // The phone is proven by a REGISTER code, or by the phone proof a LOGIN
    // code for a number without an account answered with; never both.
    const otpCode = dto.otpCode ?? null;
    const phoneProof = dto.phoneProof ?? null;
    if ((otpCode === null) === (phoneProof === null)) {
      throw new BadRequestException(
        "Provide exactly one of otpCode or phoneProof",
      );
    }
    if (phoneProof !== null && !isPhoneProofFor(this.jwtService, phoneProof, phone)) {
      throw this.otpInvalid();
    }
    // A phone proof's code was already counted by `POST /auth/otp/verify`.
    const countOtp = (outcome: "success" | "failure" | "verified_then_rejected") => {
      if (otpCode !== null) otpVerificationsTotal.inc({ outcome });
    };
    // D194: the app's sign-up always sends the password; none is only an
    // older app's code-only sign-up, kept until MIN_CLIENT_CONTRACT is raised.
    const passwordHash =
      dto.password == null ? null : await hashPassword(dto.password);

    let result: RegistrationResult;
    try {
      result = await runSerializableTransaction(
        this.prisma,
        async (tx) => {
          if (otpCode !== null) {
            const otpClaim = await this.claimOtpCodeInTransaction(tx, {
              phone,
              purpose: OtpPurpose.REGISTER,
              code: otpCode,
              now,
            });
            if (otpClaim.outcome === "invalid") {
              return { otpInvalid: true as const };
            }
          }
          let existing = await this.findUserByCanonicalPhone(
            tx,
            phone,
            phoneVariants,
          );
          if (existing) {
            await lockUserLifecycleRowsForUpdateInTransaction(tx, [
              existing.id,
            ]);
            existing = await this.users.findById(tx, existing.id);
          }

          if (existing?.status === "DISABLED") {
            return {
              error: authError(
                HttpStatus.FORBIDDEN,
                AuthErrorCode.ACCOUNT_DISABLED_AFTER_PHONE_PROOF,
                "This account is disabled",
              ),
            };
          }

          if (existing?.role === UserRole.ADMIN) {
            if (existing.appPasswordHash) {
              return {
                error: authError(
                  HttpStatus.CONFLICT,
                  AuthErrorCode.ADMIN_APP_PASSWORD_ALREADY_SET,
                  "The application password is already configured",
                ),
              };
            }
            // An administrator's application identity is still keyed on its
            // own application password; that flow is unchanged.
            if (passwordHash === null) {
              return {
                error: authError(
                  HttpStatus.BAD_REQUEST,
                  AuthErrorCode.ADMIN_APP_PASSWORD_REQUIRED,
                  "An application password is required for this account",
                ),
              };
            }
            const claimed = await this.users.claimAdminApplicationRegistration(
              tx, existing, phone, dto.name, passwordHash, now,
            );
            if (claimed.count !== 1) {
              return {
                error: authError(
                  HttpStatus.CONFLICT,
                  AuthErrorCode.ADMIN_APP_PASSWORD_ALREADY_SET,
                  "The application password is already configured",
                ),
              };
            }
            const user = await this.users.requireById(tx, existing.id);
            return {
              auth: {
                ...(await this.createAuthResponse(user, false, tx)),
                existingAccount: false,
              },
            };
          }

          if (existing?.phoneVerifiedAt && existing.appAccountActivatedAt) {
            // A proof lives 10 minutes and creates an account: it never
            // signs in to one, or it would outlive a logout or a reset.
            if (phoneProof !== null) return { otpInvalid: true as const };
            // The number is already registered: the valid code signs it in,
            // like a LOGIN code. Name and password stay untouched.
            const user = await this.users.touchLastLogin(tx, existing.id, now);
            return {
              auth: {
                ...(await this.createAuthResponse(user, false, tx)),
                existingAccount: true,
              },
            };
          }

          if (existing) {
            if (existing.phoneVerifiedAt) {
              return {
                error: authError(
                  HttpStatus.CONFLICT,
                  AuthErrorCode.ACCOUNT_ALREADY_EXISTS,
                  "An account already exists for this phone",
                ),
              };
            }
            const claimed = await this.users.claimApplicationRegistration(
              tx, existing.id, phone, dto.name, passwordHash, now,
            );
            if (claimed.count !== 1) {
              return {
                error: authError(
                  HttpStatus.CONFLICT,
                  AuthErrorCode.ACCOUNT_ALREADY_EXISTS,
                  "An account already exists for this phone",
                ),
              };
            }
            const user = await this.users.requireById(tx, existing.id);
            return {
              auth: {
                ...(await this.createAuthResponse(user, false, tx)),
                existingAccount: false,
              },
            };
          }

          const user = await this.users.createApplicationUser(
            tx, dto.name, phone, passwordHash, now,
          );
          return {
            auth: {
              ...(await this.createAuthResponse(user, false, tx)),
              existingAccount: false,
            },
          };
        },
      );
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        countOtp("failure");
        throw authError(
          HttpStatus.BAD_REQUEST,
          AuthErrorCode.OTP_INVALID_OR_EXPIRED,
          "OTP code is invalid or expired",
        );
      }
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2002"
      ) {
        throw authError(
          HttpStatus.CONFLICT,
          AuthErrorCode.ACCOUNT_ALREADY_EXISTS,
          "An account already exists for this phone",
        );
      }
      throw error;
    }

    if ("otpInvalid" in result) {
      countOtp("failure");
      throw this.otpInvalid();
    }
    if ("error" in result) {
      // The code was proven and consumed, but the account outcome was
      // rejected (already exists / disabled / no app account). This is a
      // distinct signal from a genuine end-to-end success.
      countOtp("verified_then_rejected");
      throw result.error;
    }
    countOtp("success");
    return result.auth;
  }

  async login(
    dto: LoginDto,
    context: OtpDispatchContext = {},
  ): Promise<AuthResponse> {
    // RA-BE-148: the password lock counts by the phone's own id too.
    const user = await this.validatePasswordCredentials(dto, undefined, {
      device: context.device ?? null,
    });
    const response = await runSerializableTransaction(this.prisma, async (tx) => {
      const loginAt = new Date();
      const eligible = await this.users.markSuccessfulLogin(tx, user, loginAt);
      if (eligible.count !== 1) {
        throw authError(
          HttpStatus.UNAUTHORIZED,
          AuthErrorCode.INVALID_CREDENTIALS,
          "Invalid credentials",
        );
      }
      const updatedUser = await this.users.requireById(tx, user.id);
      return this.createAuthResponse(updatedUser, false, tx);
    });
    await this.upgradeApplicationPasswordHash(user, dto.password);
    return response;
  }

  /**
   * RA-BE-149: after a password sign-in, an application password hashed at a
   * lower cost is stored again at today's. Best-effort: the sign-in already
   * stands, and a failure is logged and tried again at the next sign-in.
   * Only the hash the sign-in proved is replaced, never a newer one.
   */
  private async upgradeApplicationPasswordHash(user: User, password: string) {
    const field = user.role === UserRole.ADMIN ? "appPasswordHash" : "passwordHash";
    const current = user[field];
    if (!current || !passwordHashNeedsUpgrade(current)) return;
    try {
      const upgraded = await hashPassword(password);
      await this.users.replaceApplicationPasswordHash(
        this.prisma, user.id, field, current, upgraded,
      );
    } catch {
      this.logger.warn({ event: "password_hash_upgrade_failed" });
    }
  }

  async startAdminLogin(
    dto: LoginDto,
    context: OtpDispatchContext = {},
    trustedDeviceToken: string | null = null,
  ): Promise<AdminLoginPendingResponse | AdminLoginTrustedResponse> {
    // The OTP completed below is itself proof that the administrator controls
    // the configured phone. This keeps pre-MFA/bootstrap administrators from
    // being permanently locked out while still requiring both their password
    // and the out-of-band code before a session can be issued.
    const user = await this.validatePasswordCredentials(dto, UserRole.ADMIN, {
      allowUnverifiedPhone: true,
    });
    const deviceHash = adminTrustedDeviceTokenHash(trustedDeviceToken);
    const device = deviceHash
      ? await this.trustedDevices.findByTokenHash(this.prisma, deviceHash)
      : null;
    if (
      user.phoneVerifiedAt &&
      device &&
      isAdminTrustedDeviceRecord(device, user, new Date())
    ) {
      return this.completeTrustedAdminLogin(user, device.id);
    }
    return this.startAdminLoginChallenge(user, context);
  }

  adminSignInMethods() {
    return { email: accountEmailEnabled(), firebase: adminFirebaseOptions() };
  }

  async startAdminProviderLogin(input: AccountProviderDto, context: OtpDispatchContext = {}) {
    const proof = await verifyAdminFederatedCredential(input);
    return this.startLinkedAdminLogin(proof.method, proof.subject, context);
  }

  async requestAdminLoginEmailCode(emailInput: string, context: OtpDispatchContext) {
    if (!accountEmailEnabled()) throw accountEmailUnavailable();
    const email = normalizeSignInEmail(emailInput);
    // D139 (8): the answer leaves before anything of the address is read,
    // so a registered address and any other take the same time and get the
    // same answer. The work goes on in the background and is awaited at
    // shutdown with the late code deliveries.
    const sending: Promise<void> = this.sendAdminLoginEmailCode(email, context)
      .finally(() => this.lateOtpDeliveries.delete(sending));
    this.lateOtpDeliveries.add(sending);
    return { accepted: true };
  }

  /**
   * The request's own allowances count for every address (the mailbox's
   * count is the administration sign-in's only, so a stranger typing an
   * application user's address spends nothing of that user's sign-in), and
   * the service's day of mail only when a mail is sent. Nothing is raised:
   * a reached limit sends nothing, an error is logged without the address.
   */
  private async sendAdminLoginEmailCode(email: string, context: OtpDispatchContext): Promise<void> {
    try {
      await this.otpDispatchQuota.consumeEmailRequest(email, 'admin-login', context);
      const owner = await this.accountMethods.findAdminAccount(this.prisma, 'adminLoginEmail', email);
      if (!owner || !owner.phone || !canStartAccountSession(owner, true)) return;
      await this.otpDispatchQuota.consumeEmailSend();
      await this.sendAccountEmailChallenge(email, 'admin-login', `admin-login:${owner.id}`);
    } catch (error) {
      if (error instanceof HttpException && error.getStatus() === HttpStatus.TOO_MANY_REQUESTS) return;
      this.logger.warn(
        `An administration sign-in email code was not sent (${
          error instanceof Error ? error.name : "unknown error"
        })`,
      );
    }
  }

  async startAdminEmailLogin(emailInput: string, code: string, context: OtpDispatchContext) {
    if (!accountEmailEnabled()) throw accountEmailUnavailable();
    const email = normalizeSignInEmail(emailInput);
    const owner = await this.accountMethods.findAdminAccount(this.prisma, 'adminLoginEmail', email);
    const eligible = owner !== null && owner.phone !== null && canStartAccountSession(owner, true);
    // The code is checked for every address (an unknown one against a key
    // that holds no challenge), so the refusal takes the time of a wrong code.
    const verified = await runSerializableTransaction(this.prisma, (tx) =>
      this.claimAccountEmail(tx, email, code, `admin-login:${eligible ? owner.id : 'none'}`));
    if (!owner || !eligible || !verified) throw invalidAdminMethod();
    return this.startAdminLoginChallenge(owner, context, { method: 'adminLoginEmail', proof: email });
  }

  private async startLinkedAdminLogin(method: AdminAccountMethod, proof: string, context: OtpDispatchContext) {
    const user = await this.accountMethods.findAdminAccount(this.prisma, method, proof);
    if (!user || user.status !== UserStatus.ACTIVE || !user.phone || !canStartAccountSession(user, true)) {
      throw invalidAdminMethod();
    }
    return this.startAdminLoginChallenge(user, context, { method, proof });
  }

  async linkedAdminMethods(current: AuthenticatedUser) {
    const user = await this.requireAdminMethodsUser(current);
    return {
      google: user.adminGoogleSubject !== null,
      apple: user.adminAppleSubject !== null,
      email: user.adminLoginEmail,
    };
  }

  async requestAdminLinkPhoneCode(current: AuthenticatedUser, context: OtpDispatchContext) {
    const user = await this.requireAdminMethodsUser(current);
    const { otpId: _otpId, ...result } = await this.issueOtp(user.phone, OtpPurpose.ADMIN_ACCOUNT_METHOD, context);
    return result;
  }

  async requestAdminLinkEmailCode(current: AuthenticatedUser, emailInput: string, context: OtpDispatchContext) {
    if (!accountEmailEnabled()) throw accountEmailUnavailable();
    const user = await this.requireAdminMethodsUser(current);
    return this.issueAccountEmailCode(normalizeSignInEmail(emailInput), 'admin-link', `admin-link:${user.id}`, context);
  }

  async linkAdminProvider(current: AuthenticatedUser, input: AccountProviderDto, phoneCode: string) {
    const proof = await verifyAdminFederatedCredential(input);
    return this.changeAdminMethod(current, proof.method, proof.subject, phoneCode);
  }

  async linkAdminEmail(current: AuthenticatedUser, emailInput: string, emailCode: string, phoneCode: string) {
    const email = normalizeSignInEmail(emailInput);
    return this.changeAdminMethod(current, 'adminLoginEmail', email, phoneCode, { email, code: emailCode });
  }

  async removeAdminMethod(current: AuthenticatedUser, provider: 'google' | 'apple' | 'email', phoneCode: string) {
    const method = { google: 'adminGoogleSubject', apple: 'adminAppleSubject', email: 'adminLoginEmail' } as const;
    return this.changeAdminMethod(current, method[provider], null, phoneCode);
  }

  private async changeAdminMethod(
    current: AuthenticatedUser,
    method: AdminAccountMethod,
    proof: string | null,
    phoneCode: string,
    emailProof?: { email: string; code: string },
  ) {
    const linked = await this.withAccountMethodTransaction(async (tx) => {
      await lockUserLifecycleRowsForUpdateInTransaction(tx, [current.id]);
      await this.lockAdminLoginChallengesInTransaction(tx, current.id);
      const user = await this.requireAdminMethodsUser(current, tx);
      const now = new Date();
      const phone = await this.claimOtpCodeInTransaction(tx, {
        phone: user.phone, purpose: OtpPurpose.ADMIN_ACCOUNT_METHOD, code: phoneCode, now,
      });
      if (phone.outcome === 'invalid') return false;
      if (emailProof && !(await this.claimAccountEmail(tx, emailProof.email, emailProof.code, `admin-link:${user.id}`))) return false;
      await this.accountMethods.linkAdminAccount(tx, user.id, method, proof);
      await this.challenges.consumeActiveAdminLogins(tx, user.id, now);
      return true;
    });
    if (!linked) throw this.otpInvalid();
    return { linked: proof !== null };
  }

  private async requireAdminMethodsUser(current: AuthenticatedUser, client: PrismaService | Prisma.TransactionClient = this.prisma) {
    if (current.sessionScope !== 'admin' || current.adminMfa !== true || current.role !== UserRole.ADMIN) {
      throw invalidAdminMethod();
    }
    const user = await this.users.findById(client, current.id);
    if (!user?.phone || !canStartAccountSession(user, true) || user.status !== UserStatus.ACTIVE) {
      throw invalidAdminMethod();
    }
    return { ...user, phone: user.phone };
  }

  private async startAdminLoginChallenge(
    user: User,
    context: OtpDispatchContext,
    identity?: { method: AdminAccountMethod; proof: string },
  ): Promise<AdminLoginPendingResponse> {
    const otp = await this.issueOtp(
      user.phone!,
      OtpPurpose.ADMIN_LOGIN,
      context,
    );
    const challengeToken = createOpaqueTokenValue();
    const now = new Date();
    const expiresAt = new Date(
      Math.min(otp.expiresAt.getTime(), now.getTime() + 10 * 60_000),
    );

    await runSerializableTransaction(this.prisma, async (tx) => {
      const lifecycleUsers =
        await lockUserLifecycleRowsForUpdateInTransaction(tx, [user.id]);
      await this.lockAdminLoginChallengesInTransaction(tx, user.id);
      const currentUser = await this.users.findById(tx, user.id);
      if (
        lifecycleUsers[0]?.status !== "ACTIVE" ||
        !currentUser ||
        currentUser.role !== UserRole.ADMIN ||
        currentUser.phone !== user.phone ||
        currentUser.passwordHash !== user.passwordHash ||
        (identity && currentUser[identity.method] !== identity.proof)
      ) {
        throw authError(
          HttpStatus.UNAUTHORIZED,
          AuthErrorCode.INVALID_CREDENTIALS,
          "Invalid credentials",
        );
      }
      const issuedOtp = await this.otps.issuedConsumedAt(tx, otp.otpId);
      const superseded = issuedOtp.consumedAt !== null;
      await this.challenges.createAdminLogin(tx, {
        userId: user.id, otpId: otp.otpId,
        tokenHash: hashRefreshToken(challengeToken), expiresAt, superseded, now,
      });
    });

    return {
      mfaRequired: true,
      challengeToken,
      expiresAt,
      delivery: otp.delivery,
      deliveryStatus: otp.deliveryStatus,
      ...(otp.code ? { code: otp.code } : {}),
    };
  }

  /** Password-only admin sign-in on a device remembered after a code-verified one. */
  private async completeTrustedAdminLogin(
    user: User,
    deviceId: string,
  ): Promise<AdminLoginTrustedResponse> {
    const now = new Date();
    const auth = await runSerializableTransaction(this.prisma, async (tx) => {
      const lifecycleUsers =
        await lockUserLifecycleRowsForUpdateInTransaction(tx, [user.id]);
      const currentUser = await this.users.findById(tx, user.id);
      if (
        lifecycleUsers[0]?.status !== "ACTIVE" ||
        !currentUser ||
        currentUser.role !== UserRole.ADMIN ||
        currentUser.phone !== user.phone ||
        currentUser.passwordHash !== user.passwordHash
      ) {
        throw authError(
          HttpStatus.UNAUTHORIZED,
          AuthErrorCode.INVALID_CREDENTIALS,
          "Invalid credentials",
        );
      }
      // Revoked or expired since it was read: the password alone is not enough.
      if ((await this.trustedDevices.markUsed(tx, deviceId, now)) !== 1) {
        throw authError(
          HttpStatus.UNAUTHORIZED,
          AuthErrorCode.INVALID_CREDENTIALS,
          "Invalid credentials",
        );
      }
      const eligible = await this.users.markAdminMfaLogin(tx, currentUser, now);
      if (eligible.count !== 1) {
        throw new UnauthorizedException("Admin access is required");
      }
      const updatedUser = await this.users.requireById(tx, user.id);
      return this.createAuthResponse(updatedUser, true, tx);
    });
    return { mfaRequired: false, auth };
  }

  async completeAdminLogin(
    challengeToken: string,
    code: string,
    // RA-AD-11 (D97): the browser is remembered only when the admin asks.
    rememberDevice = false,
  ): Promise<AuthResponse> {
    const now = new Date();
    const challengeSeed = await this.challenges.findAdminLoginSeed(
      this.prisma, hashRefreshToken(challengeToken),
    );
    if (!challengeSeed) {
      throw new UnauthorizedException(
        "Admin login challenge is invalid or expired",
      );
    }

    try {
      const result = await runSerializableTransaction(
        this.prisma,
        async (tx) => {
          await lockUserLifecycleRowsForUpdateInTransaction(tx, [
            challengeSeed.userId,
          ]);
          await this.lockAdminLoginChallengesInTransaction(
            tx,
            challengeSeed.userId,
          );
          const challenge = await this.challenges.findAdminLogin(tx, challengeSeed.id);
          if (
            !challenge ||
            challenge.userId !== challengeSeed.userId ||
            challenge.consumedAt ||
            challenge.expiresAt <= now ||
            challenge.user.role !== UserRole.ADMIN ||
            challenge.user.status === "DISABLED" ||
            !challenge.user.phone
          ) {
            return { challengeInvalid: true as const };
          }

          const otpClaim = await this.claimOtpCodeInTransaction(tx, {
            otpId: challenge.otpId,
            phone: challenge.user.phone,
            purpose: OtpPurpose.ADMIN_LOGIN,
            code,
            now,
          });
          if (otpClaim.outcome === "invalid") {
            return { otpInvalid: true as const };
          }

          const consumedChallenge = await this.challenges.consumeAdminLogin(
            tx, challenge.id, now,
          );
          if (consumedChallenge.count !== 1) {
            throw new UnauthorizedException(
              "Admin login challenge is invalid or expired",
            );
          }

          const eligible = await this.users.markAdminMfaLogin(tx, challenge.user, now);
          if (eligible.count !== 1) {
            throw new UnauthorizedException("Admin access is required");
          }
          const updatedUser = await this.users.requireById(tx, challenge.userId);
          const auth = await this.createAuthResponse(updatedUser, true, tx);
          if (!rememberDevice) return { auth };
          const device = issueAdminTrustedDevice(updatedUser, now);
          await this.trustedDevices.create(tx, device.record);
          return {
            auth: {
              ...auth,
              adminTrustedDevice: { token: device.token, expiresAt: device.expiresAt },
            },
          };
        },
      );
      if ("challengeInvalid" in result) {
        throw new UnauthorizedException(
          "Admin login challenge is invalid or expired",
        );
      }
      if ("otpInvalid" in result) {
        otpVerificationsTotal.inc({ outcome: "failure" });
        throw this.otpInvalid();
      }
      otpVerificationsTotal.inc({ outcome: "success" });
      return result.auth;
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        throw new UnauthorizedException(
          "Admin login challenge is invalid or expired",
        );
      }
      throw error;
    }
  }

  private async validatePasswordCredentials(
    dto: LoginDto,
    requiredRole?: UserRole,
    options: { allowUnverifiedPhone?: boolean; device?: string | null } = {},
  ): Promise<User> {
    const phone = PhoneNormalizer.normalizeRequired(dto.phone);
    const realm: LoginThrottleRealm =
      requiredRole === UserRole.ADMIN ? "admin" : "application";
    const device = options.device ?? null;
    await this.loginThrottle.reserveAttempt(phone, realm, device);

    // Prefer the canonical normalized row before consulting legacy variants.
    // A pre-normalization database may still contain both `7xxxxxxxx` and
    // `+9677xxxxxxxx`; one unordered `IN` query can otherwise authenticate
    // against an arbitrary duplicate and reject the correct password.
    const user = await this.users.findByCanonicalPhone(
      this.prisma, phone, PhoneNormalizer.lookupVariants(phone),
    );

    const credentialHash =
      requiredRole === UserRole.ADMIN
        ? user?.passwordHash
        : user?.role === UserRole.ADMIN
          ? user.appPasswordHash
          : user?.passwordHash;
    const passwordMatch = await bcryptjs.compare(
      dto.password,
      credentialHash ?? AuthService.dummyPasswordHash,
    );
    if (
      !user ||
      !passwordMatch ||
      user.status === "DISABLED" ||
      (realm === "application" && !user.appAccountActivatedAt) ||
      (requiredRole !== undefined && user.role !== requiredRole)
    ) {
      throw authError(
        HttpStatus.UNAUTHORIZED,
        AuthErrorCode.INVALID_CREDENTIALS,
        "Invalid credentials",
      );
    }

    if (!user.phoneVerifiedAt && !options.allowUnverifiedPhone) {
      throw authError(
        HttpStatus.UNAUTHORIZED,
        AuthErrorCode.PHONE_VERIFICATION_REQUIRED,
        "Phone verification is required",
      );
    }

    let validatedUser = user;
    if (
      realm === "admin" &&
      credentialHash &&
      passwordHashNeedsUpgrade(credentialHash)
    ) {
      const upgradedPasswordHash = await hashPassword(dto.password);
      const upgraded = await this.users.upgradeAdminPasswordHash(
        this.prisma, user.id, credentialHash, upgradedPasswordHash,
      );
      if (upgraded.count !== 1) {
        throw authError(
          HttpStatus.UNAUTHORIZED,
          AuthErrorCode.INVALID_CREDENTIALS,
          "Invalid credentials",
        );
      }
      const current = await this.users.findById(this.prisma, user.id);
      if (
        !current ||
        current.passwordHash !== upgradedPasswordHash ||
        current.role !== UserRole.ADMIN ||
        current.status !== "ACTIVE"
      ) {
        throw authError(
          HttpStatus.UNAUTHORIZED,
          AuthErrorCode.INVALID_CREDENTIALS,
          "Invalid credentials",
        );
      }
      validatedUser = current;
    }

    await this.loginThrottle.clear(phone, realm, device);
    return validatedUser;
  }

  async refresh(
    dto: RefreshDto,
    requiredRole?: UserRole,
  ): Promise<AuthResponse> {
    const refreshScope: RefreshTokenScope =
      requiredRole === UserRole.ADMIN ? "admin" : "application";
    const sessionScope =
      requiredRole === UserRole.ADMIN
        ? AuthSessionScope.ADMIN
        : AuthSessionScope.APPLICATION;
    if (!isRefreshTokenForScope(dto.refreshToken, refreshScope)) {
      throw new UnauthorizedException("Session is invalid or expired");
    }
    const tokenHash = hashRefreshToken(dto.refreshToken);
    const now = new Date();

    const result = await runSerializableTransaction(this.prisma, async (tx) => {
      const seed = await this.sessions.findSeed(tx, tokenHash);
      if (!seed || seed.scope !== sessionScope) {
        throw new UnauthorizedException("Session is invalid or expired");
      }

      await lockUserLifecycleRowsForUpdateInTransaction(tx, [seed.userId]);
      const lockedFamily = await this.lockRefreshTokenFamilyInTransaction(
        tx,
        seed.id,
        seed.userId,
        sessionScope,
      );
      if (!lockedFamily.complete) {
        await this.revokeRefreshScopeInTransaction(
          tx,
          seed.userId,
          sessionScope,
          now,
        );
        return {
          rejectedRefreshToken: true as const,
          scope: sessionScope,
          revokedSessionIds: [] as string[],
          revokedUserId:
            sessionScope === AuthSessionScope.APPLICATION ? seed.userId : null,
        };
      }
      const family = lockedFamily.rows;
      // RA-BE-142: within the grace the previous token stands for the
      // replacement it was never given, which is rotated in its turn.
      const existingRow = this.isLostRefreshAnswer(family, sessionScope, now)
        ? family[1]
        : family[0];
      const existing = existingRow
        ? await this.sessions.findWithUser(tx, existingRow.id)
        : null;
      if (
        !existing ||
        existing.userId !== seed.userId ||
        existing.scope !== sessionScope
      ) {
        throw new UnauthorizedException("Session is invalid or expired");
      }

      if (existing.revokedAt || existing.replacedById) {
        const revokedSessionIds = existing.replacedById
          ? await this.revokeRefreshSessionsInTransaction(
              tx,
              family.slice(1),
              now,
              existing.scope === AuthSessionScope.APPLICATION,
            )
          : [];
        return {
          rejectedRefreshToken: true as const,
          scope: existing.scope,
          revokedSessionIds,
          revokedUserId: null,
        };
      }
      if (
        existing.expiresAt <= now ||
        !canStartAccountSession(existing.user, sessionScope === AuthSessionScope.ADMIN) ||
        (requiredRole !== undefined && existing.user.role !== requiredRole)
      ) {
        throw new UnauthorizedException("Session is invalid or expired");
      }

      const nextToken = createRefreshTokenValue(refreshScope);
      // RA-AD-26: the admin session keeps the end its sign-in gave it.
      const nextExpiresAt =
        sessionScope === AuthSessionScope.ADMIN
          ? existing.expiresAt
          : refreshTokenExpiry(now);
      const replacementId = await this.sessions.rotate(tx, {
        id: existing.id, userId: existing.userId,
        tokenHash: hashRefreshToken(nextToken), scope: sessionScope,
        now, expiresAt: nextExpiresAt, authenticatedAt: existing.authenticatedAt ?? null,
      });

      return {
        user: toSafeUser(existing.user, requiredRole === UserRole.ADMIN),
        accessToken: this.signToken(
          existing.user.id,
          existing.user.phone,
          requiredRole === UserRole.ADMIN ? "admin" : "application",
          replacementId,
        ),
        refreshToken: nextToken,
        refreshTokenExpiresAt: nextExpiresAt,
        revokedSessionId: existing.id,
      };
    });

    if ("rejectedRefreshToken" in result) {
      if (result.scope === AuthSessionScope.APPLICATION) {
        if (result.revokedUserId) {
          this.realtime.disconnectUser(result.revokedUserId);
        } else {
          for (const sessionId of result.revokedSessionIds) {
            this.realtime.disconnectSession(sessionId);
          }
        }
      }
      throw new UnauthorizedException("Session is invalid or expired");
    }
    if (sessionScope === AuthSessionScope.APPLICATION) {
      this.realtime.disconnectSession(result.revokedSessionId);
    }
    const { revokedSessionId: _revokedSessionId, ...auth } = result;
    return auth;
  }

  /**
   * RA-BE-142 (RA-BE-98): the presented application token was rotated less
   * than REFRESH_REUSE_GRACE_MS ago and its replacement was never used,
   * revoked or expired: the refresh answer was lost, not the token stolen.
   * Once its replacement is rotated, the family is three long and the same
   * token revokes it, so it is taken once. Admin sessions have no grace.
   */
  private isLostRefreshAnswer(
    family: readonly LockedRefreshTokenRow[],
    scope: AuthSessionScope,
    now: Date,
  ): boolean {
    if (scope !== AuthSessionScope.APPLICATION || family.length !== 2) {
      return false;
    }
    const [previous, replacement] = family;
    const rotatedAgoMs = previous.revokedAt
      ? now.getTime() - previous.revokedAt.getTime()
      : Number.NaN;
    return (
      previous.replacedById === replacement.id &&
      rotatedAgoMs >= 0 &&
      rotatedAgoMs <= REFRESH_REUSE_GRACE_MS &&
      replacement.revokedAt === null &&
      replacement.replacedById === null &&
      replacement.expiresAt > now
    );
  }

  refreshAdmin(refreshToken: string): Promise<AuthResponse> {
    return this.refresh({ refreshToken }, UserRole.ADMIN);
  }

  async logoutAdminRefreshToken(
    refreshToken: string,
  ): Promise<{ revoked: number }> {
    if (!isRefreshTokenForScope(refreshToken, "admin")) {
      return { revoked: 0 };
    }
    const tokenHash = hashRefreshToken(refreshToken);
    const revokedCount = await runSerializableTransaction(
      this.prisma,
      async (tx) => {
        const seed = await this.sessions.findSeed(tx, tokenHash);
        if (!seed || seed.scope !== AuthSessionScope.ADMIN) return 0;

        await lockUserLifecycleRowsForUpdateInTransaction(tx, [seed.userId]);
        const lockedFamily = await this.lockRefreshTokenFamilyInTransaction(
          tx,
          seed.id,
          seed.userId,
          AuthSessionScope.ADMIN,
        );
        const now = new Date();
        if (!lockedFamily.complete) {
          return this.revokeRefreshScopeInTransaction(
            tx,
            seed.userId,
            AuthSessionScope.ADMIN,
            now,
          );
        }
        const revokedSessionIds =
          await this.revokeRefreshSessionsInTransaction(
            tx,
            lockedFamily.rows,
            now,
          );
        return revokedSessionIds.length;
      },
    );
    return { revoked: revokedCount };
  }

  async logout(userId: string, dto: LogoutDto) {
    if (!dto.refreshToken) return this.logoutAll(userId);
    if (!isRefreshTokenForScope(dto.refreshToken, "application")) {
      return { revoked: 0 };
    }
    const tokenHash = hashRefreshToken(dto.refreshToken);
    const revocation = await runSerializableTransaction(
      this.prisma,
      async (tx) => {
        const seed = await this.sessions.findSeed(tx, tokenHash);
        if (
          !seed ||
          seed.userId !== userId ||
          seed.scope !== AuthSessionScope.APPLICATION
        ) {
          return {
            revokedSessionIds: [] as string[],
            revokedCount: 0,
            revokedUser: false,
          };
        }

        await lockUserLifecycleRowsForUpdateInTransaction(tx, [userId]);
        const lockedFamily = await this.lockRefreshTokenFamilyInTransaction(
          tx,
          seed.id,
          userId,
          AuthSessionScope.APPLICATION,
        );
        const now = new Date();
        if (!lockedFamily.complete) {
          const revokedCount = await this.revokeRefreshScopeInTransaction(
            tx,
            userId,
            AuthSessionScope.APPLICATION,
            now,
          );
          return {
            revokedSessionIds: [] as string[],
            revokedCount,
            revokedUser: true,
          };
        }
        const revokedSessionIds =
          await this.revokeRefreshSessionsInTransaction(
            tx,
            lockedFamily.rows,
            now,
            true,
          );
        return {
          revokedSessionIds,
          revokedCount: revokedSessionIds.length,
          revokedUser: false,
        };
      },
    );
    if (revocation.revokedUser) {
      this.realtime.disconnectUser(userId);
    } else {
      for (const sessionId of revocation.revokedSessionIds) {
        this.realtime.disconnectSession(sessionId);
      }
    }
    return { revoked: revocation.revokedCount };
  }

  private async lockRefreshTokenFamilyInTransaction(
    tx: Prisma.TransactionClient,
    startId: string,
    expectedUserId: string,
    expectedScope: AuthSessionScope,
  ): Promise<LockedRefreshTokenFamily> {
    return this.sessions.lockFamily(tx, startId, expectedUserId, expectedScope);
  }

  private async revokeRefreshScopeInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
    scope: AuthSessionScope,
    now: Date,
  ): Promise<number> {
    return this.sessions.revokeScope(tx, userId, scope, now);
  }

  private async revokeRefreshSessionsInTransaction(
    tx: Prisma.TransactionClient,
    sessions: readonly LockedRefreshTokenRow[],
    now: Date,
    publishApplicationRevocations = false,
  ): Promise<string[]> {
    return this.sessions.revokeFamily(tx, sessions, now, publishApplicationRevocations);
  }

  private async lockAdminLoginChallengesInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
  ): Promise<void> {
    await this.challenges.lockAdminLogins(tx, userId);
  }

  private async lockAdminPasswordResetChallengesInTransaction(
    tx: Prisma.TransactionClient,
    input:
      | { userId: string }
      | { challengeId: string }
      | { subjectHash: string },
  ): Promise<void> {
    await this.challenges.lockAdminResets(tx, input);
  }

  private async lockRefreshSessionsInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
    scope: AuthSessionScope,
  ): Promise<void> {
    await this.sessions.lockActiveScope(tx, userId, scope);
  }

  async logoutAll(
    userId: string,
    scope: AuthSessionScope = AuthSessionScope.APPLICATION,
  ) {
    const result = await runSerializableTransaction(this.prisma, async (tx) => {
      await lockUserLifecycleRowsForUpdateInTransaction(tx, [userId]);
      await this.lockRefreshSessionsInTransaction(tx, userId, scope);
      const revoked = await this.sessions.revokeActiveScope(tx, userId, scope, new Date());
      if (scope === AuthSessionScope.APPLICATION) {
        await enqueueUserSessionsRevoked(tx, userId);
      }
      return revoked;
    });
    // Chat sockets belong to the application session; only revoking that scope
    // should tear them down (an admin-scope logout must not kill app chat).
    if (scope === AuthSessionScope.APPLICATION) {
      this.realtime.disconnectUser(userId);
    }
    return { revoked: result.count };
  }

  /**
   * `POST /auth/password` (D75): the signed-in application account adds its
   * app password, or changes it. Changing needs the current password, checked
   * like a sign-in (same error, same throttle, timing-safe compare) and then
   * revokes every other application session; the caller's own stays.
   */
  async setApplicationPassword(
    identity: AuthenticatedUser,
    dto: SetPasswordDto,
  ): Promise<{ passwordSet: true }> {
    const sessionId = identity.sessionId;
    if (identity.sessionScope !== "application" || !sessionId) {
      throw new UnauthorizedException("Application session is required");
    }
    const user = await this.users.findById(this.prisma, identity.id);
    if (!user || user.status === "DISABLED" || !user.appAccountActivatedAt) {
      throw new UnauthorizedException("Session is invalid or expired");
    }
    const currentHash =
      user.role === UserRole.ADMIN ? user.appPasswordHash : user.passwordHash;
    const throttleSubject = user.phone ?? user.id;
    // RA-BE-141: the first password needs a code to the current number; a
    // session alone gave the account a password of whoever held it, and the
    // password then moved the account to another number.
    const currentCode = dto.currentCode?.trim() || null;
    if (currentHash === null && currentCode === null) {
      throw new BadRequestException({
        statusCode: 400,
        code: "CURRENT_PHONE_CODE_REQUIRED",
        message: "A code to the current phone is required",
      });
    }
    if (currentHash !== null) {
      await this.loginThrottle.reserveAttempt(throttleSubject, "application");
      const matches = await bcryptjs.compare(dto.currentPassword ?? "", currentHash);
      if (!matches) {
        throw authError(
          HttpStatus.UNAUTHORIZED,
          AuthErrorCode.INVALID_CREDENTIALS,
          "Invalid credentials",
        );
      }
    }
    const passwordHash = await hashPassword(dto.newPassword);

    let outcome: string[] | "currentInvalid";
    try {
      outcome = await runSerializableTransaction(
        this.prisma,
        async (tx) => {
          await lockUserLifecycleRowsForUpdateInTransaction(tx, [user.id]);
          if (currentHash === null) {
            const proof = await this.claimCurrentPhoneCodeInTransaction(
              tx, user.id, currentCode ?? "", new Date(),
            );
            if (proof.outcome === "invalid") return "currentInvalid" as const;
          }
          const updated = await this.users.setApplicationPassword(
            tx, user, currentHash, passwordHash,
          );
          if (updated.count !== 1) {
            // The password, status or account changed since it was checked.
            throw authError(
              HttpStatus.UNAUTHORIZED,
              AuthErrorCode.INVALID_CREDENTIALS,
              "Invalid credentials",
            );
          }
          if (currentHash === null) return [] as string[];
          const revoked = await this.sessions.revokeOtherActiveSessions(
            tx, user.id, AuthSessionScope.APPLICATION, sessionId, new Date(),
          );
          // D112 (Q-11), RA-BE-133: the phones signed out stop receiving the
          // account's notifications; the phone that changed it keeps its own.
          await enqueuePushInstallationsReleased(
            tx, user.id, dto.pushInstallationId ?? null,
          );
          return revoked;
        },
      );
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        throw new ConflictException("The account changed; try again");
      }
      throw error;
    }
    // The wrong code's attempt is kept (the transaction committed it).
    if (outcome === "currentInvalid") throw this.currentPhoneCodeInvalid();
    for (const revoked of outcome) {
      this.realtime.disconnectSession(revoked);
    }
    if (currentHash !== null) {
      await this.loginThrottle.clear(throttleSubject, "application");
    }
    return { passwordSet: true };
  }

  /**
   * Changing the account's phone, step 1 (V1 checklist 4.14): a code goes to
   * the new number, which no account may already use. Phones get lost or
   * replaced often in Yemen; without this the account was tied to one SIM.
   */
  async requestPhoneChange(
    currentUser: AuthenticatedUser,
    newPhoneInput: string,
    context: OtpDispatchContext = {},
  ): Promise<OtpRequestResponse> {
    await this.assertNotAdministratorPhone(currentUser);
    const phone = PhoneNormalizer.normalizeRequired(newPhoneInput);
    await this.assertNotOwnPhone(this.prisma, currentUser.id, phone);
    const { otpId: _otpId, ...response } = await this.issueOtp(
      phone,
      OtpPurpose.VERIFY_PHONE,
      context,
    );
    return response;
  }

  /**
   * RA-BE-141: a code to the account's current number, the proof that its
   * holder asks a sensitive change from a signed-in session: the phone
   * change (or the password instead) and the first password. A session
   * alone used to do both, so whoever held a signed-in phone or a stolen
   * token took the account to their number, or gave it a password of theirs.
   */
  async requestCurrentPhoneCode(
    currentUser: AuthenticatedUser,
    context: OtpDispatchContext = {},
  ): Promise<OtpRequestResponse> {
    const account = await this.users.findById(this.prisma, currentUser.id);
    if (!account?.phone || account.status !== UserStatus.ACTIVE) {
      throw new UnauthorizedException("User not found");
    }
    const { otpId: _otpId, ...response } = await this.issueOtp(
      account.phone,
      OtpPurpose.CURRENT_PHONE_PROOF,
      context,
    );
    return response;
  }

  /**
   * Step 2: the code proves the new number and [proof] (RA-BE-141) that
   * the account's holder asks; the account moves to it and every
   * application session ends, so each device signs in again with the new
   * number.
   */
  async confirmPhoneChange(
    currentUser: AuthenticatedUser,
    newPhoneInput: string,
    codeInput: string,
    proof: { currentCode?: string; currentPassword?: string } = {},
    context: OtpDispatchContext = {},
  ): Promise<{ changed: true; phone: string }> {
    await this.assertNotAdministratorPhone(currentUser);
    const phone = PhoneNormalizer.normalizeRequired(newPhoneInput);
    const code = this.requiredText(codeInput, "code");
    const currentCode = proof.currentCode?.trim() || null;
    const currentPassword = proof.currentPassword || null;
    if ((currentCode === null) === (currentPassword === null)) {
      throw new BadRequestException({
        statusCode: 400,
        code: "PHONE_CHANGE_PROOF_REQUIRED",
        message: "A code to the current phone or the account password is required",
      });
    }
    const device = context.device ?? null;
    const passwordThrottleSubject =
      currentPassword === null
        ? null
        : await this.assertPhoneChangePassword(currentUser.id, currentPassword, device);
    const now = new Date();
    let outcome: "changed" | "invalid" | "currentInvalid";
    let previousPhone: string | null = null;
    try {
      outcome = await runSerializableTransaction(this.prisma, async (tx) => {
        const [actor] = await lockUserLifecycleRowsForUpdateInTransaction(tx, [
          currentUser.id,
        ]);
        if (!actor || actor.status !== UserStatus.ACTIVE) {
          throw new UnauthorizedException("User not found");
        }
        await this.assertNotOwnPhone(tx, currentUser.id, phone);
        // The current number's code is claimed first, so a guess at it
        // counts whatever the new number's code says.
        let currentClaim: OtpClaimResult | null = null;
        if (currentCode !== null) {
          currentClaim = await this.claimCurrentPhoneCodeInTransaction(
            tx,
            currentUser.id,
            currentCode,
            now,
          );
          if (currentClaim.outcome === "invalid") {
            return "currentInvalid" as const;
          }
        }
        const claim = await this.claimOtpCodeInTransaction(tx, {
          phone,
          purpose: OtpPurpose.VERIFY_PHONE,
          code,
          now,
        });
        if (claim.outcome === "invalid") {
          // The current number's proof holds for the new code's retry.
          if (currentClaim?.outcome === "verified") {
            await this.otps.releaseClaim(tx, currentClaim.otp.id, now);
          }
          return "invalid" as const;
        }
        // RA-BE-21: only now, the number's code proven, may the answer say
        // the number has an account; it reaches whoever holds that number.
        await this.assertPhoneFree(tx, currentUser.id, phone);
        previousPhone = (await this.users.findById(tx, currentUser.id))?.phone ?? null;
        const changed = await this.users.changePhone(tx, currentUser.id, phone, now);
        if (changed.count !== 1) {
          throw new UnauthorizedException("User not found");
        }
        await this.lockRefreshSessionsInTransaction(
          tx,
          currentUser.id,
          AuthSessionScope.APPLICATION,
        );
        await this.sessions.revokeActiveScope(
          tx,
          currentUser.id,
          AuthSessionScope.APPLICATION,
          now,
        );
        await enqueueUserSessionsRevoked(tx, currentUser.id);
        return "changed" as const;
      });
    } catch (error) {
      // Another account took the number between the check and the write.
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2002"
      ) {
        throw this.phoneInUse();
      }
      throw error;
    }
    if (outcome === "currentInvalid") throw this.currentPhoneCodeInvalid();
    if (outcome === "invalid") throw this.otpInvalid();
    this.realtime.disconnectUser(currentUser.id);
    if (passwordThrottleSubject !== null) {
      await this.loginThrottle.clear(passwordThrottleSubject, "application", device);
    }
    if (previousPhone !== null && previousPhone !== phone) {
      await this.tellPreviousPhone(previousPhone);
    }
    return { changed: true, phone };
  }

  /**
   * RA-BE-141: the number the account left is told on WhatsApp, without the
   * new number, so a change its owner did not make does not pass unseen.
   * Only OpenWA sends free text (the Meta channel takes approved templates
   * only); the message counts on the WhatsApp messages' own daily budget
   * (RA-BE-34). The change is made: a message that fails is logged, not
   * raised.
   */
  private async tellPreviousPhone(previousPhone: string): Promise<void> {
    if (this.getOtpMode() !== "openwa") return;
    try {
      await this.transientDelivery.send(
        { phone: previousPhone, text: PHONE_CHANGED_NOTICE },
        "SECURITY_NOTICE",
      );
    } catch (error) {
      this.logger.warn(
        `The old number was not told of a phone change (${
          error instanceof Error ? error.name : "unknown error"
        })`,
      );
    }
  }

  /** RA-BE-141: claims the code sent to the account's current number. */
  private async claimCurrentPhoneCodeInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
    code: string,
    now: Date,
  ): Promise<OtpClaimResult> {
    const account = await this.users.findById(tx, userId);
    if (!account?.phone) return { outcome: "invalid" };
    return this.claimOtpCodeInTransaction(tx, {
      phone: account.phone,
      purpose: OtpPurpose.CURRENT_PHONE_PROOF,
      code,
      now,
    });
  }

  private currentPhoneCodeInvalid() {
    return new BadRequestException({
      statusCode: 400,
      code: "CURRENT_PHONE_CODE_INVALID",
      message: "The current phone's code is invalid or expired",
    });
  }

  /**
   * RA-BE-141: the password as the change's proof, counted by the password
   * lock as a sign-in is (RA-BE-148). Returns the lock's subject, cleared
   * once the change is made.
   */
  private async assertPhoneChangePassword(
    userId: string,
    password: string,
    device: string | null,
  ): Promise<string> {
    const account = await this.users.findById(this.prisma, userId);
    const throttleSubject = account?.phone ?? userId;
    await this.loginThrottle.reserveAttempt(throttleSubject, "application", device);
    const matches = await bcryptjs.compare(
      password,
      account?.passwordHash ?? AuthService.dummyPasswordHash,
    );
    if (!account?.passwordHash || !matches) {
      throw authError(
        HttpStatus.UNAUTHORIZED,
        AuthErrorCode.INVALID_CREDENTIALS,
        "Invalid credentials",
      );
    }
    return throttleSubject;
  }

  /**
   * RA-BE-19: an administrator's phone is the admin account's second factor
   * and its recovery. The application signs an administrator in with the
   * app password alone, so its phone change, one factor deep, would hand
   * both to another number. It changes with the admin provisioning only;
   * the write refuses it too (`AuthUserRepository.changePhone`).
   */
  private async assertNotAdministratorPhone(
    currentUser: AuthenticatedUser,
  ): Promise<void> {
    // RA-BE-127: an app session carries the administrator as USER, so the
    // session's role never refused here; a code went to the new number and
    // the write's own refusal came back as a general 401. The account's
    // stored role decides, before any code is sent.
    const administrator =
      currentUser.role === UserRole.ADMIN ||
      (await this.users.findById(this.prisma, currentUser.id))?.role ===
        UserRole.ADMIN;
    if (administrator) {
      throw new ForbiddenException({
        statusCode: 403,
        code: "ADMIN_PHONE_CHANGE_REFUSED",
        message: "رقم حساب الإدارة يتغيّر عند فريق أعرست، لا من التطبيق.",
      });
    }
  }

  /** The account's own number: nothing to change, and nothing said of anyone else. */
  private async assertNotOwnPhone(
    client: Prisma.TransactionClient,
    userId: string,
    phone: string,
  ): Promise<void> {
    const owner = await this.findUserByCanonicalPhone(client, phone);
    if (owner?.id === userId) {
      throw new BadRequestException({
        statusCode: 400,
        code: "PHONE_UNCHANGED",
        message: "This is already the account's phone",
      });
    }
  }

  /**
   * RA-BE-21: «PHONE_IN_USE» before any code told every signed-in account
   * whether any number has an account, for the price of a request. It is
   * said only after the number's code was claimed, to whoever holds it.
   */
  private async assertPhoneFree(
    client: Prisma.TransactionClient,
    userId: string,
    phone: string,
  ): Promise<void> {
    const owner = await this.findUserByCanonicalPhone(client, phone);
    if (owner && owner.id !== userId) throw this.phoneInUse();
  }

  private phoneInUse() {
    return new ConflictException({
      statusCode: 409,
      code: "PHONE_IN_USE",
      message: "Another account uses this phone",
    });
  }

  async requestOtp(
    dto: RequestOtpDto,
    context: OtpDispatchContext = {},
  ): Promise<OtpRequestResponse> {
    const phone = PhoneNormalizer.normalizeRequired(dto.phone);
    const purpose = dto.purpose;
    if (
      purpose === OtpPurpose.ADMIN_LOGIN ||
      purpose === OtpPurpose.ADMIN_RESET_PASSWORD ||
      purpose === OtpPurpose.ADMIN_ACCOUNT_METHOD ||
      purpose === OtpPurpose.ACCOUNT_METHOD ||
      purpose === OtpPurpose.INVITE_ACCESS
    ) {
      throw new BadRequestException("Unsupported OTP purpose");
    }
    const { otpId: _otpId, ...response } = await this.issueOtp(
      phone,
      purpose,
      context,
    );
    return response;
  }

  async requestInviteOtp(
    phoneInput: string,
    planInviteIdInput: string,
    expectedTokenHashInput: string,
    context: OtpDispatchContext = {},
    allowAcceptedCredentialRecovery = false,
  ): Promise<OtpRequestResponse> {
    const phone = PhoneNormalizer.normalizeRequired(phoneInput);
    const planInviteId = planInviteIdInput.trim();
    const expectedTokenHash = expectedTokenHashInput.trim();
    if (!planInviteId || !/^[a-f0-9]{64}$/.test(expectedTokenHash)) {
      throw this.inviteNotFoundForPhone();
    }
    const { otpId: _otpId, ...response } = await this.issueOtp(
      phone,
      OtpPurpose.INVITE_ACCESS,
      context,
      null,
      planInviteId,
      expectedTokenHash,
      allowAcceptedCredentialRecovery,
    );
    return response;
  }

  /**
   * D160 step 2: the channel, its breaker, then the quota. An open breaker
   * refuses here, before any quota is spent or the number's live code is
   * replaced, with the same answer for every number.
   */
  private async beginOtpDispatch(
    mode: ReturnType<AuthService["getOtpMode"]>,
    phone: string,
    purpose: OtpPurpose,
    context: OtpDispatchContext,
  ): Promise<OtpDispatch> {
    let selection: OtpChannelSelection;
    let admission: BreakerAdmission | null = null;
    const monitored = mode === "openwa";
    try {
      selection = this.requireOtpChannel(mode);
      if (monitored) admission = await openWaCircuitBreaker().admit();
    } catch {
      otpDeliveryOutcomesTotal.inc({ purpose, outcome: "unavailable" });
      throw otpDeliveryUnavailableError();
    }
    if (admission && !admission.admitted) {
      otpDeliveryOutcomesTotal.inc({ purpose, outcome: "circuit_open" });
      openWaDeliveryMonitor().record("AUTH_CODE", "REFUSED");
      throw otpChannelUnavailableError(
        Math.max(1, Math.ceil(admission.retryAfterMs / 1000)),
      );
    }
    const release = admission?.admitted ? admission.release : () => undefined;
    let quota: OtpQuotaReceipt | null = null;
    if (mode !== "dev") {
      try {
        // SEC-01: the administration's sign-in code, asked only after a
        // correct password, counts in its own day: strangers spending the
        // public day of codes no longer shut the admins out.
        quota =
          (await this.otpDispatchQuota.consume(
            phone,
            context,
            purpose === OtpPurpose.ADMIN_LOGIN ? "ADMIN_SIGN_IN" : "PUBLIC",
          )) ?? null;
      } catch (error) {
        release();
        throw error;
      }
    }
    return { selection, monitored, release, quota };
  }

  private async issueOtp(
    phone: string,
    purpose: OtpPurpose,
    context: OtpDispatchContext = {},
    prepared: OtpDispatch | null = null,
    planInviteId: string | null = null,
    expectedInviteTokenHash: string | null = null,
    allowAcceptedCredentialRecovery = false,
  ): Promise<IssuedOtpResponse> {
    const dispatch =
      prepared ??
      (await this.beginOtpDispatch(this.getOtpMode(), phone, purpose, context));
    let recordedInBackground = false;
    try {
      const code = dispatch.selection.generateCode();
      const codeHash = await hashOtpCode(code);
      const now = new Date();
      const expiresAt = new Date(
        now.getTime() + otpValidMinutes() * 60 * 1000,
      );

      const { otp, replacedOtpId, replacedAt } = await this.replaceActiveOtp(
        {
          phone,
          purpose,
          codeHash,
          expiresAt,
          maxAttempts: this.getOtpMaxAttempts(),
          planInviteId,
        },
        expectedInviteTokenHash,
        allowAcceptedCredentialRecovery,
      );
      const issued: IssuedOtpRecord = {
        otpId: otp.id,
        replacedOtpId,
        phone,
        purpose,
        planInviteId,
        replacedAt,
      };

      const delivery = settleOtpDelivery(
        dispatch.selection.channel.deliver(phone, code, purpose),
      );
      const settled = await withinOtpResponseBound(delivery);
      if (settled === null) {
        // The code is saved and may already be on its way: answer now and let
        // the receipt be recorded exactly as if it had arrived in time.
        recordedInBackground = true;
        this.recordLateOtpDelivery(delivery, dispatch, issued);
      } else {
        try {
          await this.recordOtpDelivery(settled, dispatch, issued);
        } catch (error) {
          // Nothing was sent either way: the answer stays «unavailable».
          if (settled.outcome !== "not_attempted") throw error;
          this.logger.error(
            `An unsent OTP could not be withdrawn or refunded (purpose ${purpose}): ${
              error instanceof Error ? error.name : "unknown error"
            }`,
          );
        }
        if (settled.outcome === "rejected") throw otpDeliveryUnavailableError();
        if (settled.outcome === "not_attempted") throw otpChannelUnavailableError();
      }
      const delivered: Omit<OtpDeliveryResult, "deliveryStatus"> & {
        deliveryStatus: IssuedOtpResponse["deliveryStatus"];
      } =
        settled?.outcome === "sent"
          ? settled.result
          : {
              delivery: "WHATSAPP" as const,
              deliveryStatus: "UNCERTAIN" as const,
              message: AuthService.otpDeliveryUncertainMessage,
            };

      return {
        otpId: otp.id,
        phone,
        purpose,
        expiresAt,
        delivery: delivered.delivery,
        deliveryStatus: delivered.deliveryStatus,
        ...(delivered.echoCode ? { code: delivered.echoCode } : {}),
        ...(delivered.message ? { message: delivered.message } : {}),
      };
    } finally {
      if (!recordedInBackground) dispatch.release();
    }
  }

  /**
   * The bookkeeping of one delivery outcome: an uncertain or sent code stays
   * usable, a definitive rejection consumes it so it can never be verified,
   * and a message never attempted (D160 step 2) withdraws its code, restores
   * the code it replaced and gives the quota back.
   */
  private async recordOtpDelivery(
    settled: SettledOtpDelivery,
    dispatch: OtpDispatch,
    issued: IssuedOtpRecord,
  ): Promise<void> {
    const { purpose } = issued;
    const monitor = dispatch.monitored ? openWaDeliveryMonitor() : null;
    if (settled.outcome === "not_attempted") {
      otpDeliveryOutcomesTotal.inc({ purpose, outcome: "not_attempted" });
      monitor?.record("AUTH_CODE", "NOT_ATTEMPTED");
      try {
        await this.withdrawUnsentOtp(issued);
      } finally {
        await dispatch.quota?.refund();
      }
      return;
    }
    if (settled.outcome === "rejected") {
      await this.otps.consumeIfActive(this.prisma, issued.otpId, new Date());
      otpDeliveryOutcomesTotal.inc({ purpose, outcome: "rejected" });
      monitor?.record("AUTH_CODE", "REJECTED");
      return;
    }
    const delivery =
      settled.outcome === "sent" ? settled.result.delivery : "WHATSAPP";
    otpDeliveryOutcomesTotal.inc({
      purpose,
      outcome:
        settled.outcome === "sent"
          ? settled.result.deliveryStatus.toLowerCase()
          : "uncertain",
    });
    monitor?.record(
      "AUTH_CODE",
      settled.outcome === "sent" && settled.result.deliveryStatus === "DELIVERED"
        ? "DELIVERED"
        : "UNCERTAIN",
    );
    otpRequestsTotal.inc({ delivery });
  }

  /**
   * D160 step 2: the unsent code ends and the code it replaced holds again
   * (D149, D161: an outage on our side ends nobody's code). Stamped after
   * [replacedAt] so the two are never confused. SERIALIZABLE, retried on a
   * serialization failure or deadlock like every such transaction here.
   */
  private async withdrawUnsentOtp(issued: IssuedOtpRecord): Promise<void> {
    const now = new Date(Math.max(Date.now(), issued.replacedAt.getTime() + 1));
    await runSerializableTransaction(this.prisma, (tx) =>
      this.otps.withdrawUnsent(tx, { ...issued, now }),
    );
  }

  private recordLateOtpDelivery(
    delivery: Promise<SettledOtpDelivery>,
    dispatch: OtpDispatch,
    issued: IssuedOtpRecord,
  ): void {
    const late: Promise<void> = delivery
      .then((settled) => this.recordOtpDelivery(settled, dispatch, issued))
      .catch((error: unknown) => {
        this.logger.error(
          `A late OTP delivery outcome could not be recorded (purpose ${issued.purpose}): ${
            error instanceof Error ? error.name : "unknown error"
          }`,
        );
      })
      .finally(() => {
        dispatch.release();
        this.lateOtpDeliveries.delete(late);
      });
    this.lateOtpDeliveries.add(late);
  }

  /**
   * dev -> local echo channel; whatsapp -> Meta Cloud API;
   * openwa -> temporary hardened OpenWA transport;
   * disabled -> null (feature off).
   */
  private resolveOtpChannel(mode: string): OtpChannelSelection | null {
    if (mode === "dev") {
      const fixedCode = this.getDevOtpCode();
      return {
        channel: new DevEchoOtpChannel(fixedCode),
        generateCode: () => fixedCode,
      };
    }
    if (mode === "whatsapp") {
      return {
        channel: new WhatsAppOtpChannel(),
        generateCode: generateProductionOtpCode,
      };
    }
    if (mode === "openwa") {
      return {
        channel: new OpenWaOtpChannel(),
        generateCode: generateProductionOtpCode,
      };
    }
    return null;
  }

  private requireOtpChannel(mode: string): OtpChannelSelection {
    try {
      const channel = this.resolveOtpChannel(mode);
      if (channel) return channel;
    } catch {
      // Channel configuration details are operational secrets and must never
      // escape through a public authentication response.
    }
    throw otpDeliveryUnavailableError();
  }

  async verifyOtp(dto: VerifyOtpDto): Promise<OtpVerifyResponse> {
    const phone = PhoneNormalizer.normalizeRequired(dto.phone);
    const code = this.requiredText(dto.code, "code");
    const purpose = dto.purpose;
    const now = new Date();

    if (purpose === OtpPurpose.INVITE_ACCESS) {
      throw new BadRequestException("Unsupported OTP purpose");
    }
    if (
      purpose === OtpPurpose.REGISTER ||
      purpose === OtpPurpose.RESET_PASSWORD ||
      purpose === OtpPurpose.ADMIN_RESET_PASSWORD
    ) {
      throw new BadRequestException(
        "Complete registration through POST /auth/register/complete",
      );
    }

    const result = await runSerializableTransaction(
      this.prisma,
      async (tx) => {
        let user = await this.findUserByCanonicalPhone(tx, phone);
        if (user) {
          await lockUserLifecycleRowsForUpdateInTransaction(tx, [user.id]);
          user = await this.users.findById(tx, user.id);
        }
        const otpClaim = await this.claimOtpCodeInTransaction(tx, {
          phone,
          purpose,
          code,
          now,
        });
        if (otpClaim.outcome === "invalid") {
          return { otpInvalid: true as const };
        }

        if (user?.status === "DISABLED") {
          return { error: this.otpInvalid() };
        }

        if (
          user?.role === UserRole.ADMIN &&
          purpose === OtpPurpose.LOGIN &&
          !user.appPasswordHash
        ) {
          return {
            error: authError(
              HttpStatus.NOT_FOUND,
              AuthErrorCode.ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF,
              "No application account exists for this verified phone",
              { phoneProof: signPhoneProof(this.jwtService, phone) },
            ),
          };
        }

        if (user) {
          user = await this.users.markPhoneVerified(tx, user, purpose === OtpPurpose.LOGIN, now);
        }

        if (!user) {
          // A new person who tried to sign in: the consumed code becomes a
          // short-lived proof `POST /auth/register/complete` accepts, so
          // signing up needs no second code.
          return {
            error: authError(
              HttpStatus.NOT_FOUND,
              AuthErrorCode.ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF,
              "No account exists for this verified phone",
              purpose === OtpPurpose.LOGIN
                ? { phoneProof: signPhoneProof(this.jwtService, phone) }
                : {},
            ),
          };
        }

        return {
          user,
          auth:
            purpose === OtpPurpose.LOGIN
              ? await this.createAuthResponse(user, false, tx)
              : undefined,
        };
      },
    ).catch((error: unknown) => {
        if (
          error instanceof Prisma.PrismaClientKnownRequestError &&
          error.code === "P2034"
        ) {
          otpVerificationsTotal.inc({ outcome: "failure" });
          throw this.otpInvalid();
        }
        throw error;
      });
    if ("otpInvalid" in result) {
      otpVerificationsTotal.inc({ outcome: "failure" });
      throw this.otpInvalid();
    }
    if ("error" in result) {
      // The code was proven and consumed, but the account outcome was
      // rejected (already exists / disabled / no app account). This is a
      // distinct signal from a genuine end-to-end success.
      otpVerificationsTotal.inc({ outcome: "verified_then_rejected" });
      throw result.error;
    }
    otpVerificationsTotal.inc({ outcome: "success" });
    const { user, auth } = result;

    return {
      verified: true,
      phone,
      purpose,
      ...(user ? { user: toSafeUser(user) } : {}),
      ...(auth
        ? {
            accessToken: auth.accessToken,
            refreshToken: auth.refreshToken,
            refreshTokenExpiresAt: auth.refreshTokenExpiresAt,
          }
        : {}),
    };
  }

  async verifyInviteOtp(
    input: InviteOtpVerifyInput,
  ): Promise<OtpVerifyResponse> {
    const cleanToken = input.token.trim();
    if (!/^[A-Za-z0-9_-]{43}$/.test(cleanToken)) {
      throw this.inviteNotFoundForPhone();
    }

    const phone = PhoneNormalizer.normalizeRequired(input.phone);
    const code = this.requiredText(input.code, "code");
    const name = input.name?.trim() ?? "";
    const password = input.password ?? "";
    // Setting up an application account needs the name only; the password is
    // optional (an administrator's application identity still needs one).
    const hasAccountSetup = name.length > 0;
    const now = new Date();
    const tokenHash = createHash("sha256").update(cleanToken).digest("hex");
    const inviteSeed = await this.collaboration.findLivePlanInvite(
      this.prisma,
      { tokenHash, normalizedPhone: phone, now },
    );
    if (!inviteSeed) {
      throw this.inviteNotFoundForPhone();
    }

    const existingUser = await this.findUserByCanonicalPhone(
      this.prisma,
      phone,
    );
    if (inviteSeed.acceptedAt) {
      if (!existingUser || existingUser.appAccountActivatedAt) {
        throw this.inviteNotFoundForPhone();
      }
      const existingMembership = await this.collaboration.getMembership(
        this.prisma,
        inviteSeed.weddingPlanId,
        existingUser.id,
      );
      if (!existingMembership) throw this.inviteNotFoundForPhone();
    }
    const accountSetupRequired =
      !existingUser ||
      !existingUser.appAccountActivatedAt ||
      (!existingUser.phoneVerifiedAt &&
        existingUser.role !== UserRole.ADMIN) ||
      (existingUser.role === UserRole.ADMIN && !existingUser.appPasswordHash);
    if (
      accountSetupRequired &&
      (!hasAccountSetup ||
        (existingUser?.role === UserRole.ADMIN && password.length === 0))
    ) {
      throw this.inviteAccountSetupRequired();
    }

    const passwordHash =
      hasAccountSetup && password.length > 0
        ? await hashPassword(password)
        : null;

    let result: InviteOtpVerificationResult;
    try {
      result = await runSerializableTransaction(
        this.prisma,
        async (tx) => {
          let user = await this.findUserByCanonicalPhone(tx, phone);
          if (user) {
            await lockUserLifecycleRowsForUpdateInTransaction(tx, [user.id]);
            user = await this.users.findById(tx, user.id);
          }
          const inviteLocked =
            await this.collaboration.lockPlanInviteForUpdateInTransaction(
              tx,
              inviteSeed.id,
            );
          if (!inviteLocked) {
            return { error: this.inviteNotFoundForPhone() };
          }
          const invite = await this.collaboration.findLivePlanInvite(tx, {
            id: inviteSeed.id,
            tokenHash,
            normalizedPhone: phone,
            now,
          });
          if (!invite) {
            return { error: this.inviteNotFoundForPhone() };
          }
          if (invite.acceptedAt) {
            if (!user || user.appAccountActivatedAt) {
              return { error: this.inviteNotFoundForPhone() };
            }
            const existingMembership = await this.collaboration.getMembership(
              tx,
              invite.weddingPlanId,
              user.id,
            );
            if (!existingMembership) {
              return { error: this.inviteNotFoundForPhone() };
            }
          }

          const otpClaim = await this.claimOtpCodeInTransaction(tx, {
            phone,
            purpose: OtpPurpose.INVITE_ACCESS,
            planInviteId: invite.id,
            code,
            now,
          });
          if (otpClaim.outcome === "invalid") {
            return { otpInvalid: true as const };
          }

          const accountSetupRequired =
            !user ||
            !user.appAccountActivatedAt ||
            (!user.phoneVerifiedAt && user.role !== UserRole.ADMIN) ||
            (user.role === UserRole.ADMIN && !user.appPasswordHash);
          if (
            accountSetupRequired &&
            (!hasAccountSetup ||
              (user?.role === UserRole.ADMIN && !passwordHash))
          ) {
            return { error: this.inviteAccountSetupRequired() };
          }

          if (user?.status === "DISABLED") {
            return {
              error: authError(
                HttpStatus.FORBIDDEN,
                AuthErrorCode.ACCOUNT_DISABLED_AFTER_PHONE_PROOF,
                "This account is disabled",
              ),
            };
          }

          if (!user) {
            user = await this.users.createApplicationUser(tx, name, phone, passwordHash, now);
          } else if (
            user.role === UserRole.ADMIN &&
            !user.appAccountActivatedAt
          ) {
            const claimed = await this.users.claimInviteAdminApplication(
              tx, user, name, phone, passwordHash!, now,
            );
            if (claimed.count !== 1) {
              return {
                error: authError(
                  HttpStatus.CONFLICT,
                  AuthErrorCode.ADMIN_APP_PASSWORD_ALREADY_SET,
                  "The application password is already configured",
                ),
              };
            }
            user = await this.users.requireById(tx, user.id);
          } else if (
            !user.phoneVerifiedAt ||
            !user.appAccountActivatedAt
          ) {
            user = await this.users.completeInviteAccountSetup(
              tx, user.id, name, phone, passwordHash, now,
            );
          } else {
            user = await this.users.touchLastLogin(tx, user.id, now);
          }

          return {
            auth: await this.createAuthResponse(user, false, tx),
          };
        },
      );
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        otpVerificationsTotal.inc({ outcome: "failure" });
        throw this.otpInvalid();
      }
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2002"
      ) {
        throw authError(
          HttpStatus.CONFLICT,
          AuthErrorCode.ACCOUNT_ALREADY_EXISTS,
          "An account already exists for this phone",
        );
      }
      throw error;
    }

    if ("otpInvalid" in result) {
      otpVerificationsTotal.inc({ outcome: "failure" });
      throw this.otpInvalid();
    }
    if ("error" in result) {
      otpVerificationsTotal.inc({ outcome: "verified_then_rejected" });
      throw result.error;
    }

    otpVerificationsTotal.inc({ outcome: "success" });
    return {
      verified: true,
      phone,
      purpose: OtpPurpose.INVITE_ACCESS,
      user: result.auth.user,
      accessToken: result.auth.accessToken,
      refreshToken: result.auth.refreshToken,
      refreshTokenExpiresAt: result.auth.refreshTokenExpiresAt,
    };
  }

  private inviteAccountSetupRequired() {
    return authError(
      HttpStatus.CONFLICT,
      AuthErrorCode.INVITE_ACCOUNT_SETUP_REQUIRED,
      "Complete the account setup to continue this invitation",
    );
  }

  /**
   * Issues a RESET_PASSWORD OTP. Never reveals whether the phone belongs to
   * an account: the OTP is created for any well-formed phone, and only the
   * device holding that phone can complete the reset.
   */
  async requestPasswordReset(
    dto: PasswordResetRequestDto,
    context: OtpDispatchContext = {},
  ): Promise<OtpRequestResponse> {
    return this.requestOtp(
      {
        phone: dto.phone,
        purpose: OtpPurpose.RESET_PASSWORD,
      },
      context,
    );
  }

  /**
   * Q-52 (أ, D124), RA-OP-21: the public site's deletion page asks a code for
   * the registered number. As the password reset, it is issued for any
   * well-formed number, so the answer says nothing of whether the number has
   * an account; only the phone holding it can use the code. The number's,
   * phone's, address's and app's code limits count it as every code.
   */
  async requestWebAccountDeletionCode(
    phoneInput: string,
    context: OtpDispatchContext = {},
  ): Promise<OtpRequestResponse> {
    const phone = PhoneNormalizer.normalizeRequired(phoneInput);
    const { otpId: _otpId, ...response } = await this.issueOtp(
      phone,
      OtpPurpose.ACCOUNT_DELETION_WEB,
      context,
    );
    return response;
  }

  /**
   * Q-52 (أ): claims the deletion page's code and answers the application
   * account the number belongs to, whose deletion the page then asks. Before
   * the code is proven a number without an account reads as a wrong code;
   * after it, its holder is told there is no account (or that it is
   * disabled), as the password reset does.
   */
  async claimWebAccountDeletionCode(
    phoneInput: string,
    codeInput: string,
  ): Promise<string> {
    const phone = PhoneNormalizer.normalizeRequired(phoneInput);
    const code = this.requiredText(codeInput, "code");
    const now = new Date();
    let result:
      | { otpInvalid: true }
      | { error: ReturnType<typeof authError> }
      | { userId: string };
    try {
      result = await runSerializableTransaction(this.prisma, async (tx) => {
        let user = await this.findUserByCanonicalPhone(
          tx,
          phone,
          PhoneNormalizer.lookupVariants(phone),
        );
        if (user) {
          await lockUserLifecycleRowsForUpdateInTransaction(tx, [user.id]);
          user = await this.users.findById(tx, user.id);
        }
        const claim = await this.claimOtpCodeInTransaction(tx, {
          phone,
          purpose: OtpPurpose.ACCOUNT_DELETION_WEB,
          code,
          now,
        });
        if (claim.outcome === "invalid") return { otpInvalid: true as const };
        if (!user || !user.appAccountActivatedAt) {
          return {
            error: authError(
              HttpStatus.NOT_FOUND,
              AuthErrorCode.ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF,
              "No application account exists for this verified phone",
            ),
          };
        }
        if (user.status !== UserStatus.ACTIVE) {
          return {
            error: authError(
              HttpStatus.FORBIDDEN,
              AuthErrorCode.ACCOUNT_DISABLED_AFTER_PHONE_PROOF,
              "This account is disabled",
            ),
          };
        }
        return { userId: user.id };
      });
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        otpVerificationsTotal.inc({ outcome: "failure" });
        throw this.otpInvalid();
      }
      throw error;
    }
    if ("otpInvalid" in result) {
      otpVerificationsTotal.inc({ outcome: "failure" });
      throw this.otpInvalid();
    }
    if ("error" in result) {
      otpVerificationsTotal.inc({ outcome: "verified_then_rejected" });
      throw result.error;
    }
    otpVerificationsTotal.inc({ outcome: "success" });
    return result.userId;
  }

  /**
   * Consumes a RESET_PASSWORD OTP, sets the new password, and revokes every
   * refresh token so stolen sessions die with the old password.
   */
  async confirmPasswordReset(
    dto: PasswordResetConfirmDto,
    context: OtpDispatchContext = {},
  ): Promise<{ reset: true; phone: string }> {
    const phone = PhoneNormalizer.normalizeRequired(dto.phone);
    const now = new Date();
    const passwordHash = await hashPassword(dto.newPassword);
    let result: PasswordResetResult;
    try {
      result = await runSerializableTransaction(this.prisma, async (tx) => {
        let user = await this.findUserByCanonicalPhone(
          tx,
          phone,
          PhoneNormalizer.lookupVariants(phone),
        );
        if (user) {
          await lockUserLifecycleRowsForUpdateInTransaction(tx, [user.id]);
          user = await this.users.findById(tx, user.id);
        }
        const otpClaim = await this.claimOtpCodeInTransaction(tx, {
          phone,
          purpose: OtpPurpose.RESET_PASSWORD,
          code: dto.code,
          now,
        });
        if (otpClaim.outcome === "invalid") {
          return { otpInvalid: true as const };
        }
        if (!user) {
          return {
            error: authError(
              HttpStatus.NOT_FOUND,
              AuthErrorCode.ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF,
              "No application account exists for this verified phone",
            ),
          };
        }
        if (user.status === "DISABLED") {
          return {
            error: authError(
              HttpStatus.FORBIDDEN,
              AuthErrorCode.ACCOUNT_DISABLED_AFTER_PHONE_PROOF,
              "This account is disabled",
            ),
          };
        }
        if (user.role === UserRole.ADMIN && !user.appPasswordHash) {
          return {
            error: authError(
              HttpStatus.NOT_FOUND,
              AuthErrorCode.ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF,
              "No application account exists for this verified phone",
            ),
          };
        }

        await this.users.resetApplicationPassword(tx, user, passwordHash, now);
        await this.sessions.revokeActiveScope(tx, user.id, AuthSessionScope.APPLICATION, now);
        await enqueueUserSessionsRevoked(tx, user.id);
        return { reset: true as const, userId: user.id };
      });
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        otpVerificationsTotal.inc({ outcome: "failure" });
        throw this.otpInvalid();
      }
      throw error;
    }

    if ("otpInvalid" in result) {
      otpVerificationsTotal.inc({ outcome: "failure" });
      throw this.otpInvalid();
    }
    if ("error" in result) {
      // The code was proven and consumed, but the account outcome was
      // rejected (already exists / disabled / no app account). This is a
      // distinct signal from a genuine end-to-end success.
      otpVerificationsTotal.inc({ outcome: "verified_then_rejected" });
      throw result.error;
    }
    otpVerificationsTotal.inc({ outcome: "success" });
    // The old password's sessions were just revoked; sever any live realtime
    // channel a lost/stolen device might still hold open.
    this.realtime.disconnectUser(result.userId);
    // RA-BE-148: the number's ceiling and the window of the phone that reset.
    await this.loginThrottle.clear(phone, "application", context.device ?? null);
    return { reset: true, phone };
  }

  async requestAdminPasswordReset(
    dto: AdminPasswordResetRequestDto,
    context: OtpDispatchContext = {},
  ): Promise<AdminPasswordResetPendingResponse> {
    const phone = PhoneNormalizer.normalizeRequired(dto.phone);
    // The breaker and the quota first, for every number alike (D160).
    const dispatch = await this.beginOtpDispatch(
      this.getOtpMode(),
      phone,
      OtpPurpose.ADMIN_RESET_PASSWORD,
      context,
    );

    const challengeToken = randomBytes(32).toString("hex");
    const subjectHash = LoginThrottleService.subjectHash(phone, "admin");
    let candidate: Awaited<ReturnType<AuthService["findUserByCanonicalPhone"]>>;
    try {
      candidate = await this.findUserByCanonicalPhone(
        this.prisma,
        phone,
        PhoneNormalizer.lookupVariants(phone),
      );
    } catch (error) {
      dispatch.release();
      throw error;
    }
    const admin =
      candidate?.role === UserRole.ADMIN && candidate.status === "ACTIVE"
        ? candidate
        : null;

    // Send the same OTP flow for every well-formed phone. This keeps status,
    // body, bcrypt work and transport timing independent of account existence.
    const issued = await this.issueOtp(
      phone,
      OtpPurpose.ADMIN_RESET_PASSWORD,
      context,
      dispatch,
    );
    const now = new Date();
    const expiresAt = new Date(
      Math.min(issued.expiresAt.getTime(), now.getTime() + 10 * 60_000),
    );

    await runSerializableTransaction(this.prisma, async (tx) => {
      if (admin) {
        await lockUserLifecycleRowsForUpdateInTransaction(tx, [admin.id]);
        await this.lockAdminLoginChallengesInTransaction(tx, admin.id);
        await this.lockAdminPasswordResetChallengesInTransaction(tx, {
          userId: admin.id,
        });
      } else {
        await this.lockAdminPasswordResetChallengesInTransaction(tx, {
          subjectHash,
        });
      }
      const issuedOtp = await this.otps.issuedConsumedAt(tx, issued.otpId);
      const superseded = issuedOtp.consumedAt !== null;
      await this.challenges.createAdminReset(tx, {
        userId: admin?.id ?? null, otpId: issued.otpId,
        tokenHash: hashRefreshToken(challengeToken), subjectHash,
        expiresAt, superseded, now,
      });
    });

    return {
      accepted: true,
      challengeToken,
      expiresAt,
      retryAfterSeconds: 60,
      deliveryStatus: issued.deliveryStatus,
    };
  }

  /**
   * Step 1 of admin recovery: proves and consumes the WhatsApp code, then
   * opens a fresh window for choosing the new password, so typing it never
   * races the code's expiry.
   */
  async verifyAdminPasswordReset(
    dto: AdminPasswordResetVerifyDto,
  ): Promise<{ verified: true; expiresAt: Date }> {
    const now = new Date();
    const challengeSeed = await this.challenges.findAdminResetSeed(
      this.prisma, hashRefreshToken(dto.challengeToken),
    );
    if (!challengeSeed) {
      await bcryptjs.compare(dto.code, AuthService.dummyOtpCodeHash);
      throw this.adminResetInvalid();
    }
    const verifiedUntil = new Date(
      now.getTime() + AuthService.adminResetPasswordWindowMs,
    );

    try {
      const result = await runSerializableTransaction(
        this.prisma,
        async (tx) => {
          await this.lockAdminResetChallengeInTransaction(tx, challengeSeed);
          const challenge = await this.challenges.findAdminReset(tx, challengeSeed.id);
          if (
            !challenge ||
            challenge.consumedAt ||
            challenge.verifiedAt ||
            challenge.expiresAt <= now ||
            challenge.attempts >= challenge.maxAttempts
          ) {
            if (challenge && !challenge.consumedAt && !challenge.verifiedAt) {
              await this.recordFailedAdminResetAttemptInTransaction(
                tx,
                challenge.id,
                challenge.maxAttempts,
                now,
              );
            }
            return {
              invalid: true as const,
              otpVerified: false as const,
              compareDummy: true as const,
            };
          }

          const otpClaim = await this.claimOtpCodeInTransaction(tx, {
            otpId: challenge.otpId,
            phone: challenge.otp.phone,
            purpose: OtpPurpose.ADMIN_RESET_PASSWORD,
            code: dto.code,
            now,
          });
          if (otpClaim.outcome === "invalid") {
            await this.recordFailedAdminResetAttemptInTransaction(
              tx,
              challenge.id,
              challenge.maxAttempts,
              now,
            );
            return {
              invalid: true as const,
              otpVerified: false as const,
              compareDummy: false as const,
            };
          }

          if (!this.isEligibleAdminReset(challenge)) {
            await this.challenges.consumeAdminResetIfActive(tx, challenge.id, now);
            return { invalid: true as const, otpVerified: true as const };
          }

          const marked = await this.challenges.markAdminResetVerified(
            tx, challenge.id, challenge.maxAttempts, now, verifiedUntil,
          );
          if (marked.count !== 1) {
            return { invalid: true as const, otpVerified: true as const };
          }
          return { verified: true as const };
        },
      );
      if ("invalid" in result) {
        if ("compareDummy" in result && result.compareDummy) {
          await bcryptjs.compare(dto.code, AuthService.dummyOtpCodeHash);
        }
        otpVerificationsTotal.inc({
          outcome: result.otpVerified ? "verified_then_rejected" : "failure",
        });
        throw this.adminResetInvalid();
      }
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        throw this.adminResetInvalid();
      }
      throw error;
    }
    otpVerificationsTotal.inc({ outcome: "success" });
    return { verified: true, expiresAt: verifiedUntil };
  }

  /** Step 2 of admin recovery: sets the password on a verified challenge, once. */
  async confirmAdminPasswordReset(
    dto: AdminPasswordResetConfirmDto,
  ): Promise<{ reset: true }> {
    const now = new Date();
    const challengeSeed = await this.challenges.findAdminResetSeed(
      this.prisma, hashRefreshToken(dto.challengeToken),
    );
    if (!challengeSeed) throw this.adminResetInvalid();

    const passwordHash = await hashPassword(dto.newPassword);

    try {
      const result = await runSerializableTransaction(
        this.prisma,
        async (tx) => {
          await this.lockAdminResetChallengeInTransaction(tx, challengeSeed);
          const challenge = await this.challenges.findAdminReset(tx, challengeSeed.id);
          if (
            !challenge ||
            challenge.consumedAt ||
            !challenge.verifiedAt ||
            challenge.expiresAt <= now
          ) {
            return { invalid: true as const };
          }
          if (!this.isEligibleAdminReset(challenge)) {
            await this.challenges.consumeAdminResetIfActive(tx, challenge.id, now);
            return { invalid: true as const };
          }

          const claimed = await this.challenges.claimAdminReset(tx, challenge.id, now);
          if (claimed.count !== 1) {
            return { invalid: true as const };
          }

          await this.lockRefreshSessionsInTransaction(
            tx,
            challenge.userId!,
            AuthSessionScope.ADMIN,
          );

          const updated = await this.users.resetAdministratorPassword(
            tx, challenge.userId!, passwordHash,
          );
          if (updated.count !== 1) {
            return { invalid: true as const };
          }

          await this.sessions.revokeActiveScope(tx, challenge.userId!, AuthSessionScope.ADMIN, now);
          await this.challenges.consumeActiveAdminLogins(tx, challenge.userId!, now);
          await this.challenges.consumeActiveAdminResetsByUser(tx, challenge.userId!, now);
          await this.otps.consumeAdministratorCodes(tx, challenge.user!.phone!, now);
          await this.sessions.clearLoginThrottle(tx, challenge.subjectHash);
          return { reset: true as const };
        },
      );
      if ("invalid" in result) throw this.adminResetInvalid();
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2034"
      ) {
        throw this.adminResetInvalid();
      }
      throw error;
    }
    return { reset: true };
  }

  /** Recovery lock order: User, AdminLoginChallenge, AdminPasswordResetChallenge. */
  private async lockAdminResetChallengeInTransaction(
    tx: Prisma.TransactionClient,
    seed: { id: string; userId: string | null },
  ): Promise<void> {
    if (seed.userId) {
      await lockUserLifecycleRowsForUpdateInTransaction(tx, [seed.userId]);
      await this.lockAdminLoginChallengesInTransaction(tx, seed.userId);
      await this.lockAdminPasswordResetChallengesInTransaction(tx, {
        userId: seed.userId,
      });
    } else {
      await this.lockAdminPasswordResetChallengesInTransaction(tx, {
        challengeId: seed.id,
      });
    }
  }

  /** The challenge still belongs to an active administrator with the code's phone. */
  private isEligibleAdminReset(challenge: {
    user: { role: UserRole; status: string; phone: string | null } | null;
    otp: { phone: string };
  }): boolean {
    return (
      challenge.user?.role === UserRole.ADMIN &&
      challenge.user.status === "ACTIVE" &&
      challenge.user.phone === challenge.otp.phone
    );
  }

  private async createAuthResponse(
    user: User,
    adminMfa = false,
    client: PrismaService | Prisma.TransactionClient = this.prisma,
  ): Promise<AuthResponse> {
    if (
      !canStartAccountSession(user, adminMfa)
    ) {
      throw authError(
        HttpStatus.UNAUTHORIZED,
        AuthErrorCode.PHONE_VERIFICATION_REQUIRED,
        "Phone verification is required",
      );
    }
    const refreshToken = createRefreshTokenValue(
      adminMfa ? "admin" : "application",
    );
    const refreshTokenExpiresAt = refreshTokenExpiry(
      new Date(),
      adminMfa ? "admin" : "application",
    );
    const refreshSession = await this.sessions.create(
      client, user.id, hashRefreshToken(refreshToken),
      adminMfa ? AuthSessionScope.ADMIN : AuthSessionScope.APPLICATION,
      refreshTokenExpiresAt,
    );
    return {
      user: toSafeUser(user, adminMfa),
      accessToken: this.signToken(
        user.id,
        user.phone,
        adminMfa ? "admin" : "application",
        refreshSession.id,
      ),
      refreshToken,
      refreshTokenExpiresAt,
    };
  }

  private async findUserByCanonicalPhone(
    client: PrismaService | Prisma.TransactionClient,
    phone: string,
    variants = PhoneNormalizer.lookupVariants(phone),
  ): Promise<User | null> {
    return this.users.findByCanonicalPhone(client, phone, variants);
  }

  private otpInvalid() {
    return authError(
      HttpStatus.BAD_REQUEST,
      AuthErrorCode.OTP_INVALID_OR_EXPIRED,
      "OTP code is invalid or expired",
    );
  }

  private inviteNotFoundForPhone() {
    return authError(
      HttpStatus.NOT_FOUND,
      AuthErrorCode.INVITE_NOT_FOUND_FOR_PHONE,
      "No active invitation matches this phone",
    );
  }

  private adminResetInvalid() {
    return authError(
      HttpStatus.BAD_REQUEST,
      AuthErrorCode.ADMIN_RESET_INVALID_OR_EXPIRED,
      "Admin password reset is invalid or expired",
    );
  }

  private async recordFailedAdminResetAttemptInTransaction(
    tx: Prisma.TransactionClient,
    challengeId: string,
    maxAttempts: number,
    now: Date,
  ): Promise<void> {
    await this.challenges.recordFailedAdminResetAttempt(tx, challengeId, maxAttempts, now);
  }

  private signToken(
    userId: string,
    phone: string | null,
    scope: JwtPayload["scope"],
    sessionId: string,
  ): string {
    if (!sessionId) {
      throw new Error("Access-token scope and session are inconsistent");
    }
    const payload: JwtPayload = {
      sub: userId,
      phone,
      scope,
      sid: sessionId,
      ...(scope === "admin" ? { amr: "admin_mfa" as const } : {}),
    };
    return this.jwtService.sign(payload);
  }

  private async replaceActiveOtp(
    data: Pick<
      Prisma.OtpCodeUncheckedCreateInput,
      | "phone"
      | "purpose"
      | "codeHash"
      | "expiresAt"
      | "maxAttempts"
      | "planInviteId"
    >,
    expectedInviteTokenHash: string | null = null,
    allowAcceptedCredentialRecovery = false,
  ): Promise<{ otp: OtpCode; replacedOtpId: string | null; replacedAt: Date }> {
    for (let attempt = 0; attempt < 3; attempt++) {
      const now = new Date();
      try {
        const { otp, replacedOtpId } = await this.prisma.$transaction(
          async (tx) => {
            if (data.planInviteId) {
              if (!expectedInviteTokenHash) {
                throw this.inviteNotFoundForPhone();
              }
              const inviteLocked =
                await this.collaboration.lockPlanInviteForUpdateInTransaction(
                  tx,
                  data.planInviteId,
                );
              if (!inviteLocked) {
                throw this.inviteNotFoundForPhone();
              }
              const activeInvite = await this.collaboration.findLivePlanInvite(
                tx,
                {
                  id: data.planInviteId,
                  tokenHash: expectedInviteTokenHash,
                  normalizedPhone: data.phone,
                  now,
                  accepted: allowAcceptedCredentialRecovery,
                },
              );
              if (!activeInvite) {
                throw this.inviteNotFoundForPhone();
              }
            }
            return this.otps.replaceActive(tx, data, now);
          },
          { isolationLevel: Prisma.TransactionIsolationLevel.Serializable },
        );
        // The live code was ended at [now]: D160 step 2 restores it, by its
        // id, if the new code's message is never attempted.
        return { otp, replacedOtpId, replacedAt: now };
      } catch (error) {
        if (
          data.planInviteId &&
          error instanceof Prisma.PrismaClientKnownRequestError &&
          error.code === "P2003"
        ) {
          throw this.inviteNotFoundForPhone();
        }
        const databaseCode =
          error instanceof Prisma.PrismaClientKnownRequestError
            ? String(
                (error.meta as Record<string, unknown> | undefined)?.code ?? "",
              )
            : "";
        const retryable =
          error instanceof Prisma.PrismaClientKnownRequestError &&
          (error.code === "P2002" ||
            error.code === "P2034" ||
            (error.code === "P2010" &&
              (databaseCode === "40001" || databaseCode === "40P01")));
        if (!retryable) {
          throw error;
        }
        if (attempt === 2) {
          throw otpDeliveryUnavailableError();
        }
      }
    }

    throw otpDeliveryUnavailableError();
  }

  private async claimOtpCodeInTransaction(
    tx: Prisma.TransactionClient,
    input: {
      otpId?: string;
      phone: string;
      purpose: OtpPurpose;
      planInviteId?: string | null;
      code: string;
      now: Date;
    },
  ): Promise<OtpClaimResult> {
    if (this.getOtpMode() === "disabled") {
      throw otpDeliveryUnavailableError();
    }
    if (this.getOtpMode() !== "dev" && input.code === this.getDevOtpCode()) {
      return { outcome: "invalid" };
    }
    return this.otps.claim(tx, input);
  }

  private getOtpMode(): "dev" | "whatsapp" | "openwa" | "disabled" {
    const configured = (process.env.AUTH_OTP_MODE ?? "").trim().toLowerCase();
    if (configured === "dev") {
      return process.env.NODE_ENV === "production" ? "disabled" : "dev";
    }
    if (
      configured === "whatsapp" ||
      configured === "openwa" ||
      configured === "disabled"
    ) {
      return configured;
    }
    return process.env.NODE_ENV === "production" ? "disabled" : "dev";
  }

  private getDevOtpCode(): string {
    const configured = (process.env.AUTH_DEV_OTP_CODE ?? "").trim();
    if (/^\d{6}$/.test(configured)) return configured;
    return "123456";
  }

  private getOtpMaxAttempts(): number {
    const configured = Number(process.env.OTP_MAX_ATTEMPTS ?? 5);
    if (!Number.isFinite(configured) || configured < 1) return 5;
    return Math.min(Math.floor(configured), 10);
  }

  private requiredText(value: string, field: string): string {
    const trimmed = value.trim();
    if (!trimmed) {
      throw new BadRequestException(`${field} must not be empty`);
    }
    return trimmed;
  }
}
