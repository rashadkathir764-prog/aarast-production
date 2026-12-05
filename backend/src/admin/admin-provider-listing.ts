import {
  BadRequestException,
  ConflictException,
  NotFoundException,
  UnprocessableEntityException,
} from '@nestjs/common';
import { NotificationPriority, NotificationType, Prisma, ProviderStatus } from '@prisma/client';
import { AuthenticatedUser } from '../modules/identity/public/identity-session.types';
import { recordAdminAuditChange } from '../modules/backoffice/public/admin-audit-change';
import { providerCategoryChangedNotice } from '../modules/marketplace/public/provider-profile-change';
import type { NotificationsPort } from '../modules/notifications/public/notifications.port';
import { runSerializableTransaction } from '../platform/database/serializable-transaction';
import { PrismaService } from '../platform/database/prisma.service';
import { noticeRoutes } from '../shared-kernel/routes/notification-routes';
import { characterCount } from '../shared-kernel/text/text-length';
import { toProviderResponse } from './admin.presenter';
import type { AdminOwners } from './admin-owners';
import { lockProviderReviewAccountsInTransaction } from './admin-provider-review-lock';
import {
  type AdminProviderCategoryDto,
  PROVIDER_CATEGORY_REASON_MIN_CHARACTERS,
} from './dto/admin-provider-category.dto';

export interface AdminProviderListingDependencies {
  prisma: PrismaService;
  owners: AdminOwners;
  notifications: NotificationsPort;
}

/**
 * The team's marks on a provider that passed review: the «موثّق» badge and,
 * D157 (DEC-94), his category. Each locks as the review does: the acting
 * administrator's and the owner's accounts, then the provider row; never
 * on an administrator's own listing.
 */
export class AdminProviderListing {
  constructor(private readonly deps: AdminProviderListingDependencies) {}

  /**
   * Marks (or unmarks) that an admin checked the provider's documents. Only an
   * ACTIVE listing can be verified; the badge is cleared freely.
   */
  async setVerified(currentUser: AuthenticatedUser, id: string, verified: boolean) {
    const { prisma, owners } = this.deps;
    const provider = await runSerializableTransaction(prisma, async (tx) => {
      const seed = await owners.marketplace.findProviderAccount(tx, id);
      if (!seed) {
        throw new NotFoundException('Provider not found');
      }
      if (seed.userId === currentUser.id) {
        throw new BadRequestException('Provider owners cannot verify their own listing');
      }
      await this.lockAccounts(tx, currentUser, seed.userId);
      const current = await owners.marketplace.lockProviderForUpdateInTransaction(tx, id);
      if (!current || current.userId !== seed.userId) {
        throw new NotFoundException('Provider not found');
      }
      if (verified && current.status !== ProviderStatus.ACTIVE) {
        throw new ConflictException('Only an active provider can be verified');
      }
      const before = await owners.marketplace.getProvider(tx, id);
      const updated = await owners.marketplace.recordProviderVerificationInTransaction(
        tx,
        id,
        verified
          ? { verifiedAt: new Date(), verifiedById: currentUser.id }
          : { verifiedAt: null, verifiedById: null },
      );
      recordAdminAuditChange({ verified: Boolean(before?.verifiedAt) }, { verified: updated.verifiedAt !== null });
      return owners.attachProviderDetail(tx, updated);
    });
    return toProviderResponse(provider);
  }

  /**
   * D157 (DEC-94): the team moves an approved provider to another category,
   * with a written reason the audit log keeps beside the category before and
   * after (RA-AD-23). ACTIVE and SUSPENDED both passed review: a suspension
   * stops the listing without undoing its approval, and a wrong category may
   * be what the team fixes before it activates him again. An application
   * still in review (PENDING, NEEDS_CHANGES) moves its own category; a
   * REJECTED one is not listed. His own waiting request for a category is
   * decided first, so the two paths never overwrite each other. His services
   * stay where they are, as when the team approves his own request. The
   * catalog is locked after the provider, as that request's approval does.
   */
  async changeCategory(currentUser: AuthenticatedUser, id: string, dto: AdminProviderCategoryDto) {
    const reason = typeof dto.reason === 'string' ? dto.reason.trim() : '';
    if (characterCount(reason) < PROVIDER_CATEGORY_REASON_MIN_CHARACTERS) {
      throw new BadRequestException({
        statusCode: 400,
        code: 'PROVIDER_CATEGORY_REASON_REQUIRED',
        message: `The reason has at least ${PROVIDER_CATEGORY_REASON_MIN_CHARACTERS} characters`,
      });
    }
    const categoryId = dto.categoryId;
    const { prisma, owners } = this.deps;
    const provider = await runSerializableTransaction(prisma, async (tx) => {
      const seed = await owners.marketplace.findProviderAccount(tx, id);
      if (!seed) {
        throw new NotFoundException('Provider not found');
      }
      if (seed.userId === currentUser.id) {
        throw new BadRequestException({
          statusCode: 400,
          code: 'PROVIDER_OWN_LISTING',
          message: 'Provider owners cannot change their own listing',
        });
      }
      await this.lockAccounts(tx, currentUser, seed.userId);
      const current = await owners.marketplace.lockProviderForUpdateInTransaction(tx, id);
      if (!current || current.userId !== seed.userId) {
        throw new NotFoundException('Provider not found');
      }
      if (current.status !== ProviderStatus.ACTIVE && current.status !== ProviderStatus.SUSPENDED) {
        throw new ConflictException({
          statusCode: 409,
          code: 'PROVIDER_CATEGORY_NOT_APPROVED',
          message: 'Only an approved provider is moved here; an application moves its own category',
        });
      }
      const before = await owners.marketplace.getProvider(tx, id);
      if (!before) {
        throw new NotFoundException('Provider not found');
      }
      if (before.primaryCategoryId === categoryId) {
        throw new ConflictException({
          statusCode: 409,
          code: 'PROVIDER_CATEGORY_UNCHANGED',
          message: 'The provider is already in this category',
        });
      }
      if (!(await owners.lockActiveCatalogInTransaction(tx, null, categoryId))) {
        throw new UnprocessableEntityException({
          statusCode: 422,
          code: 'PROVIDER_CATEGORY_UNAVAILABLE',
          message: 'The category is not there or not active',
        });
      }
      if (await owners.marketplace.hasPendingCategoryChangeInTransaction(tx, id)) {
        throw new ConflictException({
          statusCode: 409,
          code: 'PROVIDER_CATEGORY_CHANGE_PENDING',
          message: "Decide the provider's pending category request first",
        });
      }
      const updated = await owners.marketplace.changeProviderCategoryInTransaction(
        tx,
        id,
        categoryId,
      );
      recordAdminAuditChange(
        { categoryId: before.primaryCategoryId },
        { categoryId: updated.primaryCategoryId },
      );
      const detail = await owners.attachProviderDetail(tx, updated);
      // D157: the provider is told where his business now shows. A listing
      // with no account yet has no one to tell.
      if (updated.userId) {
        const { categories } = await owners.catalogNames(tx, [], [categoryId]);
        const notice = providerCategoryChangedNotice(categories.get(categoryId) ?? '');
        await this.deps.notifications.createNotificationInTransaction(tx, {
          userId: updated.userId,
          type: NotificationType.PROVIDER_PROFILE_CHANGE_REVIEWED,
          priority: NotificationPriority.NORMAL,
          title: notice.title,
          body: notice.body,
          entityType: 'Provider',
          entityId: updated.id,
          routeTarget: noticeRoutes.providerProfile(),
          data: {
            providerId: updated.id,
            categoryId,
            recipientAudience: 'PROVIDER',
          },
          dedupeKey: `provider-category:${updated.id}:${categoryId}:${updated.updatedAt.toISOString()}`,
        });
      }
      return detail;
    });
    return toProviderResponse(provider);
  }

  private lockAccounts(
    tx: Prisma.TransactionClient,
    currentUser: AuthenticatedUser,
    ownerUserId: string | null,
  ) {
    return lockProviderReviewAccountsInTransaction(
      tx,
      this.deps.owners,
      currentUser,
      ownerUserId,
      'Provider application not found',
    );
  }
}
