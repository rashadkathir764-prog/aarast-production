/**
 * A money rule a request would break: `invalid` input, or a `conflict` with
 * the ledger's current state. The domain only names the violation; the
 * application maps it to its transport error. `message` is the rule in
 * English for logs and tests; `code` and `userMessage` are what the person
 * reads (G22): a stable code and the reason in the app's Arabic.
 */
export interface FinanceViolation {
  readonly kind: 'invalid' | 'conflict';
  readonly message: string;
  readonly code: string;
  readonly userMessage: string;
}

interface Wording {
  code: string;
  ar: string;
}

/** A date paid, or covered by what was paid on its agreement (D174). */
const SCHEDULE_PAID_AR = 'الموعد مدفوع من قبل.';

const WORDING: Readonly<Record<string, Wording>> = {
  'initialPaymentAmount cannot exceed totalAmount': {
    code: 'FINANCE_INITIAL_PAYMENT_EXCEEDS_TOTAL',
    ar: 'الدفعة الأولى أكبر من مبلغ الاتفاق.',
  },
  'totalAmount cannot be less than paidAmount': {
    code: 'FINANCE_TOTAL_BELOW_PAID',
    ar: 'لا يكون مبلغ الاتفاق أقل مما دُفع منه.',
  },
  'Payment amount cannot exceed the remaining cost': {
    code: 'FINANCE_PAYMENT_EXCEEDS_REMAINING',
    ar: 'الدفعة أكبر من الباقي على الاتفاق.',
  },
  'An expense is paid in full when it is recorded': {
    code: 'FINANCE_EXPENSE_PAID_IN_FULL',
    ar: 'يُسجَّل المصروف مدفوعًا كاملًا. وإن بقي عليه شيء فمكانه اتفاق.',
  },
  'An expense is its payment: correct the payment instead': {
    code: 'FINANCE_EXPENSE_AMOUNT_LOCKED',
    ar: 'مبلغ المصروف هو ما دُفع. وإن كان فيه خطأ فيُتراجع عن دفعته ويُسجَّل من جديد.',
  },
  'The reminder day must be between today and the due day': {
    code: 'FINANCE_REMINDER_DAY_OUT_OF_RANGE',
    ar: 'يوم التذكير يكون من اليوم حتى يوم الموعد.',
  },
  'Cancelled costs cannot receive payments': {
    code: 'FINANCE_COST_CANCELLED',
    ar: 'الاتفاق ملغى، فلا يُسجَّل عليه دفع.',
  },
  'Cost is already fully paid': {
    code: 'FINANCE_COST_FULLY_PAID',
    ar: 'الاتفاق مدفوع كاملًا.',
  },
  'A reversal entry cannot be reversed': {
    code: 'FINANCE_REVERSAL_NOT_REVERSIBLE',
    ar: 'هذا تراجع عن دفعة، ولا يمكن التراجع عنه.',
  },
  'Payment has already been reversed': {
    code: 'FINANCE_PAYMENT_ALREADY_REVERSED',
    ar: 'الدفعة متراجع عنها من قبل.',
  },
  'Payment ledger is inconsistent': {
    code: 'FINANCE_LEDGER_INCONSISTENT',
    ar: 'سجل الدفعات لا يسمح بهذا التراجع. تحديث الصفحة يعرض آخر حال.',
  },
  'A cost with payment history cannot be deleted': {
    code: 'FINANCE_COST_HAS_PAYMENTS',
    ar: 'على الاتفاق دفعات، فلا يُحذف. يمكن إلغاؤه بعد التراجع عن دفعاته.',
  },
  'Reverse the active payments before cancelling this cost': {
    code: 'FINANCE_COST_CANCEL_NEEDS_REVERSAL',
    ar: 'يلزم التراجع عن دفعات الاتفاق أولًا، ثم إلغاؤه.',
  },
  'The mahr must be greater than zero': {
    code: 'FINANCE_MAHR_NOT_POSITIVE',
    ar: 'المهر يجب أن يكون أكبر من صفر.',
  },
  'The handed-over part cannot be negative': {
    code: 'FINANCE_MAHR_SETTLED_NEGATIVE',
    ar: 'المسلَّم من المهر لا يكون بالسالب.',
  },
  'The handed-over part cannot exceed the mahr': {
    code: 'FINANCE_MAHR_SETTLED_EXCEEDS',
    ar: 'المسلَّم أكبر من المهر.',
  },
  'An agreement cannot move between the mahr and the wedding items': {
    code: 'FINANCE_MAHR_ITEM_MOVE',
    ar: 'لا ينتقل اتفاق بين المهر وبنود العرس. يُسجَّل من جديد في البند الصحيح.',
  },
  "The mahr is money coming in only on the bride's plan": {
    code: 'FINANCE_MAHR_FUNDING_BRIDE_ONLY',
    ar: 'المهر مالًا يصل يكون في خطة العروس فقط.',
  },
  'A funding source cannot change to or from the mahr': {
    code: 'FINANCE_MAHR_FUNDING_KIND',
    ar: 'لا يتحول مصدر مال إلى مهر، ولا مهر إلى مصدر مال.',
  },
  'Repayments can only be added to a loan': {
    code: 'FINANCE_REPAYMENT_LOAN_ONLY',
    ar: 'السداد يكون للسُّلفة فقط.',
  },
  'Repayments cannot exceed the loan amount': {
    code: 'FINANCE_REPAYMENTS_EXCEED_LOAN',
    ar: 'مجموع السداد أكبر من مبلغ السُّلفة.',
  },
  'A loan with repayments cannot change its kind': {
    code: 'FINANCE_LOAN_KIND_LOCKED',
    ar: 'على السُّلفة سداد، فلا يتغير نوعها.',
  },
  'amount cannot be less than the scheduled repayments': {
    code: 'FINANCE_LOAN_BELOW_REPAYMENTS',
    ar: 'مبلغ السُّلفة أقل من السداد المسجّل عليها.',
  },
  'A paid repayment cannot be edited; mark it unpaid first': {
    code: 'FINANCE_REPAYMENT_PAID_LOCKED',
    ar: 'الدفعة مسدّدة. تُعاد «غير مدفوعة» أولًا ثم تُعدَّل.',
  },
  'A paid repayment cannot be deleted; mark it unpaid first': {
    code: 'FINANCE_REPAYMENT_PAID_LOCKED',
    ar: 'الدفعة مسدّدة. تُعاد «غير مدفوعة» أولًا ثم تُحذف.',
  },
  'A paid repayment cannot be cancelled; mark it unpaid first': {
    code: 'FINANCE_REPAYMENT_PAID_LOCKED',
    ar: 'الدفعة مسدّدة. تُعاد «غير مدفوعة» أولًا ثم تُلغى.',
  },
  'A cancelled repayment cannot be paid': {
    code: 'FINANCE_REPAYMENT_CANCELLED',
    ar: 'الدفعة ملغاة، فلا تُسجَّل مدفوعة.',
  },
  // D112 (Q-2).
  'A loan that has not arrived cannot be repaid': {
    code: 'FINANCE_LOAN_NOT_RECEIVED',
    ar: 'لم تصل السُّلفة بعد، فلا يُسجَّل لها سداد. تُعلَّم «وصلت» أولًا.',
  },
  'A loan with paid repayments cannot go back to promised': {
    code: 'FINANCE_LOAN_HAS_PAID_REPAYMENTS',
    ar: 'للسُّلفة سداد مدفوع، فلا تعود «موعودة». يُعاد السداد «غير مدفوع» أولًا.',
  },
  'A funding source with paid repayments cannot be deleted': {
    code: 'FINANCE_FUNDING_HAS_PAID_REPAYMENTS',
    ar: 'على السُّلفة سداد مدفوع، فلا تُحذف. تُعاد الدفعات «غير مدفوعة» أولًا.',
  },
  'Payment schedule amount cannot exceed the remaining cost': {
    code: 'FINANCE_SCHEDULE_EXCEEDS_REMAINING',
    ar: 'مبلغ الموعد أكبر من الباقي على الاتفاق.',
  },
  'Scheduled payment exceeds the remaining cost': {
    code: 'FINANCE_SCHEDULE_EXCEEDS_REMAINING',
    ar: 'الدفعة المجدولة أكبر من الباقي على الاتفاق.',
  },
  'Category allocations cannot exceed the general budget': {
    code: 'FINANCE_ALLOCATIONS_EXCEED_BUDGET',
    ar: 'مجموع المخصص للبنود أكبر من الميزانية العامة.',
  },
  // D114.
  'Category allocations cannot exceed what the budget leaves after the mahr': {
    code: 'FINANCE_ALLOCATIONS_EXCEED_BUDGET_AFTER_MAHR',
    ar: 'المهر داخل الميزانية، ومجموع المخصص للبنود أكبر مما يبقى منها بعده.',
  },
  'Only the plan that pays the mahr can count it in its budget': {
    code: 'FINANCE_MAHR_BUDGET_PAYER_ONLY',
    ar: 'يدخل المهر في الميزانية في خطة العريس فقط، لأنه هو الذي يدفعه.',
  },
  'Set the general budget before allocating money to categories': {
    code: 'FINANCE_BUDGET_REQUIRED',
    ar: 'تُحدَّد الميزانية العامة أولًا، ثم تُوزَّع على البنود.',
  },
  'Cancelled costs cannot be edited': {
    code: 'FINANCE_COST_CANCELLED',
    ar: 'الاتفاق ملغى، فلا يُعدَّل.',
  },
  'Only pending payment schedules can be edited': {
    code: 'FINANCE_SCHEDULE_NOT_PENDING',
    ar: 'الموعد مدفوع أو ملغى، فلا يُعدَّل.',
  },
  'The amount of a payment schedule with ledger history cannot be changed': {
    code: 'FINANCE_SCHEDULE_HAS_PAYMENTS',
    ar: 'على الموعد دفعة مسجّلة، فلا يتغير مبلغه.',
  },
  'Only pending payment schedules can be deleted': {
    code: 'FINANCE_SCHEDULE_NOT_PENDING',
    ar: 'الموعد مدفوع أو ملغى، فلا يُحذف.',
  },
  'A payment schedule with ledger history cannot be deleted': {
    code: 'FINANCE_SCHEDULE_HAS_PAYMENTS',
    ar: 'على الموعد دفعة مسجّلة، فلا يُحذف.',
  },
  'Reverse the payment before cancelling this payment schedule': {
    code: 'FINANCE_SCHEDULE_CANCEL_NEEDS_REVERSAL',
    ar: 'يلزم التراجع عن دفعة الموعد أولًا، ثم إلغاؤه.',
  },
  'Cancelled payment schedules cannot be paid': {
    code: 'FINANCE_SCHEDULE_NOT_PENDING',
    ar: 'الموعد مدفوع أو ملغى من قبل.',
  },
  'Payment schedule already has an active payment': {
    code: 'FINANCE_SCHEDULE_ALREADY_PAID',
    ar: SCHEDULE_PAID_AR,
  },
  // D174, D171: what was paid on the agreement settles its earliest dates;
  // to the person the date is paid. Its own code tells the two apart.
  'The payment date is already covered by what was paid on the agreement': {
    code: 'FINANCE_SCHEDULE_COVERED',
    ar: SCHEDULE_PAID_AR,
  },
  'Currency cannot be changed after the first cost is created': {
    code: 'FINANCE_CURRENCY_LOCKED',
    // RA-BE-23: any money recorded fixes it (an agreement or a source).
    ar: 'لا تتغير عملة الخطة بعد أن يُسجَّل فيها مال.',
  },
  'Category names must be unique in the plan': {
    code: 'FINANCE_CATEGORY_NAME_TAKEN',
    ar: 'يوجد في الخطة بند بالاسم نفسه.',
  },
  'A category still has dependent records': {
    code: 'FINANCE_CATEGORY_IN_USE',
    ar: 'على البند اتفاقات، فلا يُحذف.',
  },
  // D171, D174-2 (MODEL R6). The domain is pure (it imports nothing), so its
  // refusals keep their words here; the mahr's other words moved to
  // shared-kernel/copy/money-rules.ar.ts, so the Arabic left in the code
  // still goes down.
  'The deferred part must be greater than zero': {
    code: 'FINANCE_MAHR_DEFERRED_NOT_POSITIVE',
    ar: 'مؤخّر المهر يكون أكبر من صفر.',
  },
  'The deferred part cannot exceed what is left of the mahr': {
    code: 'FINANCE_MAHR_DEFERRED_EXCEEDS_REST',
    ar: 'مؤخّر المهر لا يزيد على ما بقي من المهر بعد المسلَّم منه.',
  },
  // MONEY-09: a payment is not dated after today (one day of margin for the
  // phone's clock and time zone, in Sana'a time).
  'A payment cannot be dated after today': {
    code: 'FINANCE_PAYMENT_DATE_FUTURE',
    ar: 'تاريخ الدفعة بعد اليوم.',
  },
  // D174-6 (MODEL R8).
  'Only a payment someone else made for the owner can be his received money': {
    code: 'FINANCE_SAME_MONEY_OWNER_PAYMENT',
    ar: 'يُسأل «نفس المال؟» عن دفعة دفعها غير صاحب الخطة عنه، لا عن دفعة من ماله.',
  },
  'The same money needs the received money it came from': {
    code: 'FINANCE_SAME_MONEY_SOURCE_REQUIRED',
    ar: 'يلزم اختيار المال الواصل الذي دُفعت منه هذه الدفعة.',
  },
  'The same money is received family support or a gift of this plan': {
    code: 'FINANCE_SAME_MONEY_SOURCE_KIND',
    ar: 'المال المختار يكون دعمًا من الأهل أو رفدًا واصلًا، في الخطة نفسها.',
  },
};

const POSITIVE = / must be greater than zero$/;
const OMITTED = /^Category ".*" has costs and cannot be omitted$/;

function word(message: string): Wording {
  const known = WORDING[message];
  if (known) return known;
  if (POSITIVE.test(message)) {
    return { code: 'FINANCE_AMOUNT_NOT_POSITIVE', ar: 'المبلغ يجب أن يكون أكبر من صفر.' };
  }
  if (OMITTED.test(message)) {
    return { code: 'FINANCE_CATEGORY_IN_USE', ar: 'على البند اتفاقات، فلا يُحذف.' };
  }
  return { code: 'FINANCE_RULE', ar: 'لم يُحفظ: المبلغ أو الحالة لا تسمح بهذا.' };
}

function violation(kind: FinanceViolation['kind'], message: string): FinanceViolation {
  const wording = word(message);
  return { kind, message, code: wording.code, userMessage: wording.ar };
}

export function invalid(message: string): FinanceViolation {
  return violation('invalid', message);
}

export function conflict(message: string): FinanceViolation {
  return violation('conflict', message);
}
