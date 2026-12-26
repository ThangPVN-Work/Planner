import { IsEnum, IsNotEmpty, IsString, MaxLength } from 'class-validator';
import { LIMITS } from '../../../common/domain/planner.constants.js';
import { UserStatus } from '../../../common/domain/planner.enum.js';

export class UpdateProfileDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(LIMITS.NAME)
  displayName!: string;
}

export class UpdateUserStatusDto {
  @IsEnum(UserStatus)
  status!: UserStatus;
}
