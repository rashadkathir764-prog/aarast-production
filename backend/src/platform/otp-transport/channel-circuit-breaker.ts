/**
 * D160, openwa.md 4.5: a circuit breaker for one WhatsApp channel. When the
 * channel itself is down (OpenWA stopped, its host locked after a restart,
 * the tunnel to it broken), every request used to spend the day's quota and
 * replace the person's live code for a message that never left. The breaker
 * is asked BEFORE any quota or code is touched: open, it refuses at once.
 *
 * It counts channel failures only (a connection that never opened, OpenWA's
 * own NOT_ATTEMPTED, a connection dropped with no answer), and it is also
 * fed OpenWA's readiness every 30 s (`recordReadiness`). A recipient's
 * failure (a number without WhatsApp, a phone that is off) is an answer from
 * a working channel and counts as success, so nobody can open the breaker
 * for everyone by asking codes for bad numbers.
 *
 * State lives in this process: the backend runs one instance (compose.yml),
 * and a second instance would only learn the outage from its own failures.
 */

export type BreakerState = 'closed' | 'open' | 'half_open';

export interface ChannelBreakerConfig {
  failuresToOpen: number;
  coolDownMs: number;
}

/**
 * Three in a row (the study's figure, openwa.md 4.5): one refused connection
 * is a blip (the tunnel container restarting takes seconds), two can be one
 * blip seen by two requests at once; three separate requests failing with no
 * success between them is an outage. Opening wrongly costs at most one
 * cool-down of «temporarily unavailable», and nothing is spent meanwhile.
 */
export const DEFAULT_BREAKER_FAILURES_TO_OPEN = 3;

/**
 * Thirty seconds: half the per-number wait between two codes
 * (`OtpDispatchQuotaService.phoneCooldownMs`, 60 s), so a person refused while
 * it is open finds the channel retried before their own next code is due.
 * It also matches the readiness poll (every 30 s), so the first reading
 * after an opening can already close it. A retry is a readiness request
 * that sends nothing, so a channel that stays down costs two a minute.
 */
export const DEFAULT_BREAKER_COOL_DOWN_MS = 30_000;

/**
 * A trial still unanswered this long is taken as lost (its request died
 * without releasing it) so the breaker cannot stay half-open for ever. It is
 * twice the longest send (`OPENWA_OTP_TIMEOUT_MS` is at most 30 s), so a trial
 * that is still running is never mistaken for a lost one.
 */
const TRIAL_LOST_AFTER_MS = 60_000;

export function loadChannelBreakerConfig(
  environment: NodeJS.ProcessEnv = process.env,
): ChannelBreakerConfig {
  return {
    failuresToOpen: boundedInteger(
      environment.OPENWA_BREAKER_FAILURES_TO_OPEN,
      'OPENWA_BREAKER_FAILURES_TO_OPEN',
      DEFAULT_BREAKER_FAILURES_TO_OPEN,
      1,
      20,
    ),
    coolDownMs: boundedInteger(
      environment.OPENWA_BREAKER_COOL_DOWN_MS,
      'OPENWA_BREAKER_COOL_DOWN_MS',
      DEFAULT_BREAKER_COOL_DOWN_MS,
      5_000,
      600_000,
    ),
  };
}

function boundedInteger(
  raw: string | undefined,
  name: string,
  fallback: number,
  min: number,
  max: number,
): number {
  if (raw === undefined || raw.trim() === '') return fallback;
  const value = Number(raw);
  if (!Number.isInteger(value) || value < min || value > max) {
    throw new Error(`${name} must be an integer from ${min} to ${max}`);
  }
  return value;
}

export type BreakerAdmission =
  | {
      admitted: true;
      /**
       * Ends this admission when no message was tried after all (a quota
       * refusal, a lost invite). Only a half-open trial holds anything; once
       * the channel's outcome was recorded it does nothing.
       */
      release(): void;
    }
  | { admitted: false; retryAfterMs: number };

export class ChannelCircuitBreaker {
  private current: BreakerState = 'closed';
  private consecutiveFailures = 0;
  private openedAt = 0;
  private trial: { token: symbol; startedAt: number } | null = null;

  constructor(
    readonly channel: string,
    private readonly config: ChannelBreakerConfig,
    private readonly now: () => number = Date.now,
    /**
     * Asked once when the cool-down ends, before a real message is risked:
     * a readiness request that sends nothing. Without it the first message
     * after the cool-down is the probe.
     */
    private readonly readinessProbe?: () => Promise<boolean>,
    private readonly onChange?: (from: BreakerState, to: BreakerState) => void,
  ) {}

  state(): BreakerState {
    return this.current;
  }

  async admit(): Promise<BreakerAdmission> {
    const now = this.now();
    if (this.current === 'open') {
      const left = this.openedAt + this.config.coolDownMs - now;
      if (left > 0) return { admitted: false, retryAfterMs: left };
      this.move('half_open');
    }
    if (this.current === 'closed') {
      return { admitted: true, release: () => undefined };
    }

    // Half-open: one trial at a time; the slot is taken before any await.
    if (this.trial && now - this.trial.startedAt < TRIAL_LOST_AFTER_MS) {
      return { admitted: false, retryAfterMs: this.config.coolDownMs };
    }
    const token = Symbol('trial');
    this.trial = { token, startedAt: now };
    if (this.readinessProbe) {
      let ready = false;
      try {
        ready = await this.readinessProbe();
      } catch {
        ready = false;
      }
      if (this.trial?.token !== token) {
        // An outcome recorded meanwhile already decided the state.
        return this.current === 'open'
          ? { admitted: false, retryAfterMs: this.config.coolDownMs }
          : { admitted: true, release: () => undefined };
      }
      if (!ready) {
        this.trial = null;
        this.open();
        return { admitted: false, retryAfterMs: this.config.coolDownMs };
      }
    }
    return {
      admitted: true,
      release: () => {
        if (this.trial?.token === token) this.trial = null;
      },
    };
  }

  /** The channel answered (delivered, or refused one recipient). */
  recordSuccess(): void {
    this.consecutiveFailures = 0;
    this.trial = null;
    if (this.current !== 'closed') this.move('closed');
  }

  /** The channel itself failed: nothing reached it, or it dropped us. */
  recordFailure(): void {
    this.consecutiveFailures += 1;
    if (this.current === 'half_open') {
      this.trial = null;
      this.open();
      return;
    }
    if (
      this.current === 'closed' &&
      this.consecutiveFailures >= this.config.failuresToOpen
    ) {
      this.open();
    }
  }

  /**
   * The request went in and no answer came in time (our own timeout): the
   * channel took it, so a half-open trial counts it as through; closed, it
   * neither resets nor adds to the run of failures.
   */
  recordNeutral(): void {
    if (this.current === 'half_open') this.recordSuccess();
  }

  /**
   * D160 (openwa.md 4.5): OpenWA's own readiness, read every 30 s by the
   * server with no request waiting on it. Not ready opens the breaker (or
   * starts its cool-down again). Ready closes it once the cool-down has
   * passed: that reading is the half-open probe, so the channel recovers
   * with no traffic. While closed, a ready reading changes nothing: the
   * failures counted from real sends stand.
   */
  recordReadiness(ready: boolean): void {
    if (!ready) {
      this.trial = null;
      this.open();
      return;
    }
    if (this.current === 'closed') return;
    if (
      this.current === 'open' &&
      this.now() - this.openedAt < this.config.coolDownMs
    ) {
      return;
    }
    this.recordSuccess();
  }

  /** Opens, or keeps open with a fresh cool-down. */
  private open(): void {
    this.openedAt = this.now();
    if (this.current !== 'open') this.move('open');
  }

  private move(to: BreakerState): void {
    const from = this.current;
    this.current = to;
    this.onChange?.(from, to);
  }
}
