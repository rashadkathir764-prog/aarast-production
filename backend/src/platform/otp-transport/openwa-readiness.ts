import { readBoundedJson } from '../http/bounded-json-response';
import type { OpenWaOtpConfig } from './openwa-otp-config';

/**
 * Asks OpenWA whether its session can send a transient text now, without
 * sending anything. One implementation for /ready and for the breaker's
 * probe after its cool-down. Throws when it cannot say yes in [timeoutMs].
 */
export async function assertOpenWaOtpReady(
  config: OpenWaOtpConfig,
  fetchImplementation: typeof fetch,
  timeoutMs: number,
): Promise<void> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const response = await fetchImplementation(
      `${config.baseUrl}/api/sessions/${encodeURIComponent(config.sessionId)}/otp-readiness`,
      {
        method: 'GET',
        headers: { 'X-API-Key': config.apiKey },
        redirect: 'error',
        signal: controller.signal,
      },
    );
    if (!response.ok) throw new Error('OpenWA OTP transport is unavailable');
    const payload = await readBoundedJson<{
      ready?: unknown;
      transientText?: unknown;
    }>(response);
    if (payload.ready !== true || payload.transientText !== true) {
      throw new Error('OpenWA OTP transport is not ready');
    }
  } finally {
    clearTimeout(timeout);
  }
}
