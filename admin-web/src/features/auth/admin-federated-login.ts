import { getApps, initializeApp } from '@firebase/app';
import {
  browserPopupRedirectResolver,
  getAuth,
  GoogleAuthProvider,
  inMemoryPersistence,
  initializeAuth,
  OAuthProvider,
  signInWithPopup,
  signOut,
} from '@firebase/auth';
import type { FirebaseWebOptions, SocialProvider } from './admin-methods';

export async function chooseAdminIdentity(options: FirebaseWebOptions, provider: SocialProvider) {
  const name = `aarast-admin-${options.projectId}`;
  const existing = getApps().find(app => app.name === name);
  const auth = existing ? getAuth(existing) : initializeAuth(initializeApp(options, name), {
    persistence: inMemoryPersistence,
    popupRedirectResolver: browserPopupRedirectResolver,
  });
  const identityProvider = provider === 'google' ? new GoogleAuthProvider() : new OAuthProvider('apple.com');
  if (provider === 'google') identityProvider.setCustomParameters({ prompt: 'select_account' });
  try {
    const { user } = await signInWithPopup(auth, identityProvider);
    return await user.getIdToken();
  } catch (error) {
    const code = (error as { code?: string } | null)?.code;
    if (code === 'auth/popup-closed-by-user' || code === 'auth/cancelled-popup-request') return null;
    if (code === 'auth/popup-blocked') throw new Error('اسمح بالنافذة المنبثقة في المتصفح، ثم أعد المحاولة.');
    throw new Error('لم نتمكن من التحقق من الحساب. أعد المحاولة.');
  } finally {
    await signOut(auth).catch(() => undefined);
  }
}
