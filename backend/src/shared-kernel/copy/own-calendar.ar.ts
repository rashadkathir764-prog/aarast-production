/**
 * D129 (docs/project/LANGUAGE.md), D189: the refusals of the provider's own
 * calendar (the bookings he took outside Aarast, their payments and his
 * receipts), in the voice providers are spoken to in (D55, D70).
 */
export const OWN_CALENDAR_COPY = {
  bookingNotFound: 'الحجز غير موجود.',
  paymentNotFound: 'الدفعة غير موجودة.',
  dayInPast: 'اليوم مضى، اختر يومًا من اليوم فما بعده.',
  clientNameRequired: 'اكتب اسم العميل.',
  paidOverPrice: 'المستلم أكثر من السعر المتفق عليه.',
  dayClosed: 'أغلقت هذا اليوم في تقويمك.',
  dayFull: 'هذا اليوم ممتلئ بحجوزاتك.',
  numberingStarted: 'بدأ ترقيم السندات، فلا يتغير أول رقم.',
  paidInFuture: 'تاريخ الدفعة لم يأتِ بعد، اكتب يوم استلامها.',
} as const;
