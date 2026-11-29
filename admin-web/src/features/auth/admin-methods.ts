import { apiRequest } from '../../platform/api/client';
import type { AdminLoginChallenge } from './transport';

export type SocialProvider = 'google' | 'apple';
export type AdminMethod = SocialProvider | 'email';
export type FirebaseWebOptions = {
  projectId: string;
  appId: string;
  apiKey: string;
  authDomain: string;
  google: boolean;
  apple: boolean;
};
export type AdminMethods = { email: boolean; firebase: FirebaseWebOptions | null };
export type LinkedAdminMethods = { google: boolean; apple: boolean; email: string | null };

export function getAdminMethods() {
  return apiRequest<AdminMethods>('/api/v1/auth/admin/methods', { auth: false });
}

export function getLinkedAdminMethods() {
  return apiRequest<LinkedAdminMethods>('/api/v1/auth/admin/methods/linked');
}

export function requestAdminEmailLoginCode(email: string) {
  return post('/login/email/code', { email }, false);
}

export function startAdminEmailLogin(email: string, code: string) {
  return post<AdminLoginChallenge>('/login/email', { email, code }, false);
}

export function startAdminSocialLogin(provider: SocialProvider, credential: string) {
  return post<AdminLoginChallenge>('/login/provider', { provider, credential }, false);
}

export function requestAdminLinkPhoneCode() {
  return post('/methods/phone/code', {});
}

export function requestAdminLinkEmailCode(email: string) {
  return post('/methods/email/code', { email });
}

export function linkAdminEmail(email: string, code: string, phoneCode: string) {
  return post('/methods/email', { email, code, phoneCode });
}

export function linkAdminSocial(provider: SocialProvider, credential: string, phoneCode: string) {
  return post('/methods/provider', { provider, credential, phoneCode });
}

export function removeAdminMethod(provider: AdminMethod, phoneCode: string) {
  return post('/methods/remove', { provider, phoneCode });
}

function post<TResult = unknown>(path: string, body: object, auth = true) {
  return apiRequest<TResult>(`/api/v1/auth/admin${path}`, { method: 'POST', body, auth });
}
