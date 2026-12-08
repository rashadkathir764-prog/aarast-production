import {
  IsIn,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
  ValidateIf,
} from 'class-validator';
import { SUPPORTED_CURRENCIES, SupportedCurrency } from '../../shared-kernel/money/currency';
import { MaxCharacters } from '../../shared-kernel/text/text-length';
import {
  OWN_BOOKING_MAX_AMOUNT,
  OWN_BOOKING_OCCASIONS,
  OWN_BOOKING_PERIODS,
  OWN_BOOKING_PHONE_PATTERN,
  OWN_BOOKING_TIME_PATTERN,
  RECEIPT_NO_MAX,
} from '../provider-own-booking-policy';

// D189: what the provider writes in his own calendar. Amounts are whole
// rials (Q-25), as plain numbers; a field sent as null clears it on a change.

const DAY = /^\d{4}-\d{2}-\d{2}$/;
const presentOrAbsent = (_: object, value: unknown) => value !== undefined;
type SupportedCurrencyCode = (typeof SUPPORTED_CURRENCIES)[number];

/** A booking he took outside Aarast; a deposit records its first payment. */
export class CreateOwnBookingDto {
  @IsString()
  @Matches(DAY)
  eventDate!: string;

  @IsOptional()
  @IsIn(OWN_BOOKING_PERIODS)
  period?: (typeof OWN_BOOKING_PERIODS)[number] | null;

  @IsOptional()
  @IsString()
  @Matches(OWN_BOOKING_TIME_PATTERN)
  startTime?: string | null;

  @ValidateIf(presentOrAbsent)
  @IsIn(OWN_BOOKING_OCCASIONS)
  occasion?: (typeof OWN_BOOKING_OCCASIONS)[number];

  @IsString()
  @IsNotEmpty()
  @MaxCharacters(80)
  clientName!: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  @Matches(OWN_BOOKING_PHONE_PATTERN)
  clientPhone?: string | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(OWN_BOOKING_MAX_AMOUNT)
  price?: number | null;

  /** D195 (3): the booking's currency, its payments' too; YER when absent. */
  @ValidateIf(presentOrAbsent)
  @SupportedCurrency()
  currency?: SupportedCurrencyCode;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(OWN_BOOKING_MAX_AMOUNT)
  deposit?: number | null;

  @IsOptional()
  @IsString()
  @Matches(DAY)
  depositPaidOn?: string | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(OWN_BOOKING_MAX_AMOUNT)
  nextDueAmount?: number | null;

  @IsOptional()
  @IsString()
  @Matches(DAY)
  nextDueDate?: string | null;

  @IsOptional()
  @IsString()
  @MaxCharacters(500)
  note?: string | null;
}

/** A change to one of his bookings: only the fields sent; null clears an optional one. */
export class UpdateOwnBookingDto {
  @ValidateIf(presentOrAbsent)
  @IsString()
  @Matches(DAY)
  eventDate?: string;

  @IsOptional()
  @IsIn(OWN_BOOKING_PERIODS)
  period?: (typeof OWN_BOOKING_PERIODS)[number] | null;

  @IsOptional()
  @IsString()
  @Matches(OWN_BOOKING_TIME_PATTERN)
  startTime?: string | null;

  @ValidateIf(presentOrAbsent)
  @IsIn(OWN_BOOKING_OCCASIONS)
  occasion?: (typeof OWN_BOOKING_OCCASIONS)[number];

  @ValidateIf(presentOrAbsent)
  @IsString()
  @IsNotEmpty()
  @MaxCharacters(80)
  clientName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  @Matches(OWN_BOOKING_PHONE_PATTERN)
  clientPhone?: string | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(OWN_BOOKING_MAX_AMOUNT)
  price?: number | null;

  /** D195 (3): changes only while no payment is recorded on the booking. */
  @ValidateIf(presentOrAbsent)
  @SupportedCurrency()
  currency?: SupportedCurrencyCode;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(OWN_BOOKING_MAX_AMOUNT)
  nextDueAmount?: number | null;

  @IsOptional()
  @IsString()
  @Matches(DAY)
  nextDueDate?: string | null;

  @IsOptional()
  @IsString()
  @MaxCharacters(500)
  note?: string | null;
}

/** A payment he received on one of his bookings; today when no day is given. */
export class AddOwnPaymentDto {
  @IsInt()
  @Min(1)
  @Max(OWN_BOOKING_MAX_AMOUNT)
  amount!: number;

  @IsOptional()
  @IsString()
  @Matches(DAY)
  paidOn?: string | null;
}

/** What heads his receipts; null goes back to his listing's name and phone. */
export class ReceiptProfileDto {
  @IsOptional()
  @IsString()
  @MaxCharacters(80)
  businessName?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  @Matches(OWN_BOOKING_PHONE_PATTERN)
  phone?: string | null;

  @IsOptional()
  @IsString()
  @MaxCharacters(200)
  address?: string | null;

  @IsOptional()
  @IsString()
  @MaxCharacters(80)
  registration?: string | null;

  @IsOptional()
  @IsString()
  @MaxCharacters(300)
  footer?: string | null;

  @ValidateIf(presentOrAbsent)
  @IsInt()
  @Min(1)
  @Max(RECEIPT_NO_MAX)
  firstReceiptNo?: number;
}
