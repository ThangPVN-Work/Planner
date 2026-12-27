import { Type } from 'class-transformer';
import {
  IsDateString,
  IsArray,
  ArrayMaxSize,
  ArrayUnique,
  IsIn,
  IsEmail,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { LIMITS, PATTERN } from '../../../common/domain/planner.constants.js';

export class CreateWorkspaceDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.NAME)
  name!: string;

  @IsString()
  @Matches(PATTERN.PREFIX)
  taskPrefix!: string;
}

export class UpdateWorkspaceDto {
  @IsOptional() @IsString() @MaxLength(2000) description?: string;
  @IsOptional() @IsIn(['Asia/Ho_Chi_Minh']) timezone?: string;
  @IsOptional() @IsIn([0, 1]) weekStartsOn?: number;
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(100)
  @ArrayUnique()
  @IsString({ each: true })
  @MaxLength(48, { each: true })
  labels?: string[];
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(50)
  @ArrayUnique()
  @Matches(PATTERN.ID, { each: true })
  reviewerIds?: string[];
  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.NAME)
  name!: string;

  @IsInt()
  @Min(1)
  expectedVersion!: number;
}

export class JoinWorkspaceDto {
  @IsString()
  @Matches(PATTERN.JOIN)
  code!: string;
}

export class RotateJoinCodeDto {
  @IsInt()
  @Min(1)
  expectedVersion!: number;

  @IsOptional()
  @IsDateString({ strict: true })
  expiresAt?: string;
}

export class TransferOwnershipDto {
  @IsString()
  @Matches(PATTERN.ID)
  newOwnerId!: string;

  @IsInt()
  @Min(1)
  expectedVersion!: number;
}

export class PageQueryDto {
  @IsOptional()
  @IsString()
  cursor?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(LIMITS.MAX_PAGE)
  limit = LIMITS.PAGE;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  q?: string;
}

export class ExpectedWorkspaceVersionQueryDto {
  @Type(() => Number)
  @IsInt()
  @Min(1)
  expectedVersion!: number;
}

export class CreateInvitationDto {
  @IsEmail()
  @MaxLength(320)
  email!: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(LIMITS.MAX_INVITATION_DAYS)
  expiresInDays = LIMITS.INVITATION_DAYS;
}

export class AcceptInvitationDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(256)
  token!: string;
}
