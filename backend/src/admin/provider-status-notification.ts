import { NotificationType, ProviderStatus } from '@prisma/client';

/** Adds the team's note to the standard sentence, never instead of it (D54). */
export function withTeamNote(sentence: string, note: string | null | undefined): string {
  const trimmed = note?.trim();
  return trimmed ? `${sentence}\nملاحظة الفريق: ${trimmed}` : sentence;
}

/**
 * What a provider reads when the team moves his profile (B-19: each status
 * its own type; B-38: the words say what is true, «مزود» and no «بوابة»).
 * The portal opens on the screen of his status, so each opens the portal.
 */
export function switchProviderStatusNotification(
  businessName: string,
  status: ProviderStatus,
  reviewNote: string | null,
): { type: NotificationType; title: string; body: string } {
  const profile = businessName.trim() ? `ملف ${businessName.trim()}` : 'ملفك';
  switch (status) {
    case ProviderStatus.ACTIVE:
      return {
        type: NotificationType.PROVIDER_APPROVED,
        title: 'اعتمدنا ملفك',
        body: withTeamNote(
          `صار ${profile} ظاهرًا للعرسان، ويمكنك استقبال طلباتهم.`,
          reviewNote,
        ),
      };
    case ProviderStatus.NEEDS_CHANGES:
      return {
        type: NotificationType.PROVIDER_NEEDS_CHANGES,
        title: 'ملفك يحتاج تعديلًا',
        body: withTeamNote(
          `عدّل ${profile} وفق ملاحظات فريق اعّرست، ثم أرسل التعديل.`,
          reviewNote,
        ),
      };
    case ProviderStatus.REJECTED:
      return {
        type: NotificationType.PROVIDER_REJECTED,
        title: 'لم نعتمد ملفك',
        body: withTeamNote(
          `عدّل ${profile} وقدّمه من جديد من حسابك.`,
          reviewNote,
        ),
      };
    case ProviderStatus.SUSPENDED:
      return {
        type: NotificationType.PROVIDER_SUSPENDED,
        title: 'أوقفنا ملفك',
        body: withTeamNote(
          `لا يظهر ${profile} للعرسان ولا يستقبل طلبات، ولا تُلغى الحجوزات المؤكدة. إن كان عندك سؤال فتواصل مع فريق اعّرست.`,
          reviewNote,
        ),
      };
    case ProviderStatus.PENDING:
      return {
        type: NotificationType.PROVIDER_IN_REVIEW,
        title: 'ملفك تحت المراجعة',
        body: `نراجع ${profile} ونبلغك هنا.`,
      };
  }
}
