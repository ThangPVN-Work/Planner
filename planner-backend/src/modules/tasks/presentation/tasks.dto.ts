import { Transform, Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsBoolean,
  IsDateString,
  IsEnum,
  IsInt,
  IsIn,
  IsNotEmpty,
  IsObject,
  IsOptional,
  IsString,
  IsUrl,
  Matches,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { LIMITS, PATTERN } from '../../../common/domain/planner.constants.js';
import {
  EvidenceType,
  ReviewVerdict,
  TaskStatus,
} from '../../../common/domain/planner.enum.js';

export class CreateTopicDto {
  @IsOptional() @IsString() @MaxLength(2000) description?: string;
  @IsOptional()
  @IsIn([
    'butter',
    'teal',
    'green',
    'coral',
    'red',
    'neutral',
    'blue',
    'indigo',
    'purple',
    'pink',
    'orange',
    'mint',
  ])
  color?: string;
  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.TITLE)
  title!: string;
}

export class UpdateTopicDto extends CreateTopicDto {
  @IsInt()
  @Min(1)
  expectedWorkspaceVersion!: number;
}

export class CreateTaskDto {
  @IsOptional() @IsDateString({ strict: true }) startAt?: string;
  @IsOptional() @IsIn(['low', 'medium', 'high', 'urgent']) priority?: string;
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(20)
  @IsString({ each: true })
  @MaxLength(48, { each: true })
  labels?: string[];
  @IsOptional() @Matches(PATTERN.ID) importBatch?: string;
  @IsOptional() @IsString() @MaxLength(128) @Matches(/\S/) externalId?: string;
  @IsOptional() @IsInt() @Min(0) @Max(99) initialProgress?: number;
  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.TITLE)
  title!: string;

  @IsObject()
  description!: Record<string, unknown>;

  @IsDateString({ strict: true })
  dueAt!: string;

  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(LIMITS.ASSIGNEES)
  @Matches(PATTERN.ID, { each: true })
  assignee!: string[];

  @IsOptional()
  @Matches(PATTERN.ID)
  topicId?: string;

  @IsOptional()
  @Matches(PATTERN.ID)
  clientRequestId?: string;
}

export class UpdateTaskDto {
  @IsOptional() @IsDateString({ strict: true }) startAt?: string;
  @IsOptional() @IsIn(['low', 'medium', 'high', 'urgent']) priority?: string;
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(20)
  @IsString({ each: true })
  @MaxLength(48, { each: true })
  labels?: string[];
  @IsOptional()
  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.TITLE)
  title?: string;

  @IsOptional()
  @IsObject()
  description?: Record<string, unknown>;

  @IsOptional()
  @IsDateString({ strict: true })
  dueAt?: string;

  @IsInt()
  @Min(1)
  expectedVersion!: number;
}

export class AssignTaskDto {
  @IsArray()
  @ArrayUnique()
  @ArrayMaxSize(LIMITS.ASSIGNEES)
  @Matches(PATTERN.ID, { each: true })
  assignee!: string[];

  @IsInt()
  @Min(1)
  expectedVersion!: number;
}

export class MoveTaskDto {
  @IsOptional()
  @Matches(PATTERN.ID)
  topicId?: string;

  @IsOptional()
  @IsBoolean()
  standalone?: boolean;

  @IsOptional()
  @Matches(PATTERN.ID)
  beforeId?: string;

  @IsOptional()
  @Matches(PATTERN.ID)
  afterId?: string;

  @IsInt()
  @Min(1)
  expectedVersion!: number;
}

export class TaskCommandDto {
  @IsInt()
  @Min(1)
  expectedVersion!: number;

  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.SUMMARY)
  summary!: string;
}

export class ProgressTaskDto extends TaskCommandDto {
  @IsInt()
  @Min(0)
  @Max(100)
  progress!: number;
}

export class EvidenceGithubDto {
  @IsString()
  @IsNotEmpty()
  repositoryId!: string;

  @IsInt()
  @Min(1)
  number!: number;
}

export class EvidenceDto {
  @IsEnum(EvidenceType)
  type!: EvidenceType;

  @IsOptional()
  @Matches(PATTERN.ID)
  assetId?: string;

  @IsOptional()
  @IsUrl({ protocols: ['https'], require_protocol: true })
  url?: string;

  @IsOptional()
  @ValidateNested()
  @Type(() => EvidenceGithubDto)
  github?: EvidenceGithubDto;
}

export class SubmissionDto extends TaskCommandDto {
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(LIMITS.EVIDENCE)
  @ValidateNested({ each: true })
  @Type(() => EvidenceDto)
  evidence!: EvidenceDto[];
}

export class ReviewTaskDto {
  @IsInt()
  @Min(1)
  expectedVersion!: number;

  @Matches(PATTERN.ID)
  updateId!: string;

  @IsEnum(ReviewVerdict)
  verdict!: ReviewVerdict;

  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.SUMMARY)
  comment!: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(99)
  progress?: number;
}

export class WorkflowDto extends TaskCommandDto {
  @IsIn(['withdraw', 'request', 'cancel', 'approve', 'reject', 'reopen'])
  action!: 'withdraw' | 'request' | 'cancel' | 'approve' | 'reject' | 'reopen';
  @IsOptional() @IsIn([TaskStatus.IN_PROGRESS, TaskStatus.IN_REVIEW]) target?:
    TaskStatus.IN_PROGRESS | TaskStatus.IN_REVIEW;
  @IsOptional() @IsInt() @Min(0) @Max(100) progress?: number;
}
export class UpdatePageDto {
  @IsOptional() @Matches(/^\d+$/) cursor?: string;
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(LIMITS.MAX_PAGE)
  limit = LIMITS.PAGE;
}
export class ReopenTaskDto extends TaskCommandDto {
  @IsInt()
  @Min(0)
  @Max(99)
  progress!: number;
}

export class TaskListQueryDto {
  @IsOptional()
  @Matches(PATTERN.ID)
  cursor?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(LIMITS.MAX_PAGE)
  limit = LIMITS.PAGE;

  @IsOptional()
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.split(',').filter(Boolean) : value,
  )
  @IsArray()
  @IsEnum(TaskStatus, { each: true })
  status?: TaskStatus[];

  @IsOptional()
  @Matches(PATTERN.ID)
  topicId?: string;

  @IsOptional()
  @Transform(({ value }: { value: unknown }) => value === 'true')
  @IsBoolean()
  standalone?: boolean;

  @IsOptional()
  @Matches(PATTERN.ID)
  assignee?: string;

  @IsOptional()
  @Matches(PATTERN.ID)
  creator?: string;

  @IsOptional()
  @IsString()
  @MaxLength(LIMITS.TITLE)
  q?: string;

  @IsOptional()
  @Transform(({ value }: { value: unknown }) => value === 'true')
  @IsBoolean()
  overdue?: boolean;

  @IsOptional()
  @Matches(PATTERN.ID)
  updateId?: string;
}
