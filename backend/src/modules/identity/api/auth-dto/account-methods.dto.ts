import { Transform } from 'class-transformer';
import { IsEmail, IsIn, IsOptional, IsString, Matches, MaxLength, MinLength, ValidateIf } from 'class-validator';

export class AccountEmailDto {
  @Transform(({ value }) => typeof value === 'string' ? value.trim() : value)
  @IsEmail()
  @MaxLength(254)
  email!: string;
}

export class AccountEmailCodeDto extends AccountEmailDto {
  @IsString()
  @Matches(/^\d{6}$/u)
  code!: string;
}

export class AccountProviderDto {
  @IsIn(['google', 'apple'])
  provider!: 'google' | 'apple';

  @IsString()
  @MinLength(20)
  @MaxLength(8192)
  credential!: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  name?: string;
}

/**
 * D139 (5): a link from the signed-in application account. `phoneCode`, the
 * `ACCOUNT_METHOD` code to the account's number, is required when the
 * account has a number (403 `ACCOUNT_METHOD_PROOF_REQUIRED` without it).
 */
export class AccountProviderLinkDto extends AccountProviderDto {
  @IsOptional()
  @IsString()
  @Matches(/^\d{6}$/u)
  phoneCode?: string;
}

export class AccountEmailLinkDto extends AccountEmailCodeDto {
  @IsOptional()
  @IsString()
  @Matches(/^\d{6}$/u)
  phoneCode?: string;
}

/**
 * D139 (5): `POST /auth/methods/confirm`, exactly one of the account's own
 * methods: `{ provider, credential, name? }` or `{ email, code }` (the code
 * of `POST /auth/email/code`). Each group is validated when the other one
 * is absent; the controller refuses both together.
 */
export class AccountMethodConfirmDto {
  @ValidateIf((dto: AccountMethodConfirmDto) => dto.email === undefined)
  @IsIn(['google', 'apple'])
  provider?: 'google' | 'apple';

  @ValidateIf((dto: AccountMethodConfirmDto) => dto.email === undefined)
  @IsString()
  @MinLength(20)
  @MaxLength(8192)
  credential?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  name?: string;

  @ValidateIf((dto: AccountMethodConfirmDto) => dto.provider === undefined)
  @Transform(({ value }) => typeof value === 'string' ? value.trim() : value)
  @IsEmail()
  @MaxLength(254)
  email?: string;

  @ValidateIf((dto: AccountMethodConfirmDto) => dto.provider === undefined)
  @IsString()
  @Matches(/^\d{6}$/u)
  code?: string;
}

export class AccountMethodRemovalDto {
  @IsIn(['google', 'apple', 'email'])
  method!: 'google' | 'apple' | 'email';

  @IsOptional()
  @IsString()
  @Matches(/^\d{6}$/u)
  phoneCode?: string;
}

export class AdminProviderLinkDto extends AccountProviderDto {
  @IsString()
  @Matches(/^\d{6}$/u)
  phoneCode!: string;
}

export class AdminEmailLinkDto extends AccountEmailCodeDto {
  @IsString()
  @Matches(/^\d{6}$/u)
  phoneCode!: string;
}

export class AdminMethodRemovalDto {
  @IsIn(['google', 'apple', 'email'])
  provider!: 'google' | 'apple' | 'email';

  @IsString()
  @Matches(/^\d{6}$/u)
  phoneCode!: string;
}
