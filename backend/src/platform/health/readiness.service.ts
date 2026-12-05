import { statfs as readStatfs } from 'node:fs/promises';
import { Inject, Injectable, Optional } from '@nestjs/common';
import Redis from 'ioredis';
import { PrismaService } from '../database/prisma.service';
import { loadOpenWaOtpConfig } from '../otp-transport/openwa-otp-config';
import {
  openWaDeliveryMonitor,
  shouldPollOpenWaReadiness,
  startOpenWaReadinessPoll,
} from '../otp-transport/openwa-channel-health';
import { assertOpenWaOtpReady } from '../otp-transport/openwa-readiness';
import type { WhatsAppDeliverySnapshot } from '../otp-transport/whatsapp-delivery-monitor';
import { pushStatus } from '../config/push-status';
import {
  MEDIA_READINESS_PORT,
  MediaReadinessPort,
} from './media-readiness.port';
import {
  OTP_CAPACITY_READINESS_PORT,
  type OtpCapacityReadinessPort,
} from './otp-capacity-readiness.port';

export type DependencyState = 'up' | 'down' | 'disabled';

export interface DependencyReadiness {
  status: DependencyState;
  latencyMs?: number;
}

/**
 * The app-wide daily WhatsApp-code quota (J1-19, RA-BE-02). `near_limit`
 * warns while codes still go out; `down` is the limit reached, when no new
 * account can be made by code. Status only, no sign-up counts, and only to
 * the operator's token (RA-BE-149).
 */
export interface OtpCapacityReadiness {
  status: 'up' | 'near_limit' | 'down' | 'disabled';
}

/**
 * The host's disk (RA-OP-06), read from inside the container, whose root is
 * the host's disk. `low` under 2 GiB or a tenth free: the database stops
 * writing when it fills, and the dumps and release images grow on it. It
 * warns; it never fails /ready. Status only, no sizes, and only to the
 * operator's token (RA-BE-149).
 */
export interface DiskReadiness {
  status: 'up' | 'low' | 'disabled';
}

/**
 * Whether this server sends pushes, and to which Firebase project
 * (`pushStatus`): a server left without its Firebase key records every push
 * as DISABLED, and the operator sees it here. It never fails /ready, and
 * only the operator's token reads it.
 */
export interface PushReadiness {
  status: 'up' | 'disabled';
  enabled: boolean;
  projectId: string | null;
}

/**
 * D160 step 1 (openwa.md 4.9): the WhatsApp channel as it is used, beside
 * `openwa` (can it send now): counts of the last hour by message kind and
 * outcome, the breaker, and minutes since the last delivered message.
 * `degraded` and `failing` warn; like the disk they never fail /ready, since
 * `openwa` already does when OpenWA is down. Operator token only; closed
 * enums and counts, never a number or a code.
 */
export type WhatsAppDeliveryReadiness =
  | { status: 'disabled' }
  | ({ status: WhatsAppDeliverySnapshot['status'] } & Omit<WhatsAppDeliverySnapshot, 'status'>);

/** What `fs.promises.statfs` answers, as far as the disk check reads it. */
export type ReadinessStatfs = (
  path: string,
) => Promise<{ bsize: number; blocks: number; bavail: number }>;

export const READINESS_STATFS = Symbol('READINESS_STATFS');
const lowDiskBytes = 2 * 1024 ** 3;
const lowDiskShare = 0.1;

export interface ReadinessReport {
  status: 'ready' | 'not_ready';
  service: 'aarast-backend';
  checks: {
    database: DependencyReadiness;
    redis: DependencyReadiness;
    media: DependencyReadiness;
    openwa: DependencyReadiness;
    otpCapacity: OtpCapacityReadiness;
    disk: DiskReadiness;
    /** Operator only; absent from a report built before it existed. */
    push?: PushReadiness;
    /** Operator only (D160 step 1); absent from a report built before it existed. */
    whatsappDelivery?: WhatsAppDeliveryReadiness;
  };
}

export interface CoreReadinessReport {
  status: ReadinessReport['status'];
  service: ReadinessReport['service'];
  checks: Omit<
    ReadinessReport['checks'],
    'openwa' | 'otpCapacity' | 'disk' | 'push' | 'whatsappDelivery'
  >;
}

/**
 * What anyone may read of /ready (RA-BE-149): no code quota, no disk, no
 * push setup, no WhatsApp counts.
 */
export interface PublicReadinessReport {
  status: ReadinessReport['status'];
  service: ReadinessReport['service'];
  checks: Omit<ReadinessReport['checks'], 'otpCapacity' | 'disk' | 'push' | 'whatsappDelivery'>;
}

/**
 * RA-BE-149: the public answer, its status read from what it shows, so a
 * spent code quota is not told by a 503 either.
 */
export function publicReadiness(report: ReadinessReport): PublicReadinessReport {
  const {
    otpCapacity: _otpCapacity,
    disk: _disk,
    push: _push,
    whatsappDelivery: _whatsappDelivery,
    ...checks
  } = report.checks;
  return { status: readinessOf(checks), service: report.service, checks };
}

/** The channel's own words; never `down`, so it never fails /ready. */
function checkWhatsAppDelivery(): WhatsAppDeliveryReadiness {
  if (process.env.AUTH_OTP_MODE?.trim().toLowerCase() !== 'openwa') {
    return { status: 'disabled' };
  }
  return openWaDeliveryMonitor().snapshot();
}

function checkPush(): PushReadiness {
  const status = pushStatus();
  return { status: status.enabled ? 'up' : 'disabled', ...status };
}

const dependencyTimeoutMs = 2_500;
export const READINESS_FETCH = Symbol('READINESS_FETCH');

function readinessOf(
  checks: Record<string, { status: string }>,
): ReadinessReport['status'] {
  return Object.values(checks).every((check) => check.status !== 'down')
    ? 'ready'
    : 'not_ready';
}

// Nest calls onApplicationBootstrap and onApplicationShutdown by name; the
// class header stays as the R3 architecture fixtures anchor on it.
@Injectable()
export class ReadinessService {
  private stopOpenWaPoll: (() => void) | null = null;

  constructor(
    private readonly prisma: PrismaService,
    @Inject(MEDIA_READINESS_PORT)
    private readonly mediaStorage: MediaReadinessPort,
    @Optional()
    @Inject(READINESS_FETCH)
    private readonly fetchImplementation: typeof fetch = fetch,
    @Optional()
    @Inject(OTP_CAPACITY_READINESS_PORT)
    private readonly otpCapacity?: OtpCapacityReadinessPort,
    @Optional()
    @Inject(READINESS_STATFS)
    private readonly statfs: ReadinessStatfs = (path) => readStatfs(path),
  ) {}

  /**
   * D160 (openwa.md 4.5): the server asks OpenWA's readiness every 30 s and
   * feeds the breaker, so an outage opens it, and a recovery closes it, with
   * no request waiting. Only with OpenWA, and never under tests.
   */
  onApplicationBootstrap(): void {
    if (shouldPollOpenWaReadiness()) {
      this.stopOpenWaPoll = startOpenWaReadinessPoll();
    }
  }

  onApplicationShutdown(): void {
    this.stopOpenWaPoll?.();
    this.stopOpenWaPoll = null;
  }

  async check(): Promise<ReadinessReport> {
    const [core, openwa, otpCapacity, disk] = await Promise.all([
      this.checkCore(),
      this.checkOpenWa(),
      this.checkOtpCapacity(),
      this.checkDisk(),
    ]);
    const checks = {
      ...core.checks,
      openwa,
      otpCapacity,
      disk,
      push: checkPush(),
      whatsappDelivery: checkWhatsAppDelivery(),
    };
    return {
      status: readinessOf(checks),
      service: 'aarast-backend',
      checks,
    };
  }

  /**
   * What the backend cannot serve anyone without. OpenWA is left out: only
   * WhatsApp codes need it, so its outage must not mark this host unhealthy
   * or fail a release. `/ready` still reports it.
   */
  async checkCore(): Promise<CoreReadinessReport> {
    const [database, redis, media] = await Promise.all([
      this.checkDependency(() => this.prisma.$queryRawUnsafe('SELECT 1')),
      this.checkRedis(),
      this.checkMedia(),
    ]);
    const checks = { database, redis, media };
    return {
      status: readinessOf(checks),
      service: 'aarast-backend',
      checks,
    };
  }

  private async checkRedis(): Promise<DependencyReadiness> {
    const redisUrl = process.env.REDIS_URL?.trim();
    const required = dependencyRequired('READINESS_REQUIRE_REDIS');
    if (!redisUrl) return { status: required ? 'down' : 'disabled' };

    return this.checkDependency(async () => {
      const client = new Redis(redisUrl, {
        lazyConnect: true,
        connectTimeout: dependencyTimeoutMs,
        commandTimeout: dependencyTimeoutMs,
        enableOfflineQueue: false,
        maxRetriesPerRequest: 0,
        retryStrategy: () => null,
      });
      client.on('error', () => undefined);
      try {
        await client.connect();
        await client.ping();
      } finally {
        client.disconnect(false);
      }
    });
  }

  private async checkMedia(): Promise<DependencyReadiness> {
    const endpoint = process.env.AARAST_MEDIA_ENDPOINT?.trim();
    const bucket = process.env.AARAST_MEDIA_BUCKET?.trim();
    const required = dependencyRequired('READINESS_REQUIRE_MEDIA');
    if (!endpoint || !bucket) {
      return { status: required ? 'down' : 'disabled' };
    }
    return this.checkDependency(() => this.mediaStorage.checkReadiness());
  }

  private async checkOtpCapacity(): Promise<OtpCapacityReadiness> {
    const mode = process.env.AUTH_OTP_MODE?.trim().toLowerCase();
    if (!this.otpCapacity || mode === 'disabled' || mode === undefined) {
      return { status: 'disabled' };
    }
    try {
      const capacity = await withTimeout(this.otpCapacity.capacity(), dependencyTimeoutMs);
      return { status: capacity === 'exhausted' ? 'down' : capacity };
    } catch {
      // The quota could not be read; the database check says why.
      return { status: 'down' };
    }
  }

  private async checkDisk(): Promise<DiskReadiness> {
    try {
      const stats = await withTimeout(this.statfs('/'), dependencyTimeoutMs);
      const total = stats.blocks * stats.bsize;
      const free = stats.bavail * stats.bsize;
      if (!(total > 0)) return { status: 'disabled' };
      const low = free < Math.max(lowDiskBytes, total * lowDiskShare);
      return { status: low ? 'low' : 'up' };
    } catch {
      return { status: 'disabled' };
    }
  }

  private async checkOpenWa(): Promise<DependencyReadiness> {
    const mode = process.env.AUTH_OTP_MODE?.trim().toLowerCase();
    if (mode !== 'openwa') return { status: 'disabled' };

    return this.checkDependency(() =>
      assertOpenWaOtpReady(
        loadOpenWaOtpConfig(),
        this.fetchImplementation,
        dependencyTimeoutMs,
      ),
    );
  }

  private async checkDependency(
    operation: () => Promise<unknown>,
  ): Promise<DependencyReadiness> {
    const startedAt = Date.now();
    try {
      await withTimeout(operation(), dependencyTimeoutMs);
      return { status: 'up', latencyMs: Date.now() - startedAt };
    } catch {
      return { status: 'down', latencyMs: Date.now() - startedAt };
    }
  }
}

export function dependencyRequired(name: string): boolean {
  const value = process.env[name]?.trim().toLowerCase();
  if (value === 'true' || value === '1') return true;
  if (value === 'false' || value === '0') return false;
  return process.env.NODE_ENV === 'production';
}

async function withTimeout<T>(
  operation: Promise<T>,
  timeoutMs: number,
): Promise<T> {
  let timeout: NodeJS.Timeout | undefined;
  try {
    return await Promise.race([
      operation,
      new Promise<never>((_, reject) => {
        timeout = setTimeout(
          () => reject(new Error('Dependency readiness timed out')),
          timeoutMs,
        );
        timeout.unref?.();
      }),
    ]);
  } finally {
    if (timeout) clearTimeout(timeout);
  }
}
