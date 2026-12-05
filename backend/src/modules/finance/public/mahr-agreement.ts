import { BadRequestException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { optionalMoneyAmount, requiredMoneyAmount } from '../../../shared-kernel/money/money';
import type { MahrAgreementInput, MahrAgreementRequest } from './finance.port';

/**
 * Reads a06's answer: the mahr and the handed-over part as money, the rest's
 * day as a date, and (D171) the deferred part as money with its optional
 * day. The amounts' rules (above zero, within the mahr) are the finance
 * policy's, checked when it is recorded.
 */
export function parseMahrAgreement(request: MahrAgreementRequest): MahrAgreementInput {
  const total = new Prisma.Decimal(requiredMoneyAmount(request.total, 'mahr.total'));
  const settledRaw = optionalMoneyAmount(request.settled, 'mahr.settled');
  const settled = new Prisma.Decimal(settledRaw ?? 0);
  const remainingDueAt = optionalDay(request.remainingDueDate, 'mahr.remainingDueDate');
  const deferred = request.deferred
    ? {
        amount: new Prisma.Decimal(
          requiredMoneyAmount(request.deferred.amount, 'mahr.deferred.amount'),
        ),
        dueAt: optionalDay(request.deferred.dueDate, 'mahr.deferred.dueDate'),
      }
    : null;
  return { total, settled, remainingDueAt, deferred };
}

function optionalDay(value: string | null | undefined, field: string): Date | null {
  if (!value) return null;
  const day = new Date(value);
  if (Number.isNaN(day.getTime())) {
    throw new BadRequestException(`${field} must be a date`);
  }
  return day;
}
