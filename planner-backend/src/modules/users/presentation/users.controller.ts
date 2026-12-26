import { ApiRoute } from '../../../common/domain/planner.enum.js';
import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../../../common/auth/current-user.decorator.js';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import type { User } from '../../../common/domain/planner.types.js';
import { UsersService } from '../application/users.service.js';
import { UpdateProfileDto, UpdateUserStatusDto } from './users.dto.js';

@ApiTags('auth', 'users')
@ApiBearerAuth('firebase')
@Controller()
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Post(ApiRoute.AUTH_BOOTSTRAP)
  bootstrap(@CurrentUser() identity: AuthenticatedUserType): Promise<User> {
    return this.users.bootstrap(identity);
  }

  @Get(ApiRoute.CURRENT_USER)
  current(@CurrentUser() identity: AuthenticatedUserType): Promise<User> {
    return this.users.current(identity);
  }

  @Patch(ApiRoute.CURRENT_USER)
  updateProfile(
    @CurrentUser() identity: AuthenticatedUserType,
    @Body() input: UpdateProfileDto,
  ): Promise<User> {
    return this.users.updateProfile(identity, input.displayName);
  }

  @Post(ApiRoute.AUTH_REVOKE_SESSIONS)
  @HttpCode(HttpStatus.NO_CONTENT)
  async revokeSessions(
    @CurrentUser() identity: AuthenticatedUserType,
  ): Promise<void> {
    await this.users.revokeSessions(identity);
  }

  @Patch(ApiRoute.ADMIN_USER_STATUS)
  updateStatus(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('userId') userId: string,
    @Body() input: UpdateUserStatusDto,
  ): Promise<User> {
    return this.users.updateStatus(identity, userId, input.status);
  }
}
