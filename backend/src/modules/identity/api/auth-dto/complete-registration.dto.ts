import {
  IsNotEmpty,
  IsOptional,
  IsString,
  Length,
  Matches,
  MaxLength,
} from 'class-validator';
import { MaxCharacters } from '../../../../shared-kernel/text/text-length';
import { MaxUtf8Bytes } from '../../public/max-utf8-bytes.decorator';
import { NewPasswordLength } from '../../../../shared-kernel/text/new-password';

// Email is intentionally absent. A phone OTP proves phone ownership only and
// must never be used to probe, claim, or replace an unverified email address.
export class CompleteRegistrationDto {
  @IsString()
  @IsNotEmpty()
  @MaxCharacters(120)
  name!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(40)
  phone!: string;

  // D194: the app's sign-up sends it, always (phone + one code, then the
  // password one signs in with). Optional here only for the older apps that
  // sign up with the code alone, until MIN_CLIENT_CONTRACT is raised; an
  // account made without one sets it through «نسيت كلمة المرور».
  @IsOptional()
  @IsString()
  @NewPasswordLength()
  @MaxUtf8Bytes(72)
  password?: string;

  // The phone is proven by exactly one of these: a REGISTER code, or the
  // `phoneProof` a LOGIN code for a number without an account answered with.
  @IsOptional()
  @IsString()
  @Length(6, 6)
  @Matches(/^\d{6}$/)
  otpCode?: string;

  @IsOptional()
  @IsString()
  @IsNotEmpty()
  @MaxLength(2048)
  phoneProof?: string;
}
