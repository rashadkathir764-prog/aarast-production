export const OutboxEventTypes = {
  conversationMessageAvailable: "CONVERSATION_MESSAGE_AVAILABLE",
  conversationActivityAvailable: "CONVERSATION_ACTIVITY_AVAILABLE",
  notificationCreated: "NOTIFICATION_CREATED",
  pushNotificationRequested: "PUSH_NOTIFICATION_REQUESTED",
  conversationAccessRevoked: "CONVERSATION_ACCESS_REVOKED",
  userSessionsRevoked: "USER_SESSIONS_REVOKED",
  sessionRevoked: "SESSION_REVOKED",
  // D139: Apple's access to the account is revoked when the account is
  // erased, Apple is removed from it, or a fresh Apple credential is not kept.
  appleCredentialRevocationRequested: "APPLE_CREDENTIAL_REVOCATION_REQUESTED",
  pushInstallationsReleased: "PUSH_INSTALLATIONS_RELEASED",
} as const;

/**
 * The events whose payload holds a credential: emptied once the event is
 * done with, delivered or given up on, so no row keeps it.
 */
export const CREDENTIAL_OUTBOX_EVENT_TYPES: ReadonlySet<string> = new Set([
  OutboxEventTypes.appleCredentialRevocationRequested,
]);

export type OutboxEventType =
  (typeof OutboxEventTypes)[keyof typeof OutboxEventTypes];
