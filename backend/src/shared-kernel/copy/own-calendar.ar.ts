/**
 * D129 (docs/project/LANGUAGE.md), D189: the refusals of the provider's own
 * calendar (the bookings he took outside Aarast, their payments and his
 * receipts), in the voice providers are spoken to in (D55, D70).
 */
export const OWN_CALENDAR_COPY = {
  bookingNotFound: 'الحجز غير موجود.',
  paymentNotFound: 'الدفعة غير موجودة.',
  clientNameRequired: 'اكتب اسم العميل.',
  paidOverPrice: 'المستلم أكثر من السعر المتفق عليه.',
  nextDueOverRemaining: 'الدفعة القادمة أكثر من الباقي على الحجز.',
  dayClosed: 'أغلقت هذا اليوم في تقويمك.',
  dayFull: 'هذا اليوم ممتلئ بحجوزاتك.',
  // D189 (owner, 2026-12-08): he works in two periods, morning and evening.
  periodFull: 'هذه الفترة ممتلئة بحجوزاتك.',
  periodRequired: 'اختر الفترة: صباحية أو ليلية.',
  numberingStarted: 'بدأ ترقيم السندات، فلا يتغير أول رقم.',
  paidInFuture: 'تاريخ الدفعة لم يأتِ بعد، اكتب يوم استلامها.',
  currencyLocked: 'على الحجز دفعات مسجلة، فلا تتغير عملته.',
} as const;
