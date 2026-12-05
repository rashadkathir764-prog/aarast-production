import { IsNotEmpty, IsString, MaxLength } from 'class-validator';
import { MaxCharacters } from '../../shared-kernel/text/text-length';

/**
 * D157: the shortest reason the team writes when it moves an approved
 * provider to another category, trimmed and counted as the reader sees it
 * (`characterCount`); admin-web's dialog asks for the same 10.
 */
export const PROVIDER_CATEGORY_REASON_MIN_CHARACTERS = 10;

/**
 * D157: «تغيير القسم». The category he moves to and why; the audit log
 * keeps the reason (RA-AD-23), the decision DTOs stop at 2000.
 */
export class AdminProviderCategoryDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(64)
  categoryId!: string;

  @IsString()
  @MaxCharacters(2000)
  reason!: string;
}
