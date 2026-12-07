import { Type } from "class-transformer";
import { IsISO8601, IsNotEmpty, IsOptional, ValidateNested } from "class-validator";

/** D171, D174-2: «منه مؤخّر»: the deferred part of the mahr and its optional day. */
export class MahrDeferredDto {
  @IsNotEmpty()
  amount!: string | number;

  /** When the deferred part is due; null or omitted: no day set. */
  @IsISO8601({ strict: true, strictSeparator: true })
  @IsOptional()
  dueDate?: string | null;
}

/** a06 «اتفقتوا على المهر؟»: the mahr, what was handed over, when the rest is due. */
export class RecordMahrDto {
  @IsNotEmpty()
  total!: string | number;

  /** Handed over (the groom) or received (the bride) so far; 0 when omitted. */
  @IsOptional()
  settled?: string | number | null;

  /** When the rest of the advance is handed over; ignored once nothing is left. */
  @IsISO8601({ strict: true, strictSeparator: true })
  @IsOptional()
  remainingDueDate?: string | null;

  /** D171: the deferred part (مؤخّر); omitted or null: none. */
  @IsOptional()
  @ValidateNested()
  @Type(() => MahrDeferredDto)
  deferred?: MahrDeferredDto | null;
}
