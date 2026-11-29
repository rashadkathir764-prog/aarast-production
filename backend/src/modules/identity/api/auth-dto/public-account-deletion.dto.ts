import { IsEmail, IsNotEmpty, IsString, Length, Matches, MaxLength, ValidateIf } from 'class-validator';

/** Q-52 (أ): the public deletion page asks a code for the registered number. */
export class AccountDeletionCodeDto {
  @ValidateIf((dto: AccountDeletionCodeDto, value: unknown) => value !== undefined || dto.email == null)
  @IsString()
  @IsNotEmpty()
  @MaxLength(40)
  phone?: string;

  @ValidateIf((dto: AccountDeletionCodeDto, value: unknown) => value !== undefined || dto.phone == null)
  @IsEmail()
  @MaxLength(254)
  email?: string;
}

/** Q-52 (أ): the number and the code its WhatsApp received. */
export class AccountDeletionConfirmDto extends AccountDeletionCodeDto {
  @IsString()
  @Length(6, 6)
  @Matches(/^\d{6}$/)
  code!: string;
}
