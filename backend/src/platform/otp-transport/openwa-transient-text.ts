import { readBoundedJson } from '../http/bounded-json-response';
import type { ChannelCircuitBreaker } from './channel-circuit-breaker';
import { openWaCircuitBreaker } from './openwa-channel-health';
import { loadOpenWaOtpConfig, OpenWaOtpConfig } from './openwa-otp-config';

export class OpenWaTransientDeliveryUncertainError extends Error {
  constructor() {
    super('OpenWA transient delivery outcome is uncertain');
    this.name = 'OpenWaTransientDeliveryUncertainError';
  }
}

export class OpenWaTransientDeliveryRejectedError extends Error {
  constructor(status?: number) {
    super(
      status == null
        ? 'OpenWA transient delivery was rejected'
        : `OpenWA transient delivery failed with HTTP ${status}`,
    );
    this.name = 'OpenWaTransientDeliveryRejectedError';
  }
}

/**
 * D160 step 2: nothing was sent. The connection never opened (refused, the
 * name did not resolve, the host unreachable), OpenWA said NOT_ATTEMPTED, or
 * it refused our credential (401, 403). Unlike an uncertain outcome the code
 * certainly did not leave, so whoever asked gets their quota back and keeps
 * the code they had. It extends the rejection so a caller that only knows
 * «rejected» (the invites) still reads it as not sent.
 */
export class OpenWaTransientDeliveryNotAttemptedError extends OpenWaTransientDeliveryRejectedError {
  constructor(status?: number) {
    super(status);
    this.message =
      status == null
        ? 'OpenWA transient delivery was not attempted'
        : `OpenWA transient delivery was not attempted (HTTP ${status})`;
    this.name = 'OpenWaTransientDeliveryNotAttemptedError';
  }
}

export interface OpenWaTransientTextInput {
  phone: string;
  text: string;
}

interface OpenWaTransientResponse {
  messageId?: unknown;
  timestamp?: unknown;
  deliveryStatus?: unknown;
  code?: unknown;
}

const ambiguousTransportStatuses = new Set([408, 425, 499]);

/**
 * OpenWA refused our key (401, 403): a fault of the channel's own setup that
 * no message passed. Every other 4xx stays a rejection of this message,
 * 404 included: the fork's source is not in this repository, so nothing
 * proves its 404 means only our session or route and never the recipient.
 *
 * Why the whole refund of a NOT_ATTEMPTED is safe: no cause the person
 * asking can steer reaches it. The causes are a connection that never
 * opened (the network between us and OpenWA), our credential (401, 403),
 * and OpenWA's explicit NOT_ATTEMPTED (its session not ready to send). A
 * malformed number is refused before OpenWA is asked, and every answer
 * about the recipient (4xx, REJECTED) or of unknown meaning (a bare 5xx)
 * stays rejected or uncertain, which keep the quota spent.
 */
const notAttemptedStatuses = new Set([401, 403]);

/**
 * Errors raised before the socket to OpenWA was open, so before any byte of
 * the request left (Node's `connect` and `getaddrinfo` codes, and undici's
 * connect timeout). Anything else that breaks the request (a reset, «other
 * side closed», our own abort) may come after OpenWA took the message.
 */
const neverConnectedCodes = new Set([
  'ECONNREFUSED',
  'ENOTFOUND',
  'EAI_AGAIN',
  'EHOSTUNREACH',
  'ENETUNREACH',
  'EHOSTDOWN',
  'ENETDOWN',
  'EADDRNOTAVAIL',
  'UND_ERR_CONNECT_TIMEOUT',
]);

/**
 * The connection was open and then dropped with no answer at all. The
 * message stays uncertain (OpenWA may have died after sending), but it is
 * the channel failing, not a recipient: the SSH tunnel to OpenWA accepts and
 * then closes (ECONNRESET) whenever OpenWA behind it is down.
 */
const droppedCodes = new Set(['ECONNRESET', 'EPIPE', 'UND_ERR_SOCKET', 'UND_ERR_CLOSED']);

/** The system codes in a fetch failure: its cause, nested causes, gathered errors. */
function failureCodes(error: unknown, depth = 0): string[] {
  if (depth > 4 || typeof error !== 'object' || error === null) return [];
  const codes: string[] = [];
  const code = (error as { code?: unknown }).code;
  if (typeof code === 'string') codes.push(code);
  const gathered = (error as { errors?: unknown }).errors;
  if (Array.isArray(gathered)) {
    for (const item of gathered) codes.push(...failureCodes(item, depth + 1));
  }
  codes.push(...failureCodes((error as { cause?: unknown }).cause, depth + 1));
  return codes;
}

/**
 * Sends one individual, short-lived machine message through Aarast's hardened
 * OpenWA contract. The recipient and body never enter the normal OpenWA
 * message store, hooks, webhooks, sockets, or application logs.
 *
 * It tells [breaker] what the channel did: answered (success), failed
 * itself (failure), or took the request without an answer in time (neutral).
 */
export async function sendOpenWaTransientText(
  input: OpenWaTransientTextInput,
  config: OpenWaOtpConfig = loadOpenWaOtpConfig(),
  fetchImplementation: typeof fetch = fetch,
  breaker: ChannelCircuitBreaker = openWaCircuitBreaker(),
): Promise<void> {
  const digits = input.phone.replace(/\D/g, '');
  // D158: an E.164 number of any country, seven digits the shortest.
  if (!/^[1-9]\d{6,14}$/.test(digits)) {
    throw new OpenWaTransientDeliveryRejectedError();
  }
  if (!input.text.trim() || input.text.length > 512) {
    throw new OpenWaTransientDeliveryRejectedError();
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), config.timeoutMs);
  const sessionId = encodeURIComponent(config.sessionId);

  try {
    let response: Response;
    try {
      response = await fetchImplementation(
        `${config.baseUrl}/api/sessions/${sessionId}/messages/send-transient-text`,
        {
          method: 'POST',
          headers: {
            'X-API-Key': config.apiKey,
            'Content-Type': 'application/json',
          },
          redirect: 'error',
          signal: controller.signal,
          body: JSON.stringify({
            chatId: `${digits}@c.us`,
            text: input.text,
          }),
        },
      );
    } catch (error) {
      const codes = failureCodes(error);
      if (codes.length > 0 && codes.every((code) => neverConnectedCodes.has(code))) {
        breaker.recordFailure();
        throw new OpenWaTransientDeliveryNotAttemptedError();
      }
      if (codes.some((code) => droppedCodes.has(code))) {
        breaker.recordFailure();
      } else {
        breaker.recordNeutral();
      }
      // The connection can disappear after WhatsApp accepted the message.
      throw new OpenWaTransientDeliveryUncertainError();
    }

    if (!response.ok) {
      if (ambiguousTransportStatuses.has(response.status)) {
        breaker.recordNeutral();
        throw new OpenWaTransientDeliveryUncertainError();
      }
      if (notAttemptedStatuses.has(response.status)) {
        breaker.recordFailure();
        throw new OpenWaTransientDeliveryNotAttemptedError(response.status);
      }
      if (response.status >= 500) {
        const code = await readSafeDeliveryCode(response);
        if (code === 'NOT_ATTEMPTED') {
          breaker.recordFailure();
          throw new OpenWaTransientDeliveryNotAttemptedError(response.status);
        }
        if (code === 'REJECTED') {
          // OpenWA answered about this recipient: the channel works.
          breaker.recordSuccess();
          throw new OpenWaTransientDeliveryRejectedError(response.status);
        }
        // A proxy/transport 5xx can arrive after OpenWA accepted the message.
        // Only OpenWA's two explicit definitive codes are safe to reject;
        // unknown, malformed, and DELIVERY_UNCERTAIN responses retain the OTP.
        // For the breaker it is neutral: no proof the channel works (so it
        // must not wipe a run of failures) and none that it is down (a crash
        // on one message must not let anyone open it for everyone); OpenWA's
        // readiness, read every 30 s, says which.
        breaker.recordNeutral();
        throw new OpenWaTransientDeliveryUncertainError();
      }
      breaker.recordSuccess();
      throw new OpenWaTransientDeliveryRejectedError(response.status);
    }

    breaker.recordSuccess();
    let payload: OpenWaTransientResponse;
    try {
      payload = await readBoundedJson<OpenWaTransientResponse>(response);
    } catch {
      throw new OpenWaTransientDeliveryUncertainError();
    }
    if (
      typeof payload.messageId !== 'string' ||
      !payload.messageId.trim() ||
      typeof payload.timestamp !== 'number' ||
      !Number.isFinite(payload.timestamp) ||
      payload.timestamp <= 0 ||
      payload.deliveryStatus !== 'DELIVERED'
    ) {
      throw new OpenWaTransientDeliveryUncertainError();
    }
  } finally {
    clearTimeout(timeout);
  }
}

async function readSafeDeliveryCode(response: Response): Promise<string | null> {
  try {
    const payload = await readBoundedJson<OpenWaTransientResponse>(response);
    return typeof payload.code === 'string' ? payload.code : null;
  } catch {
    return null;
  }
}
