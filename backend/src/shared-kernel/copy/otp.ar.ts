/**
 * D129 (docs/project/LANGUAGE.md): what the code limits say when they are
 * reached. A refusal does not know its reader (who asks for a code has not
 * said yet whether they are the groom or the bride), so it gives no command
 * in either gender.
 */
export const OTP_COPY = {
  /** SEC-01: the administration's own day of sign-in codes ran out. */
  adminSignInDayReached: 'نفدت رموز دخول الإدارة لهذا اليوم.',
  /**
   * D160 step 2: the WhatsApp channel is down on our side and no code was
   * sent. The same words for every number, so it says nothing of accounts;
   * nothing was spent, so asking again soon is fine. One idea per sentence.
   * It promises nothing about a code received earlier: that one is kept
   * only while it lives and when the bookkeeping succeeds.
   */
  channelUnavailable:
    'لم يُرسل الرمز. رسائل واتساب متوقفة عندنا الآن. يمكن طلبه بعد قليل.',
} as const;
