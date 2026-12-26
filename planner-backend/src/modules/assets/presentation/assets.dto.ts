import { Type } from 'class-transformer';
import {
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { LIMITS } from '../../../common/domain/planner.constants.js';

export class CreateUploadIntentDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(255)
  fileName!: string;

  @IsString()
  mimeType!: string;

  @IsInt()
  @Min(1)
  @Max(LIMITS.ASSET_BYTES)
  byteSize!: number;
}

export class CompleteUploadDto {
  @IsString()
  @Matches(/^[A-Za-z0-9_-]{32,256}$/)
  uploadToken!: string;
}

export class AssetPageQueryDto {
  @IsOptional()
  @IsString()
  cursor?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(LIMITS.MAX_PAGE)
  limit = LIMITS.PAGE;
}
