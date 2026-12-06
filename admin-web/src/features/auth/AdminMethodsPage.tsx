import { type FormEvent, useEffect, useState } from 'react';
import { DeskButton, DeskHeader, DeskNote, Panel } from '../../design_system/Desk';
import { latinDigits } from '../../platform/i18n/numbers';
import { chooseAdminIdentity } from './admin-federated-login';
import {
  getAdminMethods, getLinkedAdminMethods, linkAdminEmail, linkAdminSocial, removeAdminMethod,
  requestAdminLinkEmailCode, requestAdminLinkPhoneCode,
  type AdminMethod, type AdminMethods, type LinkedAdminMethods,
} from './admin-methods';

const labels: Record<AdminMethod, string> = {
  google: 'Google', apple: 'Apple', email: 'البريد الإلكتروني',
};
const methodList: AdminMethod[] = ['google', 'apple', 'email'];
type Change = { provider: AdminMethod; remove: boolean };

export function AdminMethodsPage() {
  const [available, setAvailable] = useState<AdminMethods | null>(null);
  const [linked, setLinked] = useState<LinkedAdminMethods | null>(null);
  const [change, setChange] = useState<Change | null>(null);
  const [email, setEmail] = useState('');
  const [emailCode, setEmailCode] = useState('');
  const [phoneCode, setPhoneCode] = useState('');
  const [sentPhone, setSentPhone] = useState(false);
  const [sentEmail, setSentEmail] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');

  useEffect(() => {
    let active = true;
    Promise.all([getAdminMethods(), getLinkedAdminMethods()]).then(([methods, own]) => {
      if (active) { setAvailable(methods); setLinked(own); }
    }).catch(() => { if (active) setError('لم نتمكن من تحميل طرق الدخول. حدّث الصفحة وأعد المحاولة.'); });
    return () => { active = false; };
  }, []);

  const verifyEmail = change?.provider === 'email' && !change.remove;
  const isConfigured = (provider: AdminMethod) =>
    provider === 'email' ? available?.email : available?.firebase?.[provider];
  // A method is listed when the server offers it or the account still holds it.
  const shown = (provider: AdminMethod) => Boolean(isConfigured(provider) || linked?.[provider]);
  const code = (value: string) => latinDigits(value).replace(/\D/g, '').slice(0, 6);

  function select(next: Change | null) {
    setChange(next);
    setEmail('');
    setEmailCode('');
    setPhoneCode('');
    setSentPhone(false);
    setSentEmail(false);
    setError('');
    setNotice('');
  }

  async function perform(action: () => Promise<void>) {
    setBusy(true);
    setError('');
    try { await action(); }
    catch (err) { setError(err instanceof Error ? err.message : 'لم نتمكن من إكمال العملية.'); }
    finally { setBusy(false); }
  }

  async function confirm(event: FormEvent) {
    event.preventDefault();
    if (!change || !sentPhone || phoneCode.length !== 6 || (verifyEmail && (!sentEmail || emailCode.length !== 6))) return;
    const { provider, remove } = change;
    await perform(async () => {
      if (remove) {
        await removeAdminMethod(provider, phoneCode);
      } else if (provider === 'email') {
        await linkAdminEmail(email, emailCode, phoneCode);
      } else {
        if (!available?.firebase?.[provider]) return;
        const proof = await chooseAdminIdentity(available.firebase, provider);
        if (!proof) return;
        await linkAdminSocial(provider, proof, phoneCode);
      }
      setLinked(previous => previous ? {
        ...previous, [provider]: provider === 'email' ? (remove ? null : email) : !remove,
      } : previous);
      select(null);
      setNotice(remove ? 'أزيلت طريقة الدخول.' : 'رُبطت طريقة الدخول بحساب الإدارة.');
    });
  }

  return (
    <>
      <DeskHeader title="طرق الدخول إلى الإدارة" />
      <Panel>
        {error && <DeskNote tone="coral">{error}</DeskNote>}
        {notice && <p className="desk-note" role="status">{notice}</p>}
        {!linked && !error && <p className="desk-note" role="status">لحظة، نحمّل طرق الدخول…</p>}
        {linked && !change && (
          <div className="desk-form">
            <p className="desk-note">الدخول برقم الجوال وكلمة المرور يبقى متاحًا لحسابك.</p>
            {!methodList.some(provider => shown(provider)) && (
              <p className="desk-note">لا طريقة دخول أخرى مفعّلة للإدارة الآن. يفعّلها الفريق من إعدادات الخادم.</p>
            )}
            {methodList.map(provider => {
              const configured = isConfigured(provider);
              if (!shown(provider)) return null;
              return (
                <div key={provider} className="desk-form">
                  <strong>{labels[provider]}</strong>
                  {linked[provider] && <p className="desk-note">{provider === 'email' ? linked.email : 'مرتبط'}</p>}
                  {configured && <DeskButton tone="soft" onClick={() => select({ provider, remove: false })}>
                    {linked[provider] ? 'تغيير الربط' : 'ربط طريقة الدخول'}
                  </DeskButton>}
                  {linked[provider] && <DeskButton tone="soft" onClick={() => select({ provider, remove: true })}>
                    إزالة الربط
                  </DeskButton>}
                </div>
              );
            })}
          </div>
        )}
        {change && (
          <form className="desk-form" onSubmit={confirm}>
            <h2>{change.remove ? 'إزالة' : 'ربط'} {labels[change.provider]}</h2>
            {verifyEmail && (
              <>
                <label className="desk-field">
                  البريد الإلكتروني
                  <input type="email" autoComplete="email" required dir="ltr" readOnly={sentEmail}
                    value={email} onChange={event => setEmail(event.target.value)} />
                </label>
                <DeskButton tone="soft" disabled={busy || !email.includes('@')} onClick={() => void perform(async () => {
                  await requestAdminLinkEmailCode(email.trim());
                  setEmail(email.trim());
                  setSentEmail(true);
                  setEmailCode('');
                })}>{sentEmail ? 'إعادة إرسال رمز البريد' : 'إرسال رمز البريد'}</DeskButton>
                {sentEmail && <label className="desk-field">
                  رمز البريد
                  <input autoComplete="one-time-code" inputMode="numeric" dir="ltr" required
                    value={emailCode} onChange={event => setEmailCode(code(event.target.value))} />
                </label>}
              </>
            )}
            <DeskButton tone="soft" disabled={busy} onClick={() => void perform(async () => {
              await requestAdminLinkPhoneCode();
              setSentPhone(true);
              setPhoneCode('');
            })}>{sentPhone ? 'إعادة إرسال رمز واتساب' : 'إرسال رمز واتساب إلى رقم الإدارة'}</DeskButton>
            {sentPhone && <label className="desk-field">
              رمز واتساب
              <input autoComplete="one-time-code" inputMode="numeric" dir="ltr" required
                value={phoneCode} onChange={event => setPhoneCode(code(event.target.value))} />
            </label>}
            <DeskButton type="submit" disabled={busy || phoneCode.length !== 6 || (verifyEmail && emailCode.length !== 6)}>
              {change.remove ? 'تأكيد إزالة الربط' : 'تأكيد الربط'}
            </DeskButton>
            <DeskButton tone="soft" disabled={busy} onClick={() => select(null)}>رجوع</DeskButton>
          </form>
        )}
      </Panel>
    </>
  );
}
