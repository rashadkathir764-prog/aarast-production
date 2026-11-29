import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth, type DecodedIdToken } from 'firebase-admin/auth';

/**
 * D139 (7, 8): Firebase Authentication serves the administration panel only
 * (its browser sign-in with Google or Apple). The application's Google
 * sign-in is verified directly (`account-provider.ts`) and never creates a
 * Firebase user. The panel's whole Firebase setting has one source,
 * `AUTH_ADMIN_FIREBASE_*`; the panel container's `ADMIN_FIREBASE_PROJECT_ID`
 * is fed from the same host value (deploy/aws/compose.yml).
 */
export function adminFirebaseProjectId(environment: NodeJS.ProcessEnv = process.env): string | undefined {
  return environment.AUTH_ADMIN_FIREBASE_PROJECT_ID?.trim() || undefined;
}

/**
 * The claims of a Firebase ID token of [projectId], its signature, issuer,
 * audience and expiry checked by Firebase's public keys (no service account
 * is needed to verify).
 */
export function verifyFirebaseIdToken(projectId: string, idToken: string): Promise<DecodedIdToken> {
  const name = `aarast-admin-auth-${projectId}`;
  const app = getApps().find((candidate) => candidate.name === name) ?? initializeApp({ projectId }, name);
  return getAuth(app).verifyIdToken(idToken);
}
