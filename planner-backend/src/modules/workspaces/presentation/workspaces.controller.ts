import { ApiRoute } from '../../../common/domain/planner.enum.js';
import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { CurrentUser } from '../../../common/auth/current-user.decorator.js';
import type {
  Invitation,
  Page,
  User,
  Workspace,
} from '../../../common/domain/planner.types.js';
import { WorkspacesService } from '../application/workspaces.service.js';
import {
  CreateInvitationDto,
  CreateWorkspaceDto,
  ExpectedWorkspaceVersionQueryDto,
  JoinWorkspaceDto,
  PageQueryDto,
  RotateJoinCodeDto,
  TransferOwnershipDto,
  UpdateWorkspaceDto,
} from './workspaces.dto.js';

@ApiTags('workspaces')
@ApiBearerAuth('firebase')
@Controller(ApiRoute.WORKSPACES)
export class WorkspacesController {
  constructor(private readonly workspaces: WorkspacesService) {}

  @Post()
  create(
    @CurrentUser() identity: AuthenticatedUserType,
    @Body() input: CreateWorkspaceDto,
  ): Promise<Workspace> {
    return this.workspaces.create(identity, input.name, input.taskPrefix);
  }

  @Get()
  list(
    @CurrentUser() identity: AuthenticatedUserType,
    @Query() query: PageQueryDto,
  ): Promise<Page<Workspace>> {
    return this.workspaces.list(identity, query.cursor, query.limit);
  }

  @Post(ApiRoute.JOIN)
  join(
    @CurrentUser() identity: AuthenticatedUserType,
    @Body() input: JoinWorkspaceDto,
  ): Promise<Workspace> {
    return this.workspaces.join(identity, input.code);
  }

  @Get(ApiRoute.WORKSPACE)
  get(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
  ): Promise<Workspace> {
    return this.workspaces.get(identity, workspaceId);
  }

  @Patch(ApiRoute.WORKSPACE)
  update(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Body() input: UpdateWorkspaceDto,
  ): Promise<Workspace> {
    return this.workspaces.update(
      identity,
      workspaceId,
      input.name,
      input.expectedVersion,
      {
        description: input.description,
        timezone: input.timezone,
        weekStartsOn: input.weekStartsOn,
        labels: input.labels,
        reviewerIds: input.reviewerIds,
      },
    );
  }

  @Get(ApiRoute.MEMBERS)
  members(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Query() query: PageQueryDto,
  ): Promise<Page<Pick<User, 'id' | 'displayName' | 'email'>>> {
    return this.workspaces.members(
      identity,
      workspaceId,
      query.cursor,
      query.limit,
      query.q,
    );
  }

  @Get(ApiRoute.CODE)
  joinCode(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
  ): Promise<Pick<Workspace, 'joinCode' | 'joinCodeExpiresAt' | 'version'>> {
    return this.workspaces.joinCode(identity, workspaceId);
  }

  @Post(ApiRoute.ROTATE_CODE)
  rotateJoinCode(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Body() input: RotateJoinCodeDto,
  ): Promise<Workspace> {
    return this.workspaces.rotateJoinCode(
      identity,
      workspaceId,
      input.expectedVersion,
      input.expiresAt,
    );
  }

  @Delete(ApiRoute.CODE)
  @HttpCode(HttpStatus.NO_CONTENT)
  clearJoinCode(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Query() query: ExpectedWorkspaceVersionQueryDto,
  ): Promise<void> {
    return this.workspaces.clearJoinCode(
      identity,
      workspaceId,
      query.expectedVersion,
    );
  }

  @Post(ApiRoute.LEAVE)
  @HttpCode(HttpStatus.NO_CONTENT)
  leave(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
  ): Promise<void> {
    return this.workspaces.leave(identity, workspaceId);
  }

  @Delete(ApiRoute.MEMBER)
  @HttpCode(HttpStatus.NO_CONTENT)
  removeMember(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('userId') userId: string,
  ): Promise<void> {
    return this.workspaces.removeMember(identity, workspaceId, userId);
  }

  @Post(ApiRoute.TRANSFER)
  transfer(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Body() input: TransferOwnershipDto,
  ): Promise<Workspace> {
    return this.workspaces.transfer(
      identity,
      workspaceId,
      input.newOwnerId,
      input.expectedVersion,
    );
  }

  @Post(ApiRoute.INVITATIONS)
  createInvitation(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Body() input: CreateInvitationDto,
  ): Promise<{ invitation: Omit<Invitation, 'tokenHash'>; token: string }> {
    return this.workspaces.createInvitation(
      identity,
      workspaceId,
      input.email,
      input.expiresInDays,
    );
  }

  @Get(ApiRoute.INVITATIONS)
  listInvitations(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Query() query: PageQueryDto,
  ): Promise<Page<Omit<Invitation, 'tokenHash'>>> {
    return this.workspaces.listInvitations(
      identity,
      workspaceId,
      query.cursor,
      query.limit,
    );
  }

  @Delete(ApiRoute.INVITATION)
  @HttpCode(HttpStatus.NO_CONTENT)
  revokeInvitation(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('invitationId') invitationId: string,
  ): Promise<void> {
    return this.workspaces.revokeInvitation(
      identity,
      workspaceId,
      invitationId,
    );
  }
}
