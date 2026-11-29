import type {
  Prisma,
  WeddingTask,
  WeddingTaskPriority,
  WeddingTaskStatus,
} from '@prisma/client';

export const TASKS_PORT = Symbol('TASKS_PORT');

export interface ImportedTaskInput {
  title: string;
  description: string | null;
  dueDate: Date | null;
  taskCategory: string | null;
  reminderAt: Date | null;
  status: WeddingTaskStatus;
  priority: WeddingTaskPriority;
  /** RA-MO-56: who the task is on, named by hand on the phone. */
  responsibleName: string | null;
  responsiblePhone: string | null;
  responsibleSource: string | null;
}

// Tasks owns `WeddingTask` and `WeddingTaskChecklistItem`. Planning's local
// plan import creates the imported tasks through this port inside its
// transaction and reports their count.
/** The task rows a reminder scan walks: due at or before `dueBefore`, not done, not cancelled. */
export interface DueTaskQuery {
  weddingPlanIds: readonly string[];
  dueBefore: Date;
  /** Narrows to these tasks (the re-read under the row locks). */
  taskIds?: readonly string[];
  /**
   * G36: also the open tasks whose own «ذكّرني» time fell in this window,
   * whatever their due date.
   */
  reminderWindow?: { from: Date; to: Date };
}

/**
 * Which of a plan's tasks a reader sees: all (owner or partner), none
 * (revoked), or the contributor's own work. Never another account's private
 * task (V1 checklist 4.10).
 */
export type TaskReadScope =
  | { kind: 'all'; readerUserId: string }
  | { kind: 'none' }
  | { kind: 'contributor'; assigneeUserId: string; taskIds: readonly string[] };

export interface PlanTaskDashboard {
  /**
   * The open tasks the home may act on (REFINEMENT_SPEC 2.1): due today,
   * then late since `lateFrom`, the nearest day first, at most three. A
   * task late before `lateFrom` stays in the counts only.
   */
  actionableTasks: WeddingTask[];
  /** The nearest open task due after today (the home's «المهمة القادمة»). */
  upcomingTask: WeddingTask | null;
  /** The nearest open task by its day, whatever the day (the summary's `nextTask`). */
  nextTask: WeddingTask | null;
  totalTasks: number;
  completedTasks: number;
  openTasks: number;
  overdueTasks: number;
  todayTasks: number;
}

/**
 * A task as every plan member reads it (D52): what it is, where it stands,
 * when it is due and who does it. Never its description (it may carry an
 * amount), its checklist or the responsible person's phone.
 */
export type ReadableTask = Pick<
  WeddingTask,
  'id' | 'title' | 'status' | 'dueDate' | 'assigneeUserId' | 'responsibleName'
>;

/** R4: what a task waits on: a money item, or one payment. */
export type TaskLink = { budgetCategoryId: string } | { scheduleId: string };

export interface TasksPort {
  /**
   * R4: the link settled (the item booked, the payment paid): its open tasks
   * close. Unsettled: the tasks it closed reopen, never one closed by hand.
   */
  syncLinkedTasks(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    link: TaskLink,
    settled: boolean,
    at?: Date,
  ): Promise<void>;
  /** R4: the item or the payment is gone: its tasks stay, without the link. */
  unlinkTasks(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    link: TaskLink,
  ): Promise<void>;
  /** D52: the plan's tasks every member reads (not cancelled, never another account's private task), in due order. */
  listReadableTasks(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    readerUserId: string,
  ): Promise<ReadableTask[]>;
  /** The plan's open tasks the reader sees, in due order, at most `take` (the home dashboard). */
  listUpcomingTasks(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    take: number,
    readerUserId: string,
  ): Promise<WeddingTask[]>;
  /** The plan dashboard's task counters, the tasks it acts on and its next tasks, inside the reader's scope. */
  getPlanTaskDashboard(
    client: Prisma.TransactionClient,
    input: {
      weddingPlanId: string;
      scope: TaskReadScope;
      today: Date;
      endOfToday: Date;
      /** The oldest due day a late task may have and still be acted on. */
      lateFrom: Date;
    },
  ): Promise<PlanTaskDashboard>;
  /** The plan's dated open tasks in due order, inside the reader's scope (the timeline). */
  listDatedOpenTasks(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    scope: TaskReadScope,
  ): Promise<WeddingTask[]>;
  /** The tasks assigned to the user in the given plans. */
  listAssignedTasks(
    client: Prisma.TransactionClient,
    userId: string,
    weddingPlanIds: readonly string[],
  ): Promise<Array<Pick<WeddingTask, 'id' | 'weddingPlanId'>>>;
  listDueTasks(
    client: Prisma.TransactionClient,
    query: DueTaskQuery,
  ): Promise<WeddingTask[]>;
  /**
   * CODE-01: the plans with an open task whose own «ذكّرني» time fell in
   * [window], in id order; the five-minute scan locks only these.
   */
  listPlanIdsWithReminderTimeIn(
    client: Prisma.TransactionClient,
    window: { from: Date; to: Date },
  ): Promise<string[]>;
  /** Locks the task row (of that plan) for share and returns it. */
  lockTaskForShareInTransaction(
    tx: Prisma.TransactionClient,
    taskId: string,
    weddingPlanId: string,
  ): Promise<WeddingTask | null>;
  /** Locks the task rows for share in id order. */
  lockTaskRowsForShareInTransaction(
    tx: Prisma.TransactionClient,
    taskIds: readonly string[],
  ): Promise<void>;
  /** Whether the plan's task is assigned to the user or is one of the given tasks. */
  isTaskVisibleToContributor(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
    taskId: string,
    userId: string,
    contributedTaskIds: readonly string[],
  ): Promise<boolean>;
  createImportedTasksInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    tasks: readonly ImportedTaskInput[],
  ): Promise<void>;
  /**
   * RA-BE-116: the wedding moved by [days]; its open dated tasks (and their
   * reminders) move with it, in the save that moved it. Returns how many
   * the reader may see moved. RA-BE-182: only those due from [startOfToday]
   * on, and none moved before it.
   */
  shiftOpenTaskDatesInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanId: string,
    days: number,
    readerUserId: string,
    startOfToday: Date,
  ): Promise<number>;
  countPlanTasks(
    client: Prisma.TransactionClient,
    weddingPlanId: string,
  ): Promise<number>;
  /** Account erasure: deletes the plans' tasks (checklist items cascade). */
  deletePlanTasksInTransaction(
    tx: Prisma.TransactionClient,
    weddingPlanIds: readonly string[],
  ): Promise<void>;
  /** Account erasure (V1 checklist 4.10): the account's private tasks in other plans go with it (checklist items cascade). */
  deletePrivateTasksInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
  ): Promise<void>;
  /**
   * Clears the user from the tasks assigned to them. Without a scope (the
   * retained administrator identity) every task lets go of them. With a plan
   * (J2-08: they left the plan, were removed from it, or lost task
   * management in it) only that plan's open tasks do; a finished or
   * cancelled task keeps who did it.
   */
  unassignUserTasksInTransaction(
    tx: Prisma.TransactionClient,
    userId: string,
    scope?: { weddingPlanId: string },
  ): Promise<void>;
}
