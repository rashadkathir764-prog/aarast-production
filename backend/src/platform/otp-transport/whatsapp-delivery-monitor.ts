import { Logger } from '@nestjs/common';
import * as Sentry from '@sentry/node';
import {
  whatsappChannelState,
  whatsappSendsTotal,
} from '../observability/metrics';
import type { BreakerState } from './channel-circuit-breaker';

/**
 * D160 step 1 (openwa.md 4.9): what went through the WhatsApp channel in the
 * last hour, by kind and outcome, and the channel's state for the operator
 * (/ready with the operator token) and for the alerts. It records closed
 * enums only: no number, code, text or message id ever enters it.
 */
export type WhatsAppMessageKind = 'AUTH_CODE' | 'INVITE_LINK' | 'SECURITY_NOTICE';

/** REFUSED: the breaker was open and nothing was tried or spent. */
export type WhatsAppSendOutcome =
  | 'DELIVERED'
  | 'UNCERTAIN'
  | 'REJECTED'
  | 'NOT_ATTEMPTED'
  | 'REFUSED';

export type WhatsAppChannelState = 'up' | 'degraded' | 'failing';

const KINDS: readonly WhatsAppMessageKind[] = ['AUTH_CODE', 'INVITE_LINK', 'SECURITY_NOTICE'];
const OUTCOMES: readonly WhatsAppSendOutcome[] = [
  'DELIVERED',
  'UNCERTAIN',
  'REJECTED',
  'NOT_ATTEMPTED',
  'REFUSED',
];

export type WhatsAppSendCounts = Record<
  WhatsAppMessageKind,
  Record<WhatsAppSendOutcome, number>
>;

export interface WhatsAppDeliverySnapshot {
  /**
   * The announced state: it changes at most once in ten minutes, so the
   * alarm that reads it sends one mail when trouble starts and one when it
   * ends (openwa.md 4.9), however the channel flaps meanwhile.
   */
  status: WhatsAppChannelState;
  /** What the counts and the breaker say right now, before the debounce. */
  observed: WhatsAppChannelState;
  breaker: BreakerState;
  lastHour: WhatsAppSendCounts;
  /**
   * The five whole minutes before this reading. The uptime probe reads
   * /ready every five minutes and keeps this in its own log (uptime.yaml),
   * so consecutive readings add up without counting a minute twice (a
   * reading late or early by a few seconds can shift one minute between
   * two readings, and a missed reading loses its five minutes).
   */
  previousFiveMinutes: WhatsAppSendCounts;
  /** Attempts (everything but REFUSED) and failures (REJECTED, NOT_ATTEMPTED). */
  last30Minutes: { attempts: number; failures: number; delivered: number };
  /** Whole minutes since the last DELIVERED in this process; null if none. */
  minutesSinceLastDelivered: number | null;
}

const MINUTE_MS = 60_000;
const HOUR_MINUTES = 60;
const PROBE_READING_MINUTES = 5;

/**
 * The span the counts are judged over, and the alerting thresholds, are the
 * study's (openwa.md 4.9). Thirty minutes is six readings of the five-minute
 * uptime probe (uptime.yaml), long enough that a quiet night's few requests
 * are not judged one by one.
 */
const JUDGED_MINUTES = 30;
/**
 * Below ten attempts one failure is already 10% or more, so the share says
 * nothing; the quiet-channel rule below and the breaker cover a quiet hour.
 */
const MINIMUM_ATTEMPTS = 10;
/**
 * More than one in twenty failing. The weekly stop rule of the rollout is 2%
 * (OPENWA_OTP_MVP.md); half an hour is noisier than a week, so its bar is
 * looser, and one bad recipient among ten attempts does not trip it.
 */
const FAILURE_SHARE = 0.05;
/**
 * The study's second rule (openwa.md 4.9): requests in the judged span and
 * nothing delivered for thirty minutes, however few the requests. A hung
 * channel answers every send with a timeout (UNCERTAIN), which neither
 * opens the breaker nor reaches ten attempts on a quiet night.
 */
const NOTHING_DELIVERED_MINUTES = 30;
/**
 * The announced state changes at most once in ten minutes: two readings of
 * the five-minute probe, the span the WhatsAppDown alarm waits too. A state
 * that flaps inside it is told once, by its state when the span ends.
 */
const ALERT_MIN_INTERVAL_MS = 10 * MINUTE_MS;

const STATE_GAUGE: Readonly<Record<WhatsAppChannelState, number>> = {
  up: 0,
  degraded: 1,
  failing: 2,
};

export type WhatsAppStateAlert = (
  from: WhatsAppChannelState,
  to: WhatsAppChannelState,
  snapshot: WhatsAppDeliverySnapshot,
) => void;

function emptyCounts(): WhatsAppSendCounts {
  return Object.fromEntries(
    KINDS.map((kind) => [kind, Object.fromEntries(OUTCOMES.map((o) => [o, 0]))]),
  ) as WhatsAppSendCounts;
}

export class WhatsAppDeliveryMonitor {
  private readonly minutes = new Map<number, WhatsAppSendCounts>();
  private readonly startedAt: number;
  private lastDeliveredAt: number | null = null;
  private announced: WhatsAppChannelState = 'up';
  private announcedAt: number | null = null;

  constructor(
    private readonly breakerState: () => BreakerState,
    private readonly now: () => number = Date.now,
    private readonly alert: WhatsAppStateAlert = logWhatsAppStateAlert,
    private readonly channel = 'openwa',
  ) {
    this.startedAt = this.now();
  }

  record(kind: WhatsAppMessageKind, outcome: WhatsAppSendOutcome): void {
    const now = this.now();
    const minute = Math.floor(now / MINUTE_MS);
    let counts = this.minutes.get(minute);
    if (!counts) {
      counts = emptyCounts();
      this.minutes.set(minute, counts);
    }
    counts[kind][outcome] += 1;
    if (outcome === 'DELIVERED') this.lastDeliveredAt = now;
    whatsappSendsTotal.inc({ channel: this.channel, kind, outcome });
    this.snapshot();
  }

  /** The current numbers; also where a pending state change is announced. */
  snapshot(): WhatsAppDeliverySnapshot {
    const now = this.now();
    const current = Math.floor(now / MINUTE_MS);
    const lastHour = emptyCounts();
    const previousFiveMinutes = emptyCounts();
    const judged = { attempts: 0, failures: 0, delivered: 0 };
    for (const [minute, counts] of this.minutes) {
      if (minute <= current - HOUR_MINUTES) {
        this.minutes.delete(minute);
        continue;
      }
      const inJudgedSpan = minute > current - JUDGED_MINUTES;
      const inLastReading =
        minute < current && minute >= current - PROBE_READING_MINUTES;
      for (const kind of KINDS) {
        for (const outcome of OUTCOMES) {
          const count = counts[kind][outcome];
          lastHour[kind][outcome] += count;
          if (inLastReading) previousFiveMinutes[kind][outcome] += count;
          if (!inJudgedSpan || outcome === 'REFUSED') continue;
          judged.attempts += count;
          if (outcome === 'REJECTED' || outcome === 'NOT_ATTEMPTED') judged.failures += count;
          if (outcome === 'DELIVERED') judged.delivered += count;
        }
      }
    }
    const breaker = this.breakerState();
    const quietSince = this.lastDeliveredAt ?? this.startedAt;
    const nothingDelivered =
      judged.attempts > 0 &&
      judged.delivered === 0 &&
      now - quietSince >= NOTHING_DELIVERED_MINUTES * MINUTE_MS;
    const poorShare =
      judged.attempts >= MINIMUM_ATTEMPTS &&
      (judged.delivered === 0 || judged.failures / judged.attempts > FAILURE_SHARE);
    const observed: WhatsAppChannelState =
      breaker !== 'closed'
        ? 'failing'
        : nothingDelivered || poorShare
          ? 'degraded'
          : 'up';
    const snapshot: WhatsAppDeliverySnapshot = {
      status: this.announced,
      observed,
      breaker,
      lastHour,
      previousFiveMinutes,
      last30Minutes: judged,
      minutesSinceLastDelivered:
        this.lastDeliveredAt === null
          ? null
          : Math.floor((now - this.lastDeliveredAt) / MINUTE_MS),
    };
    this.announce(observed, snapshot, now);
    snapshot.status = this.announced;
    whatsappChannelState.set({ channel: this.channel }, STATE_GAUGE[this.announced]);
    return snapshot;
  }

  private announce(
    observed: WhatsAppChannelState,
    snapshot: WhatsAppDeliverySnapshot,
    now: number,
  ): void {
    if (observed === this.announced) return;
    if (this.announcedAt !== null && now - this.announcedAt < ALERT_MIN_INTERVAL_MS) return;
    const from = this.announced;
    this.announced = observed;
    this.announcedAt = now;
    try {
      this.alert(from, observed, { ...snapshot, status: observed });
    } catch {
      // An alert that cannot be sent never fails a message.
    }
  }
}

const logger = new Logger('WhatsAppChannel');

/**
 * The default alert: one log line and one Sentry message per announced
 * change (Sentry is a no-op unless SENTRY_DSN is set). Counts only.
 */
export function logWhatsAppStateAlert(
  from: WhatsAppChannelState,
  to: WhatsAppChannelState,
  snapshot: WhatsAppDeliverySnapshot,
): void {
  const text =
    `WhatsApp channel ${from} -> ${to} (breaker ${snapshot.breaker}; ` +
    `30 min: ${snapshot.last30Minutes.attempts} attempts, ` +
    `${snapshot.last30Minutes.failures} failed, ` +
    `${snapshot.last30Minutes.delivered} delivered; ` +
    `minutes since a delivery: ${snapshot.minutesSinceLastDelivered ?? 'none since start'})`;
  if (to === 'up') logger.log(text);
  else logger.error(text);
  Sentry.captureMessage(text, to === 'up' ? 'info' : to === 'degraded' ? 'warning' : 'error');
}
