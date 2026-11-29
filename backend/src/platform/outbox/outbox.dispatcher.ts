import { Inject, Injectable, Optional } from "@nestjs/common";
import { OutboxEvent, Prisma } from "@prisma/client";
import { revokeAppleCredential } from "../account-credentials/apple-credential";
import { OutboxEventTypes } from "./outbox.constants";
import { OutboxRetryWithProgress } from "./outbox-retry";
import {
  OUTBOX_PUSH_SINK,
  OUTBOX_REALTIME_SINK,
  OutboxPushSink,
  OutboxRealtimeSink,
} from "./outbox.ports";

@Injectable()
export class OutboxDispatcher {
  constructor(
    @Inject(OUTBOX_REALTIME_SINK)
    private readonly realtime: OutboxRealtimeSink,
    @Optional()
    @Inject(OUTBOX_PUSH_SINK)
    private readonly pushDelivery?: OutboxPushSink,
  ) {}

  async dispatch(event: OutboxEvent): Promise<void> {
    const payload = jsonObject(event.payload);
    switch (event.type) {
      case OutboxEventTypes.conversationMessageAvailable: {
        const conversationId = requiredText(payload, "conversationId");
        const messageId = requiredText(payload, "messageId");
        await this.realtime.dispatchMessageAvailable(conversationId, {
          conversationId,
          messageId,
        });
        return;
      }
      case OutboxEventTypes.conversationActivityAvailable: {
        const conversationId = requiredText(payload, "conversationId");
        const activityKind = requiredText(payload, "activityKind");
        const activity = {
          conversationId,
          activityKind,
          ...(typeof payload.messageId === "string"
            ? { messageId: payload.messageId }
            : {}),
          ...(typeof payload.eventId === "string"
            ? { eventId: payload.eventId }
            : {}),
        };
        await this.realtime.dispatchActivityAvailable(
          conversationId,
          activity,
          activityKind === "EVENT",
        );
        return;
      }
      case OutboxEventTypes.notificationCreated: {
        const userId = requiredText(payload, "userId");
        const notificationId = requiredText(payload, "notificationId");
        await this.realtime.dispatchNotificationAvailable(userId, {
          notificationId,
        });
        return;
      }
      case OutboxEventTypes.pushNotificationRequested: {
        const notificationId = requiredText(payload, "notificationId");
        if (!this.pushDelivery) {
          const error = new Error("PushDeliveryUnavailable");
          error.name = "PushDeliveryUnavailable";
          throw error;
        }
        const delivered = deliveredInstallationIds(payload);
        try {
          await this.pushDelivery.dispatchNotification(notificationId, delivered);
        } catch (error) {
          // RA-BE-190: the phones reached stay on the row; the retry sends
          // to the others only.
          const reached = (error as { deliveredInstallationIds?: unknown })
            ?.deliveredInstallationIds;
          if (
            error instanceof Error &&
            error.name === "PushDeliveryRetryRequired" &&
            Array.isArray(reached)
          ) {
            throw new OutboxRetryWithProgress(error.name, {
              pushDeliveredInstallationIds: reached.filter(
                (id): id is string => typeof id === "string",
              ),
            });
          }
          throw error;
        }
        return;
      }
      case OutboxEventTypes.conversationAccessRevoked: {
        const userId = requiredText(payload, "userId");
        const conversationIds = requiredTextArray(payload, "conversationIds");
        await this.realtime.dispatchConversationAccessRevoked(
          userId,
          conversationIds,
        );
        return;
      }
      case OutboxEventTypes.userSessionsRevoked: {
        const userId = requiredText(payload, "userId");
        await this.realtime.dispatchUserSessionsRevoked(userId);
        // D112 (Q-11): the phones signed out with the sessions stop
        // receiving the account's notifications (RA-BE-128).
        await this.pushDelivery?.releaseUserInstallations(
          userId,
          event.createdAt,
        );
        return;
      }
      case OutboxEventTypes.pushInstallationsReleased: {
        const userId = requiredText(payload, "userId");
        const keep =
          payload.keepInstallationFid === undefined
            ? undefined
            : requiredText(payload, "keepInstallationFid");
        if (!this.pushDelivery) {
          const error = new Error("PushDeliveryUnavailable");
          error.name = "PushDeliveryUnavailable";
          throw error;
        }
        // RA-BE-133: a new password let the account's other phones go;
        // the phone that set it keeps its own registration.
        await this.pushDelivery.releaseUserInstallations(
          userId,
          event.createdAt,
          keep,
        );
        return;
      }
      case OutboxEventTypes.appleCredentialRevocationRequested: {
        await revokeAppleCredential(requiredText(payload, "encryptedCredential"));
        return;
      }
      case OutboxEventTypes.sessionRevoked: {
        const sessionId = requiredText(payload, "sessionId");
        await this.realtime.dispatchSessionRevoked(sessionId);
        // RA-MO-358: a refreshed session carries its phone's push
        // registration to its next id; an ended one lets it go.
        if (payload.replacedBySessionId === undefined) {
          await this.pushDelivery?.releaseSessionInstallations(sessionId);
        } else {
          await this.pushDelivery?.moveSessionInstallations(
            sessionId,
            requiredText(payload, "replacedBySessionId"),
          );
        }
        return;
      }
      default:
        throw new Error("UnsupportedOutboxEventType");
    }
  }

  /**
   * The worker gave up on [event] after its last try failed with
   * [lastError]: a push's notice says its push failed, so nothing reads it
   * as sent. Other events have nothing to record.
   */
  async recordTerminalFailure(event: OutboxEvent, lastError: string): Promise<void> {
    if (event.type !== OutboxEventTypes.pushNotificationRequested) return;
    if (!this.pushDelivery?.recordPushFailed) return;
    const payload = jsonObject(event.payload);
    await this.pushDelivery.recordPushFailed(
      requiredText(payload, "notificationId"),
      lastError,
    );
  }
}

function deliveredInstallationIds(value: Prisma.JsonObject): string[] {
  const ids = value.pushDeliveredInstallationIds;
  return Array.isArray(ids)
    ? ids.filter((id): id is string => typeof id === "string")
    : [];
}

function requiredTextArray(value: Prisma.JsonObject, key: string): string[] {
  const values = value[key];
  if (
    !Array.isArray(values) ||
    values.length === 0 ||
    values.some((item) => typeof item !== "string" || item.trim().length === 0)
  ) {
    throw new Error("InvalidOutboxPayload");
  }
  return [...new Set(values.map((item) => (item as string).trim()))].sort();
}

function jsonObject(value: Prisma.JsonValue): Prisma.JsonObject {
  if (value == null || Array.isArray(value) || typeof value !== "object") {
    throw new Error("InvalidOutboxPayload");
  }
  return value;
}

function requiredText(value: Prisma.JsonObject, key: string): string {
  const text = value[key];
  if (typeof text !== "string" || text.trim().length === 0) {
    throw new Error("InvalidOutboxPayload");
  }
  return text.trim();
}
