import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { LIMITS, PATTERN } from '../../../common/domain/planner.constants.js';
export class ImportRowDto {
  @Matches(PATTERN.ID) id!: string;
  @IsObject() values!: Record<string, string>;
  @IsOptional()
  @IsString()
  @MaxLength(LIMITS.IMPORT_REPORT_CHARS)
  issue?: string;
  @IsOptional()
  @IsString()
  @MaxLength(LIMITS.IMPORT_REPORT_CHARS)
  failure?: string;
  @IsBoolean() saved!: boolean;
}
export class SaveImportJobDto {
  @IsString() @MaxLength(255) fileName!: string;
  @IsString() @MaxLength(255) sheet!: string;
  @IsObject() mapping!: Record<string, string>;
  @IsArray()
  @ArrayMaxSize(LIMITS.IMPORT_ROWS)
  @ValidateNested({ each: true })
  @Type(() => ImportRowDto)
  rows!: ImportRowDto[];
  @IsInt() @Min(0) expectedVersion!: number;
}
export class NotificationReadDto {
  @IsOptional() @Matches(PATTERN.ID) id?: string;
}
