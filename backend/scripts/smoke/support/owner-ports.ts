// Real owner port implementations for the managed smokes. Every one runs its
// statements on the client the calling service passes (the smoke's Prisma
// client or its transaction), exactly as the Nest wiring does.
import { AdminOwners } from '../../../src/admin/admin-owners';
import { AdminService } from '../../../src/admin/admin.service';
import { CatalogAdminService } from '../../../src/modules/catalog/infrastructure/catalog-admin.service';
import { IdentityAdminService } from '../../../src/modules/identity/infrastructure/identity-admin.service';
import { MarketplaceAdminService } from '../../../src/modules/marketplace/internal/marketplace-admin.service';
import { MessagingAdminService } from '../../../src/modules/messaging/infrastructure/messaging-admin.service';
import { NotificationsAdminService } from '../../../src/modules/notifications/infrastructure/notifications-admin.service';
import { CatalogReadService } from '../../../src/modules/catalog/infrastructure/catalog-read.service';
import { CollaborationErasureService } from '../../../src/modules/collaboration/infrastructure/collaboration-erasure.service';
import { ContributionHistoryService } from '../../../src/modules/collaboration/internal/contribution-history.service';
import { ContributorScopeService } from '../../../src/modules/collaboration/internal/contributor-scope.service';
import { ConversationRelationsService } from '../../../src/conversations/conversation-relations';
import { ConversationLifecycleService } from '../../../src/modules/messaging/internal/conversation-lifecycle.internal.module';
import { NotificationsService } from '../../../src/notifications/notifications.service';
import { PermissionService } from '../../../src/modules/collaboration/internal/permission.service';
import { SharingService } from '../../../src/modules/collaboration/internal/sharing.service';
import { FinancePortService } from '../../../src/modules/finance/infrastructure/finance-port.service';
import { GuestsPortService } from '../../../src/modules/guests/infrastructure/guests-port.service';
import { IdentityUserPortService } from '../../../src/modules/identity/infrastructure/identity-user-port.service';
import { MarketplaceErasureService } from '../../../src/modules/marketplace/infrastructure/marketplace-erasure.service';
import { ProviderReadService } from '../../../src/modules/marketplace/infrastructure/provider-read.service';
import { QuoteReadService } from '../../../src/modules/marketplace/infrastructure/quote-read.service';
import { MarketplaceRelationsService } from '../../../src/marketplace/marketplace-relations';
import { MarketplaceService } from '../../../src/marketplace/marketplace.service';
import { ProviderDashboardService } from '../../../src/provider-dashboard/provider-dashboard.service';
import { MessagingErasureService } from '../../../src/modules/messaging/infrastructure/messaging-erasure.service';
import { MessagingParticipationService } from '../../../src/modules/messaging/infrastructure/messaging-participation.service';
import { NotificationsErasureService } from '../../../src/modules/notifications/infrastructure/notifications-erasure.service';
import { PlanErasureService } from '../../../src/modules/planning/infrastructure/plan-erasure.service';
import { PlanReadService } from '../../../src/modules/planning/infrastructure/plan-read.service';
import { TasksPortService } from '../../../src/modules/tasks/infrastructure/tasks-port.service';
import { AccountDeletionService } from '../../../src/modules/identity/internal/profile/account-deletion.service';
import type { UsersService } from '../../../src/modules/identity/internal/profile/users.service';

const catalog = new CatalogReadService();

export const ownerPorts = {
  plans: new PlanReadService(),
  catalog,
  planErasure: new PlanErasureService(),
  users: new IdentityUserPortService(),
  finance: new FinancePortService(catalog),
  tasks: new TasksPortService(),
  guests: new GuestsPortService(),
  providers: new ProviderReadService(),
  quotes: new QuoteReadService(),
  marketplaceErasure: new MarketplaceErasureService(),
  messagingErasure: new MessagingErasureService(),
  notificationsErasure: new NotificationsErasureService(),
  collaborationErasure: new CollaborationErasureService(),
};

/** The five owner ports `WeddingPlansService` takes after the collaboration ports. */
export const planningOwnerPorts = [
  ownerPorts.users,
  ownerPorts.users,
  ownerPorts.finance,
  ownerPorts.tasks,
  ownerPorts.guests,
] as const;

export const messagingParticipation = new MessagingParticipationService(
  ownerPorts.providers,
  ownerPorts.plans,
  ownerPorts.quotes,
);

/** The history service over the smoke's client; the live re-check runs through the given permission service. */
export function contributionHistoryService(
  prisma: unknown,
  permissions: PermissionService,
): ContributionHistoryService {
  return new ContributionHistoryService(
    prisma as any,
    ownerPorts.plans,
    permissions,
    ownerPorts.guests,
    ownerPorts.users,
  );
}

/** `SharingService` with the five owner ports it takes after the history service. */
export function sharingService(
  prisma: unknown,
  permissions: PermissionService,
  notifications: unknown,
  invitationDelivery: unknown,
  history: ContributionHistoryService,
  realtime?: unknown,
): SharingService {
  return new SharingService(
    prisma as any,
    permissions,
    notifications as any,
    invitationDelivery as any,
    history,
    ownerPorts.plans,
    ownerPorts.users,
    ownerPorts.users,
    messagingParticipation,
    ownerPorts.tasks,
    realtime as any,
  );
}

export const marketplaceRelations = new MarketplaceRelationsService(
  ownerPorts.catalog,
  ownerPorts.plans,
  ownerPorts.users,
  ownerPorts.finance,
);

/** `MarketplaceService` with the catalog port, the contribution scope over the smoke's client and the relations service. */
export function marketplaceService(
  prisma: unknown,
  permissions: PermissionService,
  notifications: unknown,
  lifecycle: unknown,
  history?: ContributionHistoryService,
): MarketplaceService {
  const scope = new ContributorScopeService(
    history ?? contributionHistoryService(prisma, permissions),
  );
  return new MarketplaceService(
    prisma as any,
    permissions,
    notifications as any,
    lifecycle as any,
    ownerPorts.finance,
    ownerPorts.catalog,
    scope,
    marketplaceRelations,
    history,
  );
}

/** `ProviderDashboardService` with the catalog and provider-account ports and the relations service. */
export function providerDashboardService(
  prisma: unknown,
  notifications: unknown,
  mediaStorage: unknown,
  lifecycle: unknown,
): ProviderDashboardService {
  return new ProviderDashboardService(
    prisma as any,
    notifications as any,
    mediaStorage as any,
    lifecycle as any,
    ownerPorts.catalog,
    ownerPorts.users,
    marketplaceRelations,
  );
}

/** The relations a conversation shows, read through the owners' ports; the live membership reads run over the given client. */
export function conversationRelations(prisma: unknown, permissions: PermissionService): ConversationRelationsService {
  return new ConversationRelationsService(
    ownerPorts.providers,
    ownerPorts.users,
    ownerPorts.plans,
    permissions,
    ownerPorts.quotes,
  );
}

/** `NotificationsService` with the plan, scope, task, finance, provider and conversation ports; the scope runs over the given permission service. */
export function notificationsService(
  prisma: unknown,
  permissions: PermissionService,
  outbox: unknown,
): NotificationsService {
  return new NotificationsService(
    prisma as any,
    permissions,
    outbox as any,
    ownerPorts.plans,
    new ContributorScopeService(contributionHistoryService(prisma, permissions)),
    ownerPorts.tasks,
    ownerPorts.finance,
    ownerPorts.providers,
    new ConversationLifecycleService(ownerPorts.plans, ownerPorts.providers),
    ownerPorts.users,
  );
}

/** What `UsersService` wrote through the notifications port (B-33), for assertions. */
export const erasureNotices = {
  written: [] as Array<{
    userId: string;
    type?: string;
    title: unknown;
    routeTarget?: string | null;
  }>,
  async createNotificationInTransaction(
    _tx: unknown,
    input: { userId: string; type?: string; title: unknown; routeTarget?: string | null },
  ) {
    erasureNotices.written.push(input);
    return null;
  },
};

/** The nine owner ports `UsersService` takes after the media storage port. */
export const identityErasurePorts = [
  ownerPorts.planErasure,
  ownerPorts.marketplaceErasure,
  ownerPorts.messagingErasure,
  ownerPorts.notificationsErasure,
  ownerPorts.collaborationErasure,
  ownerPorts.finance,
  ownerPorts.tasks,
  ownerPorts.guests,
  erasureNotices as unknown as import('../../../src/modules/notifications/public/notifications.port').NotificationsPort,
] as const;

/** `AdminService` over the smoke's client with every owner's admin port (AdminOwners). */
export function adminService(
  prisma: unknown,
  realtime: unknown,
  notifications: unknown,
  /** The media port, for a smoke that refuses portfolio photos (B-16). */
  media: unknown = {},
): AdminService {
  return new AdminService(
    prisma as any,
    realtime as any,
    notifications as any,
    new AdminOwners(
      new IdentityAdminService(),
      ownerPorts.users,
      ownerPorts.users,
      new CatalogAdminService(),
      ownerPorts.catalog,
      new MarketplaceAdminService(),
      ownerPorts.providers,
      ownerPorts.quotes,
      new MessagingAdminService(),
      new NotificationsAdminService(),
      ownerPorts.plans,
      new PermissionService(prisma as any, ownerPorts.plans),
      ownerPorts.finance,
      media as any,
      accountDeletionService(prisma, {} as any, notifications),
    ),
  );
}

/**
 * D63: `AccountDeletionService` over the smoke's client and the real owner
 * ports; the purge runs the given `UsersService` (the one erasure saga).
 */
export function accountDeletionService(
  prisma: unknown,
  users: UsersService,
  notifications: unknown = erasureNotices,
): AccountDeletionService {
  return new AccountDeletionService(
    prisma as any,
    users,
    ownerPorts.plans,
    new PermissionService(prisma as any, ownerPorts.plans),
    ownerPorts.marketplaceErasure,
    ownerPorts.providers,
    notifications as any,
  );
}
