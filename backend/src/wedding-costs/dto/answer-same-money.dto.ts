import { IsIn, IsOptional, IsString, MaxLength } from "class-validator";

/**
 * D174-6 (docs/project/money/MODEL.md R8, Q11 in D184): «نفس المال أم مال
 * آخر؟» on a payment someone else made for the owner. SAME names the
 * received family support or gift it was paid from; OTHER names none.
 */
export class AnswerSameMoneyDto {
  @IsIn(["SAME", "OTHER"])
  answer!: "SAME" | "OTHER";

  @IsOptional()
  @IsString()
  @MaxLength(64)
  sourceId?: string;
}
