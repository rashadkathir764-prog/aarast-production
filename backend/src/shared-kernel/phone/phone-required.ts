import { ConflictException } from '@nestjs/common';
import { SIGN_IN_COPY } from '../copy/sign-in.ar';

/**
 * D139 (4): a step that needs a verified number on the account (accepting a
 * plan's invitation, asking a provider for an offer) refuses an account
 * that has none with this one code. The phone links the number
 * (`POST /api/v1/auth/methods/phone/code`, then `/verify`) and repeats the
 * same step. The refusal of the step itself said nothing true («the invite
 * is not found»), or let a request go out with no number to reach.
 */
export const PHONE_REQUIRED = 'PHONE_REQUIRED';

export function phoneRequiredError(step: keyof typeof SIGN_IN_COPY.phoneRequired): ConflictException {
  return new ConflictException({
    statusCode: 409,
    code: PHONE_REQUIRED,
    message: SIGN_IN_COPY.phoneRequired[step],
  });
}
