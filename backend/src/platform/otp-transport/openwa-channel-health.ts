import {
  ChannelCircuitBreaker,
  loadChannelBreakerConfig,
} from './channel-circuit-breaker';
import { loadOpenWaOtpConfig } from './openwa-otp-config';
import { assertOpenWaOtpReady } from './openwa-readiness';
import { WhatsAppDeliveryMonitor } from './whatsapp-delivery-monitor';

/**
 * The OpenWA channel's one breaker and one monitor for this process: every
 * code, invite and notice through OpenWA shares them, as they share the
 * number (openwa.md 4.2). Built on first use from the environment.
 */
let breaker: ChannelCircuitBreaker | null = null;
let monitor: WhatsAppDeliveryMonitor | null = null;

/**
 * A readiness request waits no longer than /ready waits for OpenWA
 * (`dependencyTimeoutMs`, 2.5 s), well inside the 4 s a code request answers
 * within (`OTP_DELIVERY_RESPONSE_BOUND_MS`).
 */
const PROBE_TIMEOUT_MS = 2_500;

/**
 * The study's figure (openwa.md 4.5): OpenWA's readiness asked every 30 s
 * by the server itself. It matches the breaker's default cool-down, so an
 * outage is seen within half a minute with no request at all, and a
 * recovery is seen within one cool-down plus one reading.
 */
export const OPENWA_READINESS_POLL_MS = 30_000;

/** OpenWA's own readiness (`/otp-readiness`): a request that sends nothing. */
async function openWaReady(): Promise<boolean> {
  try {
    // Read through globalThis on each probe, as the sends do.
    await assertOpenWaOtpReady(
      loadOpenWaOtpConfig(),
      (input, init) => globalThis.fetch(input, init),
      PROBE_TIMEOUT_MS,
    );
    return true;
  } catch {
    return false;
  }
}

export function openWaCircuitBreaker(): ChannelCircuitBreaker {
  breaker ??= new ChannelCircuitBreaker(
    'openwa',
    loadChannelBreakerConfig(),
    () => Date.now(),
    openWaReady,
    () => {
      // The monitor announces the change; reading it is enough.
      monitor?.snapshot();
    },
  );
  return breaker;
}

export function openWaDeliveryMonitor(): WhatsAppDeliveryMonitor {
  monitor ??= new WhatsAppDeliveryMonitor(() => breaker?.state() ?? 'closed');
  return monitor;
}

/**
 * One reading: OpenWA's readiness into the breaker, then the monitor read,
 * so a change (and the end of a ten-minute alert span) is announced even
 * when no message is sent.
 */
export async function pollOpenWaReadiness(
  probe: () => Promise<boolean> = openWaReady,
): Promise<void> {
  const channel = openWaCircuitBreaker();
  let ready = false;
  try {
    ready = await probe();
  } catch {
    ready = false;
  }
  channel.recordReadiness(ready);
  openWaDeliveryMonitor().snapshot();
}

/**
 * Only a server that sends through OpenWA polls it, and never under tests
 * (NODE_ENV=test), which drive the breaker themselves.
 */
export function shouldPollOpenWaReadiness(
  environment: NodeJS.ProcessEnv = process.env,
): boolean {
  return (
    environment.AUTH_OTP_MODE?.trim().toLowerCase() === 'openwa' &&
    environment.NODE_ENV !== 'test'
  );
}

/**
 * Starts the poll; returns its stop. The timer is unref'd (it never keeps
 * the process alive) and a reading still running skips the next tick.
 */
export function startOpenWaReadinessPoll(
  intervalMs: number = OPENWA_READINESS_POLL_MS,
  probe: () => Promise<boolean> = openWaReady,
): () => void {
  let running = false;
  const timer = setInterval(() => {
    if (running) return;
    running = true;
    void pollOpenWaReadiness(probe)
      .catch(() => undefined)
      .finally(() => {
        running = false;
      });
  }, intervalMs);
  (timer as { unref?: () => void }).unref?.();
  return () => clearInterval(timer);
}

/**
 * Forgets both, so the next use reads its configuration again. For tests,
 * which change the environment between cases; the server never calls it.
 */
export function resetOpenWaChannelHealth(): void {
  breaker = null;
  monitor = null;
}
