import {
  createContext,
  ReactNode,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
} from 'react';
import {
  AdminLoginChallenge,
  AdminUser,
  completeAdminLogin,
  logoutAdmin,
  restoreAdminSession,
  startAdminLogin,
} from './transport';
import { ApiError, setAdminSessionExpiredHandler } from '../../platform/api/client';

type AuthContextValue = {
  user: AdminUser | null;
  isLoading: boolean;
  error: string | null;
  challenge: AdminLoginChallenge | null;
  login: (phone: string, password: string) => Promise<void>;
  beginMethodLogin: (start: () => Promise<AdminLoginChallenge | null>) => Promise<void>;
  verifyMfa: (code: string, rememberDevice?: boolean) => Promise<void>;
  cancelMfa: () => void;
  logout: () => Promise<void>;
};

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<AdminUser | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [challenge, setChallenge] = useState<AdminLoginChallenge | null>(null);

  useEffect(() => {
    setAdminSessionExpiredHandler(() => {
      setUser(null);
      setChallenge(null);
      setError('انتهت جلسة الإدارة. سجّل الدخول مرة أخرى.');
      setIsLoading(false);
    });

    return () => {
      setAdminSessionExpiredHandler(null);
    };
  }, []);

  useEffect(() => {
    let isMounted = true;
    async function loadCurrentUser() {
      try {
        const currentUser = await restoreAdminSession();
        if (isMounted) setUser(currentUser);
      } catch (err) {
        if (!isMounted) return;
        setUser(null);
        // RA-AD-05: no session is the normal way in, said with nothing; a
        // server that could not be reached is said as such.
        const refused = err instanceof ApiError && (err.status === 401 || err.status === 403);
        if (!refused && err instanceof Error) setError(err.message);
      } finally {
        if (isMounted) setIsLoading(false);
      }
    }

    loadCurrentUser();
    return () => {
      isMounted = false;
    };
  }, []);

  const login = useCallback(async (phone: string, password: string) => {
    setIsLoading(true);
    setError(null);
    try {
      const next = await startAdminLogin(phone, password);
      if ('user' in next) {
        // A remembered device: signed in without a code.
        setChallenge(null);
        setUser(next.user);
      } else {
        setChallenge(next);
      }
    } catch (err) {
      setError(err instanceof Error ? err.message : 'لم نتمكن من تسجيل الدخول.');
      throw err;
    } finally {
      setIsLoading(false);
    }
  }, []);

  const verifyMfa = useCallback(async (code: string, rememberDevice = false) => {
    if (!challenge) throw new Error('ابدأ تسجيل الدخول أولًا.');
    setIsLoading(true);
    setError(null);
    try {
      const loggedInUser = await completeAdminLogin(
        challenge.challengeToken,
        code,
        rememberDevice,
      );
      setUser(loggedInUser);
      setChallenge(null);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'لم نتمكن من التحقق بخطوتين.');
      throw err;
    } finally {
      setIsLoading(false);
    }
  }, [challenge]);

  const beginMethodLogin = useCallback(async (start: () => Promise<AdminLoginChallenge | null>) => {
    setIsLoading(true);
    setError(null);
    try {
      const next = await start();
      if (next) setChallenge(next);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'لم نتمكن من بدء الدخول إلى الإدارة.');
      throw err;
    } finally {
      setIsLoading(false);
    }
  }, []);

  const cancelMfa = useCallback(() => {
    setChallenge(null);
    setError(null);
  }, []);

  const logout = useCallback(async () => {
    // RA-AD-06: signed out on screen only once the server signed it out; a
    // failure throws and the panel stays, with its session, to say why.
    await logoutAdmin();
    setUser(null);
    setChallenge(null);
    setError(null);
  }, []);

  const value = useMemo(
    () => ({
      user,
      isLoading,
      error,
      challenge,
      login,
      beginMethodLogin,
      verifyMfa,
      cancelMfa,
      logout,
    }),
    [
      user,
      isLoading,
      error,
      challenge,
      login,
      beginMethodLogin,
      verifyMfa,
      cancelMfa,
      logout,
    ],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const value = useContext(AuthContext);
  if (!value) throw new Error('useAuth must be used inside AuthProvider');
  return value;
}
