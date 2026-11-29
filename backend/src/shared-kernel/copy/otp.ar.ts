/**
 * D129 (docs/project/LANGUAGE.md): what the code limits say when they are
 * reached. A refusal does not know its reader (who asks for a code has not
 * said yet whether they are the groom or the bride), so it gives no command
 * in either gender.
 */
export const OTP_COPY = {
  /** SEC-01: the administration's own day of sign-in codes ran out. */
  adminSignInDayReached: 'نفدت رموز دخول الإدارة لهذا اليوم.',
} as const;
