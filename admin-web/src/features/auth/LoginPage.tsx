import { FormEvent, type InputHTMLAttributes, useEffect, useState } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router-dom';
import {
  confirmAdminPasswordReset,
  requestAdminPasswordReset,
  verifyAdminPasswordReset,
  type OtpDeliveryStatus,
} from './transport';
import { safeAdminReturnPath } from './admin-return-path';
import { useAuth } from './AuthProvider';
import { DeskButton, DeskNote } from '../../design_system/Desk';
import { latinDigits } from '../../platform/i18n/numbers';
import '../../styles/desk.css';

/** A desk field: the label above its box (akit). */
function Field({ label, ...input }: InputHTMLAttributes<HTMLInputElement> & { label: string }) {
  return (
    <label className="desk-field">
      {label}
      <input {...input} />
    </label>
  );
}

// Recovery is three screens: the phone, the WhatsApp code, then the new
// password. The code is verified on its own screen, so choosing a password
// never races the code's expiry (the backend then allows 15 minutes).
type RecoveryStep = 'phone' | 'code' | 'password' | null;

function neutralRecoveryNotice(deliveryStatus: OtpDeliveryStatus): string {
  return deliveryStatus === 'DELIVERED'
    ? 'إذا كان الرقم مرتبطًا بحساب إدارة نشط، فقد سُلّم رمز الاستعادة إلى واتساب.'
    : 'قُبل طلب الاستعادة، لكن لم نتأكد من وصول الرمز إلى واتساب بعد.';
}

// The application rule (RA-BE-149): any letters or digits, 8 or more; only a
// new password is checked, a password set before still signs in. Admin
// sign-in always asks for a WhatsApp code as well.
// The server's limit is 72 bytes (MaxUtf8Bytes): an Arabic letter takes two.
function passwordProblem(value: string): string | null {
  if (value.length < 8) return 'كلمة المرور يجب أن تكون 8 خانات على الأقل.';
  if (new TextEncoder().encode(value).length > 72) {
    return 'كلمة المرور طويلة: 72 حرفًا إنجليزيًا أو 36 عربيًا على الأكثر.';
  }
  return null;
}

export function LoginPage() {
  const {
    user,
    login,
    verifyMfa,
    cancelMfa,
    challenge,
    isLoading,
    error,
  } = useAuth();
  const [phone, setPhone] = useState('');
  const [password, setPassword] = useState('');
  const [code, setCode] = useState('');
  const [rememberDevice, setRememberDevice] = useState(false);
  const [recoveryStep, setRecoveryStep] = useState<RecoveryStep>(null);
  const [recoveryPhone, setRecoveryPhone] = useState('');
  const [recoveryChallengeToken, setRecoveryChallengeToken] = useState('');
  const [recoveryCode, setRecoveryCode] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [newPasswordConfirmation, setNewPasswordConfirmation] = useState('');
  const [recoveryError, setRecoveryError] = useState<string | null>(null);
  const [recoveryNotice, setRecoveryNotice] = useState<string | null>(null);
  const [recoveryDeliveryStatus, setRecoveryDeliveryStatus] = useState<
    OtpDeliveryStatus | null
  >(null);
  const [loginNotice, setLoginNotice] = useState<string | null>(null);
  const [isRecoveryLoading, setIsRecoveryLoading] = useState(false);
  const [retryRemaining, setRetryRemaining] = useState(0);
  const navigate = useNavigate();
  const location = useLocation();
  const returnPath = safeAdminReturnPath(
    (location.state as { from?: { pathname?: string } } | null)?.from?.pathname,
  );

  useEffect(() => {
    if (recoveryStep !== 'code' || retryRemaining <= 0) return undefined;
    const timeout = window.setTimeout(
      () => setRetryRemaining((remaining) => Math.max(0, remaining - 1)),
      1_000,
    );
    return () => window.clearTimeout(timeout);
  }, [recoveryStep, retryRemaining]);

  if (user) return <Navigate to={returnPath} replace />;

  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    if (recoveryStep === 'phone') {
      await requestRecoveryCode();
      return;
    }
    if (recoveryStep === 'code') {
      await verifyRecoveryCode();
      return;
    }
    if (recoveryStep === 'password') {
      await completeRecovery();
      return;
    }

    try {
      setLoginNotice(null);
      if (challenge) {
        await verifyMfa(code, rememberDevice);
        navigate(returnPath, { replace: true });
      } else {
        await login(phone.trim(), password);
        setPassword('');
      }
    } catch {
      // AuthProvider exposes the Arabic user-facing error.
    }
  }

  async function requestRecoveryCode() {
    const normalizedPhone = recoveryPhone.trim();
    setIsRecoveryLoading(true);
    setRecoveryError(null);
    setRecoveryNotice(null);
    setRecoveryDeliveryStatus(null);
    try {
      const nextChallenge = await requestAdminPasswordReset(normalizedPhone);
      setRecoveryPhone(normalizedPhone);
      setRecoveryChallengeToken(nextChallenge.challengeToken);
      setRecoveryCode('');
      setRetryRemaining(nextChallenge.retryAfterSeconds);
      setRecoveryDeliveryStatus(nextChallenge.deliveryStatus);
      setRecoveryNotice(neutralRecoveryNotice(nextChallenge.deliveryStatus));
      setRecoveryStep('code');
    } catch (err) {
      setRecoveryError(
        err instanceof Error ? err.message : 'لم نتمكن من بدء استعادة كلمة المرور.',
      );
    } finally {
      setIsRecoveryLoading(false);
    }
  }

  async function verifyRecoveryCode() {
    setRecoveryError(null);
    if (!recoveryChallengeToken) {
      setRecoveryError('انتهى طلب الاستعادة. ابدأ طلبًا جديدًا.');
      return;
    }
    setIsRecoveryLoading(true);
    try {
      await verifyAdminPasswordReset(recoveryChallengeToken, recoveryCode);
      setRecoveryCode('');
      setRetryRemaining(0);
      setRecoveryNotice('تحققنا من الرمز. اختر كلمة المرور الجديدة.');
      setRecoveryStep('password');
    } catch (err) {
      setRecoveryError(
        err instanceof Error ? err.message : 'لم نتمكن من التحقق من الرمز.',
      );
    } finally {
      setIsRecoveryLoading(false);
    }
  }

  async function completeRecovery() {
    setRecoveryError(null);
    const problem = passwordProblem(newPassword);
    if (problem) {
      setRecoveryError(problem);
      return;
    }
    if (newPassword !== newPasswordConfirmation) {
      setRecoveryError('تأكيد كلمة المرور غير مطابق.');
      return;
    }
    if (!recoveryChallengeToken) {
      setRecoveryError('انتهى طلب الاستعادة. ابدأ طلبًا جديدًا.');
      return;
    }

    setIsRecoveryLoading(true);
    try {
      await confirmAdminPasswordReset(recoveryChallengeToken, newPassword);
      const restoredPhone = recoveryPhone;
      clearRecoveryState();
      setPhone(restoredPhone);
      setPassword('');
      setLoginNotice(
        'تغيّرت كلمة المرور وأُلغيت الجلسات السابقة. سجّل الدخول بكلمة المرور الجديدة.',
      );
    } catch (err) {
      setRecoveryError(
        err instanceof Error ? err.message : 'لم نتمكن من تغيير كلمة المرور.',
      );
    } finally {
      setIsRecoveryLoading(false);
    }
  }

  function startRecovery() {
    cancelMfa();
    setPassword('');
    clearRecoverySecrets();
    setRecoveryPhone(phone.trim());
    setLoginNotice(null);
    setRecoveryStep('phone');
  }

  function cancelRecovery() {
    const lastPhone = recoveryPhone.trim();
    clearRecoveryState();
    if (lastPhone) setPhone(lastPhone);
  }

  function clearRecoverySecrets() {
    setRecoveryChallengeToken('');
    setRecoveryCode('');
    setNewPassword('');
    setNewPasswordConfirmation('');
    setRetryRemaining(0);
  }

  function clearRecoveryState() {
    clearRecoverySecrets();
    setRecoveryPhone('');
    setRecoveryError(null);
    setRecoveryNotice(null);
    setRecoveryDeliveryStatus(null);
    setRecoveryStep(null);
  }

  const isBusy = isLoading || isRecoveryLoading;
  const heading = challenge
    ? 'التحقق بخطوتين'
    : recoveryStep === 'phone'
      ? 'استعادة كلمة المرور'
      : recoveryStep === 'code'
        ? 'أدخل رمز الاستعادة'
        : recoveryStep === 'password'
          ? 'تعيين كلمة مرور جديدة'
          : 'مرحبًا بك';
  const description = challenge
    ? challenge.deliveryStatus === 'DELIVERED'
      ? 'سُلّم الرمز إلى واتساب المسؤول. أدخله لإكمال الجلسة الآمنة.'
      : 'طُلب إرسال الرمز، لكن لم نتأكد من وصوله بعد. أدخله إذا وصلك.'
    : recoveryStep === 'phone'
      ? 'أدخل رقم هاتف المسؤول. لن نكشف ما إذا كان الرقم مرتبطًا بحساب.'
      : recoveryStep === 'code'
        ? recoveryDeliveryStatus === 'DELIVERED'
          ? 'أدخل الرمز الذي سُلّم إلى واتساب.'
          : 'أدخل الرمز إذا وصلك عبر واتساب.'
        : recoveryStep === 'password'
          ? 'اختر كلمة المرور الجديدة. لديك 15 دقيقة.'
          : 'أدخل كلمة المرور، ثم أكمل رمز التحقق للوصول إلى لوحة الإدارة.';
  const primaryLabel = isBusy
    ? 'جارٍ التحقق…'
    : challenge
      ? 'تحقق وافتح اللوحة'
      : recoveryStep === 'phone'
        ? 'إرسال رمز الاستعادة'
        : recoveryStep === 'code'
          ? 'تحقق من الرمز'
          : recoveryStep === 'password'
            ? 'حفظ كلمة المرور'
            : 'دخول';

  // Sign-in has no design (D56): one desk panel with the desk's wordmark,
  // fields and buttons. The old maroon frame and its slogan panel are gone.
  return (
    <main className="desk-gate">
      <section className="desk-panel desk-gate__card" aria-label="تسجيل دخول إدارة اعّرست">
        <div className="desk-gate__brand">
          <span className="desk-wordmark">
            اعّرست
            <span className="desk-wordmark__dot" />
          </span>
          <span>لوحة الإدارة</span>
        </div>
        <form className="desk-form" onSubmit={handleSubmit}>
          <h1 className="desk-gate__title">{heading}</h1>
          <p className="desk-note">{description}</p>
          {challenge ? (
            <>
              <Field
                label="رمز التحقق"
                value={code}
                onChange={(event) =>
                  setCode(latinDigits(event.target.value).replace(/\D/g, '').slice(0, 6))
                }
                autoComplete="one-time-code"
                inputMode="numeric"
                pattern="[0-9]{6}"
                minLength={6}
                maxLength={6}
                required
                autoFocus
              />
              {challenge.delivery === 'LOCAL_DEV' && challenge.code ? (
                <DeskNote>رمز التطوير المحلي: {challenge.code}</DeskNote>
              ) : null}
              {/* RA-AD-11 (D97): off unless the admin asks; on a shared
                  computer the WhatsApp code is the second key. */}
              <label className="desk-check">
                <input
                  type="checkbox"
                  checked={rememberDevice}
                  onChange={(event) => setRememberDevice(event.target.checked)}
                />
                تذكّر هذا الجهاز 30 يومًا: تدخل فيه بكلمة السر بلا رمز. على جهازك وحدك، لا على جهاز مشترك.
              </label>
            </>
          ) : recoveryStep === 'phone' ? (
            <Field
              label="رقم هاتف المسؤول"
              value={recoveryPhone}
              onChange={(event) => setRecoveryPhone(event.target.value)}
              placeholder="7XXXXXXXX"
              autoComplete="username"
              inputMode="tel"
              maxLength={40} // AdminPasswordResetRequestDto.phone
              required
              autoFocus
            />
          ) : recoveryStep === 'code' ? (
            <Field
              label="رمز الاستعادة"
              value={recoveryCode}
              onChange={(event) =>
                setRecoveryCode(latinDigits(event.target.value).replace(/\D/g, '').slice(0, 6))
              }
              autoComplete="one-time-code"
              inputMode="numeric"
              pattern="[0-9]{6}"
              minLength={6}
              maxLength={6}
              required
              autoFocus
            />
          ) : recoveryStep === 'password' ? (
            <>
              <Field
                label="كلمة المرور الجديدة"
                type="password"
                value={newPassword}
                onChange={(event) => setNewPassword(event.target.value)}
                autoComplete="new-password"
                minLength={8}
                maxLength={72}
                required
                autoFocus
              />
              <Field
                label="تأكيد كلمة المرور الجديدة"
                type="password"
                value={newPasswordConfirmation}
                onChange={(event) =>
                  setNewPasswordConfirmation(event.target.value)
                }
                autoComplete="new-password"
                minLength={8}
                maxLength={72}
                required
              />
              <DeskNote>8 خانات على الأقل: أرقام أو حروف أو الاثنان معًا.</DeskNote>
            </>
          ) : (
            <>
              <Field
                label="رقم الهاتف"
                value={phone}
                onChange={(event) => setPhone(event.target.value)}
                placeholder="7XXXXXXXX"
                autoComplete="username"
                inputMode="tel"
                maxLength={40} // LoginDto.phone
                required
              />
              <Field
                label="كلمة المرور"
                type="password"
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                autoComplete="current-password"
                required
              />
            </>
          )}
          {loginNotice && !recoveryStep && !challenge ? (
            <p className="desk-note" role="status">
              {loginNotice}
            </p>
          ) : null}
          {recoveryNotice ? (
            <p className="desk-note" role="status">
              {recoveryNotice}
            </p>
          ) : null}
          {recoveryStep && recoveryError ? (
            <DeskNote tone="coral">{recoveryError}</DeskNote>
          ) : !recoveryStep && error ? (
            <DeskNote tone="coral">{error}</DeskNote>
          ) : null}
          <DeskButton className="desk-btn--full" disabled={isBusy} type="submit">
            {primaryLabel}
          </DeskButton>
          {challenge ? (
            <DeskButton
              tone="soft"
              className="desk-btn--full"
              disabled={isBusy}
              onClick={() => {
                setCode('');
                cancelMfa();
              }}
            >
              العودة وتسجيل الدخول من جديد
            </DeskButton>
          ) : recoveryStep ? (
            <>
              {recoveryStep === 'code' ? (
                <DeskButton
                  tone="soft"
                  className="desk-btn--full"
                  disabled={isBusy || retryRemaining > 0}
                  onClick={() => void requestRecoveryCode()}
                >
                  {retryRemaining > 0
                    ? `إعادة الإرسال خلال ${retryRemaining} ث`
                    : 'إعادة إرسال الرمز'}
                </DeskButton>
              ) : null}
              <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy} onClick={cancelRecovery}>
                العودة إلى تسجيل الدخول
              </DeskButton>
            </>
          ) : (
            <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy} onClick={startRecovery}>
              نسيت كلمة المرور؟
            </DeskButton>
          )}
        </form>
      </section>
    </main>
  );
}
