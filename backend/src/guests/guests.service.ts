import { randomUUID } from "node:crypto";
import {
  BadRequestException,
  ConflictException,
  Inject,
  Injectable,
  NotFoundException,
  UnprocessableEntityException,
} from "@nestjs/common";
import {
  ContributionAction,
  ContributionEntityType,
  ContributionPermission,
  ContributionSection,
  Guest,
  GuestAttendanceStatus,
  GuestGroup,
  GuestInvitationSendKind,
  GuestInvitationSendStatus,
  GuestInvitationStatus,
  GuestSide,
  GuestStatus,
  PlanEventType,
  Prisma,
} from "@prisma/client";
import { AuthenticatedUser } from "../modules/identity/public/identity-session.types";
import { duplicateValueConflict } from "../platform/http/duplicate-value";
import { ListQueryDto } from "../platform/http/list-query.dto";
import { PhoneNormalizer } from "../shared-kernel/phone/phone-normalizer";
import { GUEST_COPY } from "../shared-kernel/copy/guests.ar";
import {
  runRetryableTransaction,
  runSerializableTransaction,
} from "../platform/database/serializable-transaction";
import {
  COLLABORATION_HISTORY_PORT,
  type CollaborationHistoryPort as ContributionHistoryService,
} from "../modules/collaboration/public/collaboration-history.port";
import { buildContributionSnapshot } from "../modules/collaboration/public/contribution-snapshot.builder";
import {
  COLLABORATION_SCOPE_PORT,
  type CollaborationScopePort as ContributorScopeService,
} from "../modules/collaboration/public/collaboration-scope.port";
import { PrismaService } from "../platform/database/prisma.service";
import {
  COLLABORATION_PERMISSION_PORT,
  type CollaborationPermissionPort as PermissionService,
  PlanAccessContext,
  seesWholePlan,
} from "../modules/collaboration/public/collaboration-permission.port";
import { BulkGuestsDto } from "./dto/bulk-guests.dto";
import { CreateGuestGroupDto } from "./dto/create-guest-group.dto";
import { CreateGuestDto } from "./dto/create-guest.dto";
import { CreateGuestWithEventsDto } from "./dto/create-guest-with-events.dto";
import { UpdateGuestGroupDto } from "./dto/update-guest-group.dto";
import { UpdateGuestDto } from "./dto/update-guest.dto";
import {
  PLAN_READ_PORT,
  type PlanReadPort,
} from "../modules/planning/public/plan-read.port";
import {
  invitableEvents,
  planEventLabel,
  planEventNaming,
} from "../modules/guests/domain/invitation-card";
import { PLAN_GUESTS_MAX } from "../modules/guests/public/guest-text-limits";
import {
  attendanceFromStatus,
  statusFromAttendance,
} from "../modules/guests/public/guest-reply";
import {
  countGuestGroupsForSummary,
  countPlanGuests,
  createGuest,
  createGuestEventInvites,
  createGuestGroup,
  createGuests,
  deleteGuest,
  deleteGuestGroup,
  findDuplicateGuest,
  findGuestById,
  findGuestGroupById,
  findSavedGuestPhones,
  type GuestEventInviteRow,
  type NewGuestValues,
  listGuestEventInvites,
  listGuestsForSummary,
  listPlanGuestGroups,
  listPlanGuests,
  lockGuestForUpdate,
  lockGuestGroupForShare,
  lockGuestGroupForUpdate,
  recordGuestEventAnswer,
  replaceGuestEventInvites,
  updateGuest,
  updateGuestGroup,
} from '../modules/guests/infrastructure/guests.repository';
import {
  listGuestInvitationSends,
  sentInvitations,
} from '../modules/guests/infrastructure/guest-rsvp.repository';
import { toldOccasions, weddingOccasionId } from '../modules/guests/domain/guest-invitations';
import {
  assertFieldsUnchangedSince,
  checkableFields,
} from "../shared-kernel/versioning/changed-elsewhere";

/**
 * RA-BE-82: the refusal of a name of only spaces, by what is named. Said to
 * nobody in particular, so it holds for the groom, the bride and a helper.
 */
const NAME_REQUIRED = {
  GUEST_NAME_REQUIRED: "الاسم لا يمكن أن يكون فارغًا.",
  GUEST_GROUP_NAME_REQUIRED: "اسم المجموعة لا يمكن أن يكون فارغًا.",
} as const;

/**
 * RA-MO-344: the guest's fields an edit or a delete may say it read: the
 * ones a person writes, never what only the server writes (the guest's own
 * link, their answer's time).
 */
export const GUEST_CHECKABLE_FIELDS = [
  "name",
  "phone",
  "groupId",
  "side",
  "status",
  "invitationStatus",
  "attendanceStatus",
  "seatsCount",
  "companionsCount",
  "notes",
] as const;

/** D83: the guest's reply to one event of the plan beyond the wedding. */
export interface GuestEventReply {
  planEventId: string;
  attendanceStatus: GuestAttendanceStatus;
  companionsCount: number;
  respondedAt: Date | null;
  /** D116: the event's version answered; null for an answer from before versions. */
  answeredVersion: number | null;
}

/**
 * D116: what the guest was told of one occasion (the wedding's row among
 * them): the last version a send the person said they sent named, when,
 * and the last reminder. Read from the send record; kept nowhere else.
 */
export interface GuestToldOccasion {
  planEventId: string;
  version: number;
  at: Date;
  remindedAt: Date | null;
}

/** D116: the guest's last send, so a round left half way can be picked up. */
export interface GuestLastSend {
  id: string;
  kind: GuestInvitationSendKind;
  planEventId: string | null;
  status: GuestInvitationSendStatus;
  createdAt: Date;
}

/** D83: one event's figures in the guests summary. */
export interface GuestEventCounters {
  planEventId: string;
  label: string;
  invited: number;
  confirmed: number;
  declined: number;
  pending: number;
  companions: number;
}

export interface GuestResponse {
  id: string;
  weddingPlanId: string;
  groupId: string | null;
  name: string;
  phone: string | null;
  side: GuestSide;
  status: GuestStatus;
  invitationStatus: GuestInvitationStatus;
  attendanceStatus: GuestAttendanceStatus;
  seatsCount: number;
  companionsCount: number;
  notes: string | null;
  createdAt: Date;
  updatedAt: Date;
  /**
   * D80: the reader may change this guest (and reads its phone and notes):
   * the owner for every guest, a helper for the guests they added.
   */
  editable: boolean;
  /** D83: the events beyond the wedding this guest is invited to, each with its reply. */
  events: GuestEventReply[];
  /** D116: the wedding row's version the wedding answer was given to. */
  weddingAnsweredVersion: number | null;
  /** D116: when the guest's page was first drawn in a browser. */
  linkOpenedAt: Date | null;
  /** D116: what the guest was told of each occasion. */
  told: GuestToldOccasion[];
  lastSend: GuestLastSend | null;
}

/** D116: the send record of the guests a response names. */
interface GuestSendRecord {
  told: GuestToldOccasion[];
  lastSend: GuestLastSend | null;
}

export interface GuestGroupResponse {
  id: string;
  weddingPlanId: string;
  name: string;
  notes: string | null;
  sortOrder: number;
  createdAt: Date;
  updatedAt: Date;
  /** D80: the reader may rename or remove this group. */
  editable: boolean;
}

export interface BulkGuestsResponse {
  created: GuestResponse[];
}

export interface GuestsSummaryResponse {
  weddingPlanId: string;
  totalGuests: number;
  confirmedGuests: number;
  confirmed: number;
  declinedGuests: number;
  declined: number;
  notAttending: number;
  pendingGuests: number;
  pending: number;
  waiting: number;
  /** D116: of `pending`, those an invitation reached. */
  awaitingReply: number;
  invitedGuests: number;
  missingPhoneCount: number;
  missingNameCount: number;
  incompleteGuestsCount: number;
  groupsCount: number;
  seatsTotal: number;
  expectedSeatsCount: number;
  companionsTotal: number;
  companionsExpectedCount: number;
  bySide: Record<GuestSide, number>;
  bySideForSuper: {
    groom: number;
    bride: number;
    unknown: number;
  };
  byGroup: Record<string, number>;
  byInvitationStatus: Record<GuestInvitationStatus, number>;
  byAttendanceStatus: Record<GuestAttendanceStatus, number>;
  /** D83: per event beyond the wedding, in the plan's order; only events with invited guests. */
  byEvent: GuestEventCounters[];
}

@Injectable()
export class GuestsService {
  constructor(
    private readonly prisma: PrismaService,
    @Inject(COLLABORATION_PERMISSION_PORT)
    private readonly permissions: PermissionService,
    @Inject(COLLABORATION_HISTORY_PORT)
    private readonly contributionHistory: ContributionHistoryService,
    @Inject(COLLABORATION_SCOPE_PORT)
    private readonly contributorScope: ContributorScopeService,
    @Inject(PLAN_READ_PORT)
    private readonly plans: PlanReadPort,
  ) {}

  async findForPlan(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    query?: ListQueryDto,
  ): Promise<GuestResponse[]> {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const context = await this.permissions.assertPlanReadableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        const canManageGuests = this.permissions.canManageGuests(context);
        const contributorScope = await this.liveGuestScope(
          tx,
          context,
          currentUser.id,
        );
        // A participant without the guests right reads the names through
        // the plan read view, never these live rows.
        if (contributorScope !== null && !canManageGuests) return [];

        // D80: a helper reads every guest of the plan; the phone, the notes
        // and the edit stay with the owner and with whoever added the guest.
        const guests = await listPlanGuests(tx, weddingPlanId, null, query);
        const guestIds = guests.map((guest) => guest.id);
        const events = this.groupEventReplies(
          await listGuestEventInvites(tx, guestIds),
        );
        const records = await this.sendRecords(tx, guestIds);
        return guests.map((guest) =>
          this.toResponse(
            guest,
            canManageGuests &&
              (contributorScope === null || contributorScope.has(guest.id)),
            events.get(guest.id),
            records.get(guest.id),
          ),
        );
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  async findOne(
    currentUser: AuthenticatedUser,
    id: string,
  ): Promise<GuestResponse> {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const guest = await findGuestById(tx, id);
        if (!guest) throw new NotFoundException("Guest not found");
        const context = await this.permissions.assertPlanReadableInTransaction(
          tx,
          guest.weddingPlanId,
          currentUser,
        );
        await this.assertLiveGuestReadable(
          tx,
          context,
          currentUser.id,
          guest,
        );
        // Only the reader's own guests open here (D80), so the right to
        // manage guests is the right to this one.
        return this.toResponse(
          guest,
          this.permissions.canManageGuests(context),
          await this.guestEvents(tx, guest.id),
          (await this.sendRecords(tx, [guest.id])).get(guest.id),
        );
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  async create(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    dto: CreateGuestWithEventsDto,
  ): Promise<GuestResponse> {
    const { guest, events } = await this.catchDuplicateGuestConflict(
      runSerializableTransaction(this.prisma, async (tx) => {
        const context = await this.permissions.assertGuestManageableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        await this.assertPlanHoldsMore(tx, weddingPlanId, 1);
        const eventIds = await this.resolveEventIds(
          tx,
          weddingPlanId,
          dto.eventIds,
        );
        const created = await this.createGuestInTransaction(
          tx,
          weddingPlanId,
          dto,
          context,
          currentUser.id,
        );
        const events = await this.linkGuestEvents(tx, created.id, eventIds);
        await this.recordGuestContribution(
          tx,
          context,
          created,
          ContributionAction.CREATED,
        );
        return { guest: created, events };
      }),
    );

    return this.toResponse(guest, true, events);
  }

  async bulkCreate(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    dto: BulkGuestsDto,
  ): Promise<BulkGuestsResponse> {
    if (!Array.isArray(dto.items) || dto.items.length === 0) {
      throw new BadRequestException("items must contain at least one guest");
    }
    if (dto.items.length > 200) {
      throw new BadRequestException("items must not exceed 200 guests");
    }

    const created = await this.catchDuplicateGuestConflict(
      runSerializableTransaction(this.prisma, async (tx) => {
        const context = await this.permissions.assertGuestManageableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        await this.assertPlanHoldsMore(tx, weddingPlanId, dto.items.length);
        const guests = await this.createGuestsInTransaction(
          tx,
          weddingPlanId,
          dto.items,
          context,
          currentUser.id,
        );
        // RA-BE-181: one lookup of the history scope and the member's tenure
        // for the whole list (the owner records nothing).
        await this.contributionHistory.recordManyForContextInTransaction(
          tx,
          context,
          guests.map(({ guest }) =>
            this.guestContribution(guest, ContributionAction.CREATED),
          ),
        );
        return guests;
      }),
    );

    return {
      created: created.map(({ guest, events }) =>
        this.toResponse(guest, true, events),
      ),
    };
  }

  async update(
    currentUser: AuthenticatedUser,
    id: string,
    dto: UpdateGuestDto,
  ): Promise<GuestResponse> {
    const existing = await this.findGuestOrThrow(id);
    const groupId =
      dto.groupId !== undefined ? this.optionalId(dto.groupId) : undefined;
    const mappedStatus =
      dto.attendanceStatus !== undefined
        ? this.statusFromAttendance(dto.attendanceStatus)
        : null;

    const { guest, events, record } = await this.catchDuplicateGuestConflict(
      runSerializableTransaction(this.prisma, async (tx) => {
        const context = await this.permissions.assertGuestManageableInTransaction(
          tx,
          existing.weddingPlanId,
          currentUser,
        );
        if (dto.groupId !== undefined) {
          await this.assertGroupLinkableInTransaction(
            tx,
            dto.groupId,
            existing.weddingPlanId,
            context,
            currentUser.id,
          );
        }
        const current = await this.findGuestInTransactionOrThrow(
          tx,
          id,
          existing.weddingPlanId,
        );
        await this.assertGuestInMutationScope(
          tx,
          context,
          currentUser.id,
          current,
        );
        // RA-MO-344: an edit made from an older read of the guest.
        assertFieldsUnchangedSince(
          dto.expected,
          checkableFields(current, GUEST_CHECKABLE_FIELDS),
          "تغيّر الضيف من جهاز آخر. بعد تحديث الشاشة يمكن التعديل من جديد.",
        );
        const name =
          dto.name !== undefined
            ? this.requiredName(dto.name, "GUEST_NAME_REQUIRED")
            : current.name;
        const phone =
          dto.phone !== undefined
            ? PhoneNormalizer.normalizeOptional(dto.phone)
            : current.normalizedPhone;

        await this.assertGuestIsNotDuplicate(tx, {
          weddingPlanId: current.weddingPlanId,
          normalizedPhone: phone,
          excludeGuestId: current.id,
        });

        // D200 (3): seats are the women's wedding's, the bride's plan: there
        // a guest's companions fit in their seats, as the guest's own reply
        // is held (`rsvpCompanionsAllowed`). The organizer's edit was not.
        if (context.plan.persona === "BRIDE") {
          const seats = dto.seatsCount ?? current.seatsCount;
          const companions = dto.companionsCount ?? current.companionsCount;
          if (
            (dto.seatsCount !== undefined || dto.companionsCount !== undefined) &&
            companions > Math.max(0, seats - 1)
          ) {
            throw new BadRequestException({
              statusCode: 400,
              code: "GUEST_COMPANIONS_OVER_SEATS",
              message: GUEST_COPY.companionsOverSeats,
            });
          }
        }

        // D116: an answer the owner records is to each occasion as it is now.
        const weddingAnswered =
          dto.status !== undefined || dto.attendanceStatus !== undefined;
        const planEvents =
          weddingAnswered || dto.eventReplies?.length
            ? await this.plans.listPlanEvents(tx, current.weddingPlanId)
            : [];
        const versionOf = (planEventId: string) =>
          planEvents.find((event) => event.id === planEventId)?.version ?? 1;
        const weddingVersion =
          planEvents.find((event) => event.type === "WEDDING")?.version ?? 1;

        const updated = await updateGuest(
          tx,
          id,
          {
            ...(dto.name !== undefined
              ? {
                  name,
                  normalizedName: this.normalizeGuestName(name),
                }
              : {}),
            ...(dto.phone !== undefined
              ? { phone, normalizedPhone: phone }
              : {}),
            ...(dto.groupId !== undefined ? { groupId } : {}),
            ...(dto.side !== undefined ? { side: dto.side } : {}),
            // A guest's reply is one fact in two columns: the owner's form
            // writes `status`, the guest's reply page `attendanceStatus`. A
            // write of either keeps the other with it, as a new guest does;
            // a form save that wrote only `status` left the reply behind, and
            // the guest list and the home read different answers.
            ...(dto.status !== undefined
              ? {
                  status: dto.status,
                  ...(dto.attendanceStatus === undefined
                    ? { attendanceStatus: this.attendanceFromStatus(dto.status) }
                    : {}),
                }
              : {}),
            ...(dto.invitationStatus !== undefined
              ? { invitationStatus: dto.invitationStatus }
              : {}),
            ...(dto.attendanceStatus !== undefined
              ? {
                  attendanceStatus: dto.attendanceStatus,
                  ...(dto.status === undefined && mappedStatus
                    ? { status: mappedStatus }
                    : {}),
                }
              : {}),
            ...(dto.seatsCount !== undefined
              ? { seatsCount: this.validSeatsCount(dto.seatsCount) }
              : {}),
            ...(dto.companionsCount !== undefined
              ? {
                  companionsCount: this.validCompanionsCount(
                    dto.companionsCount,
                  ),
                }
              : {}),
            ...(dto.notes !== undefined
              ? { notes: this.optionalText(dto.notes) }
              : {}),
            ...(weddingAnswered ? { weddingAnsweredVersion: weddingVersion } : {}),
          },
        );
        let events = await this.linkGuestEvents(
          tx,
          current.id,
          await this.resolveEventIds(tx, current.weddingPlanId, dto.eventIds),
        );
        if (dto.eventReplies?.length) {
          const invited = new Set(events.map((event) => event.planEventId));
          for (const reply of dto.eventReplies) {
            if (!invited.has(reply.planEventId)) {
              throw new BadRequestException({
                statusCode: 400,
                code: "GUEST_EVENT_NOT_INVITED",
                message: "الضيف غير مدعو لهذه المناسبة.",
              });
            }
            await recordGuestEventAnswer(tx, current.id, reply.planEventId, {
              attendanceStatus: reply.attendanceStatus,
              companionsCount:
                reply.attendanceStatus === GuestAttendanceStatus.CONFIRMED
                  ? this.validCompanionsCount(reply.companionsCount ?? 0)
                  : 0,
              answeredVersion: versionOf(reply.planEventId),
            });
          }
          events = await this.guestEvents(tx, current.id);
        }
        const action = this.guestUpdateAction(current, updated);
        await this.recordGuestContribution(tx, context, updated, action);
        // D116: the guest answered with what they were told, as every read
        // does; without it the phone took a changed guest (invited to the
        // lunch) as never told and said «بلا دعوة».
        const record = (await this.sendRecords(tx, [current.id])).get(
          current.id,
        );
        return { guest: updated, events, record };
      }),
    );

    return this.toResponse(guest, true, events, record);
  }

  async remove(
    currentUser: AuthenticatedUser,
    id: string,
    expected?: Record<string, unknown>,
  ): Promise<{ id: string; deleted: true }> {
    const existing = await this.findGuestOrThrow(id);
    await runSerializableTransaction(this.prisma, async (tx) => {
      const context = await this.permissions.assertGuestManageableInTransaction(
        tx,
        existing.weddingPlanId,
        currentUser,
      );
      const current = await this.findGuestInTransactionOrThrow(
        tx,
        id,
        existing.weddingPlanId,
      );
      await this.assertGuestInMutationScope(
        tx,
        context,
        currentUser.id,
        current,
      );
      // RA-MO-344: a delete made from an older read of the guest.
      assertFieldsUnchangedSince(
        expected,
        checkableFields(current, GUEST_CHECKABLE_FIELDS),
        "تغيّر الضيف من جهاز آخر قبل الحذف، فلم يُحذف.",
      );
      await this.recordGuestContribution(
        tx,
        context,
        current,
        ContributionAction.DELETED,
      );
      await deleteGuest(tx, id);
    });
    return { id, deleted: true };
  }

  async findGroups(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
  ): Promise<GuestGroupResponse[]> {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const context = await this.permissions.assertPlanReadableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        const canManageGuests = this.permissions.canManageGuests(context);
        const contributorScope = await this.liveGroupScope(
          tx,
          context,
          currentUser.id,
        );
        if (contributorScope !== null && !canManageGuests) return [];
        // D80: every group of the plan is readable; its notes and its
        // rename or removal stay with the owner and whoever made it.
        const groups = await listPlanGuestGroups(tx, weddingPlanId, null);
        return groups.map((group) =>
          this.toGroupResponse(
            group,
            canManageGuests &&
              (contributorScope === null || contributorScope.has(group.id)),
          ),
        );
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  async createGroup(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
    dto: CreateGuestGroupDto,
  ): Promise<GuestGroupResponse> {
    const group = await this.catchDuplicateGroupConflict(
      runSerializableTransaction(this.prisma, async (tx) => {
        const context = await this.permissions.assertGuestManageableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        const created = await createGuestGroup(tx, {
          weddingPlanId,
          name: this.requiredName(dto.name, "GUEST_GROUP_NAME_REQUIRED"),
          notes: this.optionalText(dto.notes),
          sortOrder: dto.sortOrder ?? 0,
        });
        await this.recordGuestGroupContribution(
          tx,
          context,
          created,
          ContributionAction.CREATED,
        );
        return created;
      }),
    );
    return this.toGroupResponse(group);
  }

  async updateGroup(
    currentUser: AuthenticatedUser,
    id: string,
    dto: UpdateGuestGroupDto,
  ): Promise<GuestGroupResponse> {
    const existing = await this.findGroupOrThrow(id);
    const group = await this.catchDuplicateGroupConflict(
      runSerializableTransaction(this.prisma, async (tx) => {
        const context = await this.permissions.assertGuestManageableInTransaction(
          tx,
          existing.weddingPlanId,
          currentUser,
        );
        const current = await this.findGroupInTransactionOrThrow(
          tx,
          id,
          existing.weddingPlanId,
        );
        await this.assertGroupInMutationScope(
          tx,
          context,
          currentUser.id,
          current,
        );
        const updated = await updateGuestGroup(
          tx,
          id,
          {
            ...(dto.name !== undefined
              ? {
                  name: this.requiredName(dto.name, "GUEST_GROUP_NAME_REQUIRED"),
                }
              : {}),
            ...(dto.notes !== undefined
              ? { notes: this.optionalText(dto.notes) }
              : {}),
            ...(dto.sortOrder !== undefined
              ? { sortOrder: dto.sortOrder }
              : {}),
          },
        );
        await this.recordGuestGroupContribution(
          tx,
          context,
          updated,
          ContributionAction.UPDATED,
        );
        return updated;
      }),
    );
    return this.toGroupResponse(group);
  }

  async removeGroup(
    currentUser: AuthenticatedUser,
    id: string,
  ): Promise<{ id: string; deleted: true }> {
    const existing = await this.findGroupOrThrow(id);
    await runSerializableTransaction(this.prisma, async (tx) => {
      const context = await this.permissions.assertGuestManageableInTransaction(
        tx,
        existing.weddingPlanId,
        currentUser,
      );
      const current = await this.findGroupInTransactionOrThrow(
        tx,
        id,
        existing.weddingPlanId,
      );
      await this.assertGroupInMutationScope(
        tx,
        context,
        currentUser.id,
        current,
      );
      await this.recordGuestGroupContribution(
        tx,
        context,
        current,
        ContributionAction.DELETED,
      );
      await deleteGuestGroup(tx, id);
    });
    return { id, deleted: true };
  }

  async summary(
    currentUser: AuthenticatedUser,
    weddingPlanId: string,
  ): Promise<GuestsSummaryResponse> {
    return runRetryableTransaction(
      this.prisma,
      async (tx) => {
        const context = await this.permissions.assertPlanReadableInTransaction(
          tx,
          weddingPlanId,
          currentUser,
        );
        const canManageGuests = this.permissions.canManageGuests(context);
        // D80: the figures count the whole plan for whoever reads its live
        // guests; a participant without the guests right reads none here.
        const [guests, groupsCount] =
          this.isContributor(context) && !canManageGuests
            ? [[], 0]
            : await Promise.all([
                listGuestsForSummary(tx, weddingPlanId, null),
                countGuestGroupsForSummary(tx, weddingPlanId, null),
              ]);
        const bySide = this.emptySideCounts();
        const byInvitationStatus = this.emptyInvitationStatusCounts();
        const byAttendanceStatus = this.emptyAttendanceStatusCounts();
        const byGroup: Record<string, number> = {};
        let seatsTotal = 0;
        let companionsTotal = 0;
        let missingPhoneCount = 0;
        let missingNameCount = 0;
        let incompleteGuestsCount = 0;

        for (const guest of guests) {
          bySide[guest.side]++;
          byInvitationStatus[guest.invitationStatus]++;
          byAttendanceStatus[guest.attendanceStatus]++;
          seatsTotal += guest.seatsCount;
          companionsTotal += guest.companionsCount;
          const groupKey = guest.group?.name ?? "ungrouped";
          byGroup[groupKey] = (byGroup[groupKey] ?? 0) + 1;
          if (!guest.phone) missingPhoneCount++;
          if (!guest.name.trim()) missingNameCount++;
          if (this.isIncompleteGuest(guest)) incompleteGuestsCount++;
        }
        const confirmed = byAttendanceStatus[GuestAttendanceStatus.CONFIRMED];
        const declined = byAttendanceStatus[GuestAttendanceStatus.DECLINED];
        const pending = byAttendanceStatus[GuestAttendanceStatus.PENDING];
        // D116: of the pending, who an invitation reached (the send log the
        // guest's `told` reads); the home says «لم يردّوا» of them only.
        const pendingIds = guests
          .filter(
            (guest) =>
              guest.attendanceStatus === GuestAttendanceStatus.PENDING,
          )
          .map((guest) => guest.id);
        const records =
          pendingIds.length === 0
            ? new Map<string, GuestSendRecord>()
            : await this.sendRecords(tx, pendingIds);
        // Of the wedding alone, as the tab counts it (review 2026-12-09).
        const wedding = weddingOccasionId(context.plan.id);
        const awaitingReply = [...records.values()].filter((record) =>
          record.told.some((told) => told.planEventId === wedding),
        ).length;
        const byEvent =
          guests.length === 0
            ? []
            : await this.eventCounters(
                tx,
                context.plan,
                guests.map((guest) => guest.id),
              );

        return {
      byEvent,
      weddingPlanId,
      totalGuests: guests.length,
      confirmedGuests: confirmed,
      confirmed,
      declinedGuests: declined,
      declined,
      notAttending: declined,
      pendingGuests: pending,
      pending,
      waiting: pending,
      awaitingReply,
      invitedGuests: guests.filter(
        (guest) => guest.status === GuestStatus.INVITED,
      ).length,
      missingPhoneCount,
      missingNameCount,
      incompleteGuestsCount,
      groupsCount,
      seatsTotal,
      expectedSeatsCount: seatsTotal,
      companionsTotal,
      companionsExpectedCount: companionsTotal,
      bySide,
      bySideForSuper: {
        groom: bySide[GuestSide.GROOM],
        bride: bySide[GuestSide.BRIDE],
        unknown:
          bySide[GuestSide.FAMILY] +
          bySide[GuestSide.FRIEND] +
          bySide[GuestSide.OTHER],
      },
      byGroup,
      byInvitationStatus,
      byAttendanceStatus,
        };
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.RepeatableRead },
    );
  }

  /**
   * D83: the events a guest may be invited to beyond the wedding. Every id
   * must be one of the plan's events other than the wedding row; checked
   * before anything is written, so a refused list saves nothing.
   */
  private async resolveEventIds(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    eventIds: readonly string[] | undefined,
  ): Promise<string[] | undefined> {
    if (eventIds === undefined) return undefined;
    return this.pickPlanEventIds(
      await this.plans.listPlanEvents(tx, weddingPlanId),
      eventIds,
    );
  }

  /** The asked ids that are the plan's own events; the rest refuses the list. */
  private pickPlanEventIds(
    events: ReadonlyArray<{ id: string; type: PlanEventType }>,
    eventIds: readonly string[],
  ): string[] {
    const allowed = new Set(invitableEvents(events).map((event) => event.id));
    // D116: every guest is invited to the wedding, whose row is now always
    // there and may come back in a list the phone built from it; it is no
    // event to link, and no reason to refuse the rest.
    const weddingIds = new Set(
      events.filter((event) => event.type === "WEDDING").map((event) => event.id),
    );
    const wanted = [
      ...new Set(eventIds.map((id) => id.trim()).filter((id) => !weddingIds.has(id))),
    ];
    if (wanted.some((id) => !allowed.has(id))) {
      throw new BadRequestException({
        statusCode: 400,
        code: "GUEST_EVENT_UNKNOWN",
        message: "المناسبة ليست من مناسبات الخطة.",
      });
    }
    return wanted;
  }

  /**
   * Given ids replace the guest's events (replies to events that stay are
   * kept); undefined leaves them as they are. Returns the guest's events.
   */
  private async linkGuestEvents(
    tx: Prisma.TransactionClient,
    guestId: string,
    eventIds: readonly string[] | undefined,
  ): Promise<GuestEventReply[]> {
    if (eventIds !== undefined) {
      await replaceGuestEventInvites(tx, guestId, eventIds);
    }
    return this.guestEvents(tx, guestId);
  }

  private async guestEvents(
    tx: Prisma.TransactionClient,
    guestId: string,
  ): Promise<GuestEventReply[]> {
    return (await listGuestEventInvites(tx, [guestId])).map((row) =>
      this.toEventReply(row),
    );
  }

  private groupEventReplies(
    rows: readonly GuestEventInviteRow[],
  ): Map<string, GuestEventReply[]> {
    const byGuest = new Map<string, GuestEventReply[]>();
    for (const row of rows) {
      const list = byGuest.get(row.guestId) ?? [];
      list.push(this.toEventReply(row));
      byGuest.set(row.guestId, list);
    }
    return byGuest;
  }

  private toEventReply(row: GuestEventInviteRow): GuestEventReply {
    return {
      planEventId: row.planEventId,
      attendanceStatus: row.attendanceStatus,
      companionsCount: row.companionsCount,
      respondedAt: row.respondedAt,
      answeredVersion: row.answeredVersion,
    };
  }

  /** D83: the summary's figures per event, in the plan's order. */
  private async eventCounters(
    tx: Prisma.TransactionClient,
    plan: { id: string; persona: string | null },
    guestIds: readonly string[],
  ): Promise<GuestEventCounters[]> {
    const [events, invites] = await Promise.all([
      this.plans.listPlanEvents(tx, plan.id),
      listGuestEventInvites(tx, guestIds),
    ]);
    const naming = planEventNaming(plan.persona, events);
    return invitableEvents(events).flatMap((event) => {
      const rows = invites.filter((row) => row.planEventId === event.id);
      if (rows.length === 0) return [];
      const count = (status: GuestAttendanceStatus) =>
        rows.filter((row) => row.attendanceStatus === status).length;
      return [
        {
          planEventId: event.id,
          label: planEventLabel(event, naming),
          invited: rows.length,
          confirmed: count(GuestAttendanceStatus.CONFIRMED),
          declined: count(GuestAttendanceStatus.DECLINED),
          pending: count(GuestAttendanceStatus.PENDING),
          companions: rows.reduce((sum, row) => sum + row.companionsCount, 0),
        },
      ];
    });
  }

  private isContributor(context: PlanAccessContext): boolean {
    return !seesWholePlan(context) && Boolean(context.sharedMember);
  }

  private async liveGuestScope(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    actorUserId: string,
  ): Promise<Set<string> | null> {
    if (!this.isContributor(context)) return null;
    if (!this.permissions.canManageGuests(context)) return new Set<string>();
    return new Set(
      await this.contributorScope.qualifyingEntityIdsInTransaction(
        tx,
        context.plan.id,
        actorUserId,
        [ContributionEntityType.GUEST],
        [ContributionAction.CREATED],
      ),
    );
  }

  private async liveGroupScope(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    actorUserId: string,
  ): Promise<Set<string> | null> {
    if (!this.isContributor(context)) return null;
    if (!this.permissions.canManageGuests(context)) return new Set<string>();
    return new Set(
      await this.contributorScope.qualifyingEntityIdsInTransaction(
        tx,
        context.plan.id,
        actorUserId,
        [ContributionEntityType.GUEST_GROUP],
        [ContributionAction.CREATED],
      ),
    );
  }

  private async assertLiveGuestReadable(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    actorUserId: string,
    guest: Guest,
  ): Promise<void> {
    if (!this.isContributor(context)) return;
    if (!this.permissions.canManageGuests(context)) {
      throw new NotFoundException("Guest not found");
    }
    const ids = await this.contributorScope.qualifyingEntityIdsInTransaction(
      tx,
      guest.weddingPlanId,
      actorUserId,
      [ContributionEntityType.GUEST],
      [ContributionAction.CREATED],
    );
    if (!ids.includes(guest.id)) throw new NotFoundException("Guest not found");
  }

  private async assertGuestInMutationScope(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    actorUserId: string,
    guest: Guest,
  ): Promise<void> {
    if (!this.isContributor(context)) return;
    const ids = await this.contributorScope.qualifyingEntityIdsInTransaction(
      tx,
      guest.weddingPlanId,
      actorUserId,
      [ContributionEntityType.GUEST],
      [ContributionAction.CREATED],
    );
    if (!ids.includes(guest.id)) throw new NotFoundException("Guest not found");
  }

  private async assertGroupInMutationScope(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    actorUserId: string,
    group: GuestGroup,
  ): Promise<void> {
    if (!this.isContributor(context)) return;
    const ids = await this.contributorScope.qualifyingEntityIdsInTransaction(
      tx,
      group.weddingPlanId,
      actorUserId,
      [ContributionEntityType.GUEST_GROUP],
      [ContributionAction.CREATED],
    );
    if (!ids.includes(group.id)) {
      throw new NotFoundException("Guest group not found");
    }
  }

  private guestUpdateAction(
    previous: Guest,
    next: Guest,
  ): ContributionAction {
    if (
      previous.status !== next.status ||
      previous.invitationStatus !== next.invitationStatus ||
      previous.attendanceStatus !== next.attendanceStatus
    ) {
      return ContributionAction.STATUS_CHANGED;
    }
    return ContributionAction.UPDATED;
  }

  private async recordGuestContribution(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    guest: Guest,
    action: ContributionAction,
  ): Promise<void> {
    await this.contributionHistory.recordForContextInTransaction(
      tx,
      context,
      this.guestContribution(guest, action),
    );
  }

  private guestContribution(guest: Guest, action: ContributionAction) {
    return {
      section: ContributionSection.GUESTS,
      entityType: ContributionEntityType.GUEST,
      entityId: guest.id,
      action,
      snapshot: buildContributionSnapshot(ContributionEntityType.GUEST, {
        displayName: guest.name,
        side: guest.side,
        invitationStatus: guest.invitationStatus,
        attendanceStatus: guest.attendanceStatus,
      }),
      dedupeKey: `guest:${guest.id}:${action.toLowerCase()}:${guest.updatedAt.toISOString()}`,
      requiredPermission: ContributionPermission.MANAGE_GUESTS,
      occurredAt:
        action === ContributionAction.CREATED
          ? guest.createdAt
          : guest.updatedAt,
    };
  }

  private async recordGuestGroupContribution(
    tx: Prisma.TransactionClient,
    context: PlanAccessContext,
    group: GuestGroup,
    action: ContributionAction,
  ): Promise<void> {
    await this.contributionHistory.recordForContextInTransaction(tx, context, {
      section: ContributionSection.GUESTS,
      entityType: ContributionEntityType.GUEST_GROUP,
      entityId: group.id,
      action,
      snapshot: buildContributionSnapshot(
        ContributionEntityType.GUEST_GROUP,
        { displayName: group.name },
      ),
      dedupeKey: `guest-group:${group.id}:${action.toLowerCase()}:${group.updatedAt.toISOString()}`,
      requiredPermission: ContributionPermission.MANAGE_GUESTS,
      occurredAt:
        action === ContributionAction.CREATED
          ? group.createdAt
          : group.updatedAt,
    });
  }

  private isIncompleteGuest(guest: {
    name: string;
    phone: string | null;
  }): boolean {
    return !guest.name.trim() || !guest.phone;
  }

  private async createGuestInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    dto: CreateGuestDto,
    context: PlanAccessContext,
    actorUserId: string,
  ): Promise<Guest> {
    await this.assertGroupLinkableInTransaction(
      tx,
      dto.groupId,
      weddingPlanId,
      context,
      actorUserId,
    );
    const name = this.requiredName(dto.name, "GUEST_NAME_REQUIRED");
    const normalizedName = this.normalizeGuestName(name);
    const phone = PhoneNormalizer.normalizeOptional(dto.phone);

    await this.assertGuestIsNotDuplicate(tx, {
      weddingPlanId,
      normalizedPhone: phone,
    });

    return createGuest(
      tx,
      this.newGuestValues(weddingPlanId, dto, name, normalizedName, phone),
    );
  }

  private newGuestValues(
    weddingPlanId: string,
    dto: CreateGuestDto,
    name: string,
    normalizedName: string,
    phone: string | null,
  ): NewGuestValues {
    return {
      weddingPlanId,
      groupId: this.optionalId(dto.groupId),
      name,
      normalizedName,
      phone,
      normalizedPhone: phone,
      side: dto.side ?? GuestSide.OTHER,
      status:
        dto.status ??
        this.statusFromAttendance(dto.attendanceStatus) ??
        GuestStatus.INVITED,
      invitationStatus:
        dto.invitationStatus ?? GuestInvitationStatus.NOT_SENT,
      attendanceStatus:
        dto.attendanceStatus ?? this.attendanceFromStatus(dto.status),
      seatsCount: dto.seatsCount ?? 1,
      companionsCount: dto.companionsCount ?? 0,
      notes: this.optionalText(dto.notes),
    };
  }

  /**
   * RA-BE-181: the import's guests. The plan's events are read once, each
   * group is checked once, the phones the plan already holds are read in one
   * query, and the guests and their links to the plan's events are written
   * in one statement each: the number of queries does not grow with the list.
   * Every refusal is the one the guest-by-guest save gave, found before
   * anything is written.
   */
  private async createGuestsInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    items: readonly CreateGuestWithEventsDto[],
    context: PlanAccessContext,
    actorUserId: string,
  ): Promise<Array<{ guest: Guest; events: GuestEventReply[] }>> {
    const planEvents = items.some((item) => item.eventIds !== undefined)
      ? await this.plans.listPlanEvents(tx, weddingPlanId)
      : [];
    const checkedGroups = new Set<string>();
    const prepared = [];
    for (const item of items) {
      const eventIds = item.eventIds
        ? this.pickPlanEventIds(planEvents, item.eventIds)
        : undefined;
      const groupId = this.optionalId(item.groupId);
      if (groupId && !checkedGroups.has(groupId)) {
        await this.assertGroupLinkableInTransaction(
          tx,
          groupId,
          weddingPlanId,
          context,
          actorUserId,
        );
        checkedGroups.add(groupId);
      }
      const name = this.requiredName(item.name, "GUEST_NAME_REQUIRED");
      const phone = PhoneNormalizer.normalizeOptional(item.phone);
      prepared.push({
        eventIds,
        values: {
          id: randomUUID(),
          ...this.newGuestValues(
            weddingPlanId,
            item,
            name,
            this.normalizeGuestName(name),
            phone,
          ),
        },
      });
    }

    const phones = prepared.flatMap(({ values }) =>
      values.normalizedPhone ? [values.normalizedPhone] : [],
    );
    const taken = await findSavedGuestPhones(tx, weddingPlanId, phones);
    for (const phone of phones) {
      // Held by the plan already, or by an earlier guest of this same list.
      if (taken.has(phone)) throw this.duplicateGuestConflict();
      taken.add(phone);
    }

    const guests = await createGuests(
      tx,
      prepared.map(({ values }) => values),
    );
    const byId = new Map(guests.map((guest) => [guest.id, guest]));
    const invites = prepared.flatMap(({ values, eventIds }) =>
      (eventIds ?? []).map((planEventId) => ({ guestId: values.id, planEventId })),
    );
    await createGuestEventInvites(tx, invites);
    const events =
      invites.length > 0
        ? this.groupEventReplies(
            await listGuestEventInvites(
              tx,
              guests.map((guest) => guest.id),
            ),
          )
        : new Map<string, GuestEventReply[]>();
    return prepared.map(({ values }) => ({
      guest: byId.get(values.id)!,
      events: events.get(values.id) ?? [],
    }));
  }

  private async findGuestOrThrow(id: string): Promise<Guest> {
    const guest = await findGuestById(this.prisma, id);
    if (!guest) {
      throw new NotFoundException("Guest not found");
    }
    return guest;
  }

  private async findGroupOrThrow(id: string): Promise<GuestGroup> {
    const group = await findGuestGroupById(this.prisma, id);
    if (!group) {
      throw new NotFoundException("Guest group not found");
    }
    return group;
  }

  private async findGuestInTransactionOrThrow(
    tx: Prisma.TransactionClient,
    id: string,
    weddingPlanId: string,
  ): Promise<Guest> {
    if (!(await lockGuestForUpdate(tx, id, weddingPlanId))) {
      throw new NotFoundException("Guest not found");
    }
    const guest = await findGuestById(tx, id);
    if (!guest) {
      throw new NotFoundException("Guest not found");
    }
    return guest;
  }

  private async findGroupInTransactionOrThrow(
    tx: Prisma.TransactionClient,
    id: string,
    weddingPlanId: string,
  ): Promise<GuestGroup> {
    if (!(await lockGuestGroupForUpdate(tx, id, weddingPlanId))) {
      throw new NotFoundException("Guest group not found");
    }
    const group = await findGuestGroupById(tx, id);
    if (!group) {
      throw new NotFoundException("Guest group not found");
    }
    return group;
  }

  /**
   * D99 (RA-BE-62): a plan holds PLAN_GUESTS_MAX guests. Counted after the
   * plan's lock, in the SERIALIZABLE transaction that adds: two adds at once
   * conflict there, and the one retried counts the other's guests. A 422,
   * not a 409: an older phone reads any 409 on a guest save as «مضاف مسبقًا».
   * The phone stops at the same number with the same words.
   */
  private async assertPlanHoldsMore(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    adding: number,
  ): Promise<void> {
    const count = await countPlanGuests(tx, weddingPlanId);
    if (count + adding <= PLAN_GUESTS_MAX) return;
    throw new UnprocessableEntityException({
      statusCode: 422,
      code: "PLAN_GUESTS_LIMIT",
      message: GUEST_COPY.planFull(PLAN_GUESTS_MAX, count),
    });
  }

  /** RA-BE-82: a name of only spaces is refused in Arabic, with its code. */
  private requiredName(
    value: string,
    code: keyof typeof NAME_REQUIRED,
  ): string {
    const trimmed = value.trim();
    if (!trimmed) {
      throw new BadRequestException({
        statusCode: 400,
        code,
        message: NAME_REQUIRED[code],
      });
    }
    return trimmed;
  }

  private optionalText(value: string | null | undefined): string | null {
    if (value === undefined || value === null) return null;
    const trimmed = value.trim();
    return trimmed || null;
  }

  private optionalId(value: string | null | undefined): string | null {
    return this.optionalText(value);
  }

  private normalizeGuestName(value: string): string {
    return value.trim().replace(/\s+/g, " ");
  }

  private async assertGuestIsNotDuplicate(
    tx: Prisma.TransactionClient,
    {
      weddingPlanId,
      normalizedPhone,
      excludeGuestId,
    }: {
      weddingPlanId: string;
      normalizedPhone: string | null;
      excludeGuestId?: string;
    },
  ): Promise<void> {
    if (!normalizedPhone) return;

    const duplicate = await findDuplicateGuest(
      tx,
      weddingPlanId,
      normalizedPhone,
      excludeGuestId,
    );

    if (duplicate) throw this.duplicateGuestConflict();
  }

  private async assertGroupBelongsToPlan(
    tx: Prisma.TransactionClient,
    groupId: string | null | undefined,
    weddingPlanId: string,
  ): Promise<void> {
    const normalizedId = this.optionalId(groupId);
    if (!normalizedId) return;

    if (!(await lockGuestGroupForShare(tx, normalizedId, weddingPlanId))) {
      // RA-BE-82: in Arabic, with its code (a group removed meanwhile).
      throw new BadRequestException({
        statusCode: 400,
        code: "GUEST_GROUP_NOT_IN_PLAN",
        message: "المجموعة ليست من مجموعات الخطة.",
      });
    }
  }

  private async assertGroupLinkableInTransaction(
    tx: Prisma.TransactionClient,
    groupId: string | null | undefined,
    weddingPlanId: string,
    context: PlanAccessContext,
    actorUserId: string,
  ): Promise<void> {
    const normalizedId = this.optionalId(groupId);
    if (!normalizedId) return;
    await this.assertGroupBelongsToPlan(tx, normalizedId, weddingPlanId);
    if (!this.isContributor(context)) return;

    const groupIds =
      await this.contributorScope.qualifyingEntityIdsInTransaction(
        tx,
        weddingPlanId,
        actorUserId,
        [ContributionEntityType.GUEST_GROUP],
        [ContributionAction.CREATED],
      );
    if (!groupIds.includes(normalizedId)) {
      throw new NotFoundException("Guest group not found");
    }
  }

  private async catchDuplicateGuestConflict<T>(
    promise: Promise<T>,
  ): Promise<T> {
    try {
      return await promise;
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2002"
      ) {
        throw this.duplicateGuestConflict();
      }
      throw error;
    }
  }

  private duplicateGuestConflict(): ConflictException {
    return new ConflictException("هذا الضيف مضاف مسبقًا");
  }

  private async catchDuplicateGroupConflict<T>(
    promise: Promise<T>,
  ): Promise<T> {
    try {
      return await promise;
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === "P2002"
      ) {
        // RA-BE-82: a taken name, said as such (a bare 409 reads «refresh»).
        throw duplicateValueConflict("توجد في الخطة مجموعة بالاسم نفسه.");
      }
      throw error;
    }
  }

  private validSeatsCount(value: number): number {
    if (!Number.isInteger(value) || value < 1 || value > 20) {
      throw new BadRequestException(
        "seatsCount must be an integer between 1 and 20",
      );
    }
    return value;
  }

  private validCompanionsCount(value: number): number {
    if (!Number.isInteger(value) || value < 0 || value > 20) {
      throw new BadRequestException(
        "companionsCount must be an integer between 0 and 20",
      );
    }
    return value;
  }

  private attendanceFromStatus(
    status: GuestStatus | undefined,
  ): GuestAttendanceStatus {
    return attendanceFromStatus(status);
  }

  private statusFromAttendance(
    status: GuestAttendanceStatus | undefined,
  ): GuestStatus | null {
    return statusFromAttendance(status);
  }

  /**
   * [editable]: the reader may change this guest (D80): the owner, a whole
   * plan partner with the guests right, or the helper who added it. Only
   * they read its phone and notes; everyone else gets the name and reply.
   */
  private toResponse(
    guest: Guest,
    editable = true,
    events: GuestEventReply[] = [],
    record: GuestSendRecord = { told: [], lastSend: null },
  ): GuestResponse {
    return {
      id: guest.id,
      weddingPlanId: guest.weddingPlanId,
      groupId: guest.groupId,
      name: guest.name,
      // Phone is PII: it stays with the owner and with whoever added the
      // guest (D80). Every other reader sees the guest without the number.
      phone: editable ? guest.phone : null,
      side: guest.side,
      status: guest.status,
      invitationStatus: guest.invitationStatus,
      attendanceStatus: guest.attendanceStatus,
      seatsCount: guest.seatsCount,
      companionsCount: guest.companionsCount,
      notes: editable ? guest.notes : null,
      createdAt: guest.createdAt,
      updatedAt: guest.updatedAt,
      editable,
      events,
      weddingAnsweredVersion: guest.weddingAnsweredVersion,
      linkOpenedAt: guest.linkOpenedAt,
      told: record.told,
      lastSend: record.lastSend,
    };
  }

  /**
   * D116: per guest, what they were told of each occasion and their last
   * send, read from the send record (only sends said sent are told).
   */
  private async sendRecords(
    tx: Prisma.TransactionClient,
    guestIds: readonly string[],
  ): Promise<Map<string, GuestSendRecord>> {
    const rows = await listGuestInvitationSends(tx, guestIds);
    const byGuest = new Map<string, typeof rows>();
    for (const row of rows) {
      const list = byGuest.get(row.guestId) ?? [];
      list.push(row);
      byGuest.set(row.guestId, list);
    }
    const records = new Map<string, GuestSendRecord>();
    for (const [guestId, list] of byGuest) {
      const told = toldOccasions(sentInvitations(list));
      const last = list[list.length - 1];
      records.set(guestId, {
        told: [...told.entries()].map(([planEventId, entry]) => ({
          planEventId,
          version: entry.version,
          at: entry.at,
          remindedAt: entry.remindedAt,
        })),
        lastSend: last
          ? {
              id: last.id,
              kind: last.kind,
              planEventId: last.planEventId,
              status: last.status,
              createdAt: last.createdAt,
            }
          : null,
      });
    }
    return records;
  }

  private toGroupResponse(
    group: GuestGroup,
    editable = true,
  ): GuestGroupResponse {
    return {
      id: group.id,
      weddingPlanId: group.weddingPlanId,
      name: group.name,
      notes: editable ? group.notes : null,
      sortOrder: group.sortOrder,
      createdAt: group.createdAt,
      updatedAt: group.updatedAt,
      editable,
    };
  }

  private emptySideCounts(): Record<GuestSide, number> {
    return {
      [GuestSide.GROOM]: 0,
      [GuestSide.BRIDE]: 0,
      [GuestSide.FAMILY]: 0,
      [GuestSide.FRIEND]: 0,
      [GuestSide.OTHER]: 0,
    };
  }

  private emptyInvitationStatusCounts(): Record<GuestInvitationStatus, number> {
    return {
      [GuestInvitationStatus.NOT_SENT]: 0,
      [GuestInvitationStatus.SENT]: 0,
      [GuestInvitationStatus.DELIVERED]: 0,
    };
  }

  private emptyAttendanceStatusCounts(): Record<GuestAttendanceStatus, number> {
    return {
      [GuestAttendanceStatus.PENDING]: 0,
      [GuestAttendanceStatus.CONFIRMED]: 0,
      [GuestAttendanceStatus.DECLINED]: 0,
    };
  }
}
