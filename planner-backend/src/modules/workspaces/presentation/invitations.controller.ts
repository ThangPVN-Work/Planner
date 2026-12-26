import { ApiRoute } from '../../../common/domain/planner.enum.js';
import { Body, Controller, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { CurrentUser } from '../../../common/auth/current-user.decorator.js';
import type { Workspace } from '../../../common/domain/planner.types.js';
import { WorkspacesService } from '../application/workspaces.service.js';
import { AcceptInvitationDto } from './workspaces.dto.js';

@ApiTags('workspace-invitations')
@ApiBearerAuth('firebase')
@Controller(ApiRoute.INVITATIONS_ROOT)
export class InvitationsController {
  constructor(private readonly workspaces: WorkspacesService) {}

  @Post(ApiRoute.ACCEPT)
  accept(
    @CurrentUser() identity: AuthenticatedUserType,
    @Body() input: AcceptInvitationDto,
  ): Promise<Workspace> {
    return this.workspaces.acceptInvitation(identity, input.token);
  }
}
