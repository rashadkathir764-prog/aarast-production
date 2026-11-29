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
import {
  getAdminMethods, requestAdminEmailLoginCode, startAdminEmailLogin, startAdminSocialLogin,
  type AdminMethods, type SocialProvider,
} from './admin-methods';
import { chooseAdminIdentity } from './admin-federated-login';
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
    beginMethodLogin,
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
  const [methods, setMethods] = useState<AdminMethods | null>(null);
  const [entry, setEntry] = useState<'phone' | 'email' | null>(null);
  const [email, setEmail] = useState('');
  const [emailCode, setEmailCode] = useState('');
  const [emailCodeRequested, setEmailCodeRequested] = useState(false);
  const [isSendingEmail, setIsSendingEmail] = useState(false);
  const [emailRetryAt, setEmailRetryAt] = useState(0);
  const [emailRetryRemaining, setEmailRetryRemaining] = useState(0);
  const [emailError, setEmailError] = useState<string | null>(null);
  const [usesAdditionalMethod, setUsesAdditionalMethod] = useState(false);
  const [isRecoveryLoading, setIsRecoveryLoading] = useState(false);
  const [retryRemaining, setRetryRemaining] = useState(0);
  const navigate = useNavigate();
  const location = useLocation();
  const returnPath = safeAdminReturnPath(
    (location.state as { from?: { pathname?: string } } | null)?.from?.pathname,
  );
  const choosingMethod = methods !== null && entry === null && !challenge && !recoveryStep;
  const googleAvailable = methods?.firebase?.google === true;
  const appleAvailable = methods?.firebase?.apple === true;

  useEffect(() => {
    let active = true;
    getAdminMethods().then(value => { if (active) setMethods(value); }).catch(() => undefined);
    return () => { active = false; };
  }, []);

  useEffect(() => {
    if (recoveryStep !== 'code' || retryRemaining <= 0) return undefined;
    const timeout = window.setTimeout(
      () => setRetryRemaining((remaining) => Math.max(0, remaining - 1)),
      1_000,
    );
    return () => window.clearTimeout(timeout);
  }, [recoveryStep, retryRemaining]);

  useEffect(() => {
    if (!emailRetryAt) return;
    const update = () => setEmailRetryRemaining(Math.max(0, Math.ceil((emailRetryAt - Date.now()) / 1000)));
    update();
    const interval = window.setInterval(update, 1_000);
    return () => window.clearInterval(interval);
  }, [emailRetryAt]);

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
        await verifyMfa(code, !usesAdditionalMethod && rememberDevice);
        navigate(returnPath, { replace: true });
      } else if (entry === 'email') {
        if (emailCodeRequested) {
          await beginMethodLogin(() => startAdminEmailLogin(email, emailCode));
          setEmailCode('');
        } else {
          await sendLoginEmailCode();
        }
      } else if (!choosingMethod) {
        await login(phone.trim(), password);
        setPassword('');
      }
    } catch {
      // AuthProvider exposes the Arabic user-facing error.
    }
  }

  async function sendLoginEmailCode() {
    setIsSendingEmail(true);
    setEmailError(null);
    setLoginNotice(null);
    try {
      await requestAdminEmailLoginCode(email.trim());
      setEmail(email.trim());
      setEmailCode('');
      setEmailCodeRequested(true);
      setEmailRetryAt(Date.now() + 60_000);
      setLoginNotice('إذا كان البريد مرتبطًا بحساب إدارة، سيصلك رمز الدخول.');
    } catch (err) {
      setEmailError(err instanceof Error ? err.message : 'لم نتمكن من طلب رمز البريد.');
    } finally {
      setIsSendingEmail(false);
    }
  }

  async function beginSocialLogin(provider: SocialProvider) {
    const firebase = methods?.firebase;
    if (!firebase?.[provider]) return;
    setUsesAdditionalMethod(true);
    try {
      await beginMethodLogin(async () => {
        const proof = await chooseAdminIdentity(firebase, provider);
        return proof ? startAdminSocialLogin(provider, proof) : null;
      });
    } catch {
      // The auth context owns the error rendered in the form.
    }
  }

  function backToMethods() {
    cancelMfa();
    setUsesAdditionalMethod(false);
    setRememberDevice(false);
    setEntry(null);
    setEmail('');
    setEmailCode('');
    setEmailCodeRequested(false);
    setEmailRetryAt(0);
    setEmailRetryRemaining(0);
    setEmailError(null);
    setLoginNotice(null);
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

  const isBusy = isLoading || isRecoveryLoading || isSendingEmail;
  const heading = challenge
    ? 'التحقق بخطوتين'
    : recoveryStep === 'phone'
      ? 'استعادة كلمة المرور'
      : recoveryStep === 'code'
        ? 'أدخل رمز الاستعادة'
        : recoveryStep === 'password'
          ? 'تعيين كلمة مرور جديدة'
          : choosingMethod
            ? 'تسجيل الدخول'
            : entry === 'email'
              ? 'الدخول بالبريد الإلكتروني'
              : 'مرحبًا بك';
  const description = challenge
    ? challenge.deliveryStatus === 'DELIVERED'
      ? 'سُلّم الرمز إلى واتساب المسؤول. أدخله لإكمال الجلسة الآمنة.'
      : 'طُلب إرسال الرمز، لكن لم نتأكد من وصوله بعد. أدخله إذا وصلك.'
    : recoveryStep === 'phone'
      ? 'أدخل رقم جوال المسؤول. لن نكشف ما إذا كان الرقم مرتبطًا بحساب.'
      : recoveryStep === 'code'
        ? recoveryDeliveryStatus === 'DELIVERED'
          ? 'أدخل الرمز الذي سُلّم إلى واتساب.'
          : 'أدخل الرمز إذا وصلك عبر واتساب.'
        : recoveryStep === 'password'
          ? 'اختر كلمة المرور الجديدة. لديك 15 دقيقة.'
          : choosingMethod
            ? 'اختر طريقة الدخول إلى حساب الإدارة، ثم أكمل التحقق برمز واتساب.'
            : entry === 'email'
              ? emailCodeRequested
                ? 'أدخل رمز البريد، ثم أكمل التحقق عبر واتساب.'
                : 'أدخل البريد المرتبط بحساب الإدارة.'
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
            : entry === 'email'
              ? emailCodeRequested ? 'تحقق من رمز البريد' : 'إرسال رمز البريد'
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
              {!usesAdditionalMethod && <label className="desk-check">
                <input
                  type="checkbox"
                  checked={rememberDevice}
                  onChange={(event) => setRememberDevice(event.target.checked)}
                />
                تذكّر هذا الجهاز 30 يومًا: تدخل فيه بكلمة السر بلا رمز. على جهازك وحدك، لا على جهاز مشترك.
              </label>}
            </>
          ) : recoveryStep === 'phone' ? (
            <Field
              label="رقم جوال المسؤول"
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
          ) : choosingMethod ? (
            <>
              {/* D139: a method the server does not offer is not shown at all. */}
              {googleAvailable && (
                <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy}
                  onClick={() => void beginSocialLogin('google')}>
                  المتابعة باستخدام Google
                </DeskButton>
              )}
              {appleAvailable && (
                <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy}
                  onClick={() => void beginSocialLogin('apple')}>
                  المتابعة باستخدام Apple
                </DeskButton>
              )}
              {methods?.email && (
                <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy} onClick={() => {
                  cancelMfa();
                  setUsesAdditionalMethod(true);
                  setEntry('email');
                }}>المتابعة بالبريد الإلكتروني</DeskButton>
              )}
              <DeskButton className="desk-btn--full" disabled={isBusy} onClick={() => {
                cancelMfa();
                setEntry('phone');
              }}>الدخول برقم الجوال</DeskButton>
            </>
          ) : entry === 'email' ? (
            <>
              <Field label="البريد الإلكتروني" type="email" dir="ltr" autoComplete="email"
                value={email} readOnly={emailCodeRequested} onChange={event => setEmail(event.target.value)} required />
              {emailCodeRequested && (
                <Field label="رمز البريد" inputMode="numeric" autoComplete="one-time-code" dir="ltr"
                  maxLength={6} pattern="[0-9]{6}" required value={emailCode}
                  onChange={event => setEmailCode(latinDigits(event.target.value).replace(/\D/g, ''))} />
              )}
            </>
          ) : (
            <>
              <Field
                label="رقم الجوال"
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
          ) : !recoveryStep && (emailError || error) ? (
            <DeskNote tone="coral">{emailError || error}</DeskNote>
          ) : null}
          {!choosingMethod && <DeskButton className="desk-btn--full" disabled={isBusy} type="submit">
            {primaryLabel}
          </DeskButton>}
          {challenge ? (
            <DeskButton
              tone="soft"
              className="desk-btn--full"
              disabled={isBusy}
              onClick={() => {
                setCode('');
                backToMethods();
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
            <>
              {entry === 'email' && emailCodeRequested && (
                <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy || emailRetryRemaining > 0}
                  onClick={() => void sendLoginEmailCode()}>
                  {emailRetryRemaining > 0 ? `إعادة الإرسال خلال ${emailRetryRemaining} ث` : 'إعادة إرسال رمز البريد'}
                </DeskButton>
              )}
              {methods !== null && entry !== null && (
                <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy} onClick={backToMethods}>
                  طرق الدخول الأخرى
                </DeskButton>
              )}
              {entry !== 'email' && (
                <DeskButton tone="soft" className="desk-btn--full" disabled={isBusy} onClick={startRecovery}>
                  نسيت كلمة المرور؟
                </DeskButton>
              )}
            </>
          )}
        </form>
      </section>
    </main>
  );
}
