import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Query,
  Req,
} from '@nestjs/common';
import type { RawBodyRequest } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import type { Request } from 'express';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { CurrentUser } from '../../../common/auth/current-user.decorator.js';
import { Public } from '../../../common/auth/public.decorator.js';
import { ApiRoute, ApiErrorCode } from '../../../common/domain/planner.enum.js';
import { ensure } from '../../../common/domain/planner-error.js';
import type { ConnectedRepository } from '../../../common/domain/planner.types.js';
import { GithubIntegrationsService } from '../application/github-integrations.service.js';
import {
  ConnectRepositoryDto,
  GithubInstallationQueryDto,
  GithubSetupQueryDto,
  UnlinkRepositoryQueryDto,
} from './github.dto.js';

@ApiTags('github')
@ApiBearerAuth('firebase')
@Controller()
export class GithubIntegrationsController {
  constructor(private readonly github: GithubIntegrationsService) {}

  @Post(ApiRoute.GITHUB_INSTALLATION_LINK)
  installationLink(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
  ): Promise<{ url: string; state: string; expiresAt: string }> {
    return this.github.installationLink(identity, workspaceId);
  }

  @Get(ApiRoute.GITHUB_SETUP)
  setup(
    @CurrentUser() identity: AuthenticatedUserType,
    @Query() query: GithubSetupQueryDto,
  ): Promise<{ workspaceId: string; repositories: ConnectedRepository[] }> {
    return this.github.setup(identity, query.state, query.installationId);
  }

  @Get(ApiRoute.GITHUB_REPOSITORIES_AVAILABLE)
  available(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Query() query: GithubInstallationQueryDto,
  ): Promise<ConnectedRepository[]> {
    return this.github.available(identity, workspaceId, query.installationId);
  }

  @Post(ApiRoute.GITHUB_REPOSITORIES)
  connect(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Body() input: ConnectRepositoryDto,
  ): Promise<ConnectedRepository[]> {
    return this.github.connect(identity, workspaceId, input);
  }

  @Get(ApiRoute.GITHUB_REPOSITORIES)
  list(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
  ): Promise<ConnectedRepository[]> {
    return this.github.list(identity, workspaceId);
  }

  @Delete(ApiRoute.GITHUB_REPOSITORY)
  unlink(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('githubId') githubId: string,
    @Query() query: UnlinkRepositoryQueryDto,
  ): Promise<ConnectedRepository[]> {
    return this.github.unlink(
      identity,
      workspaceId,
      githubId,
      query.expectedVersion,
    );
  }

  @Public()
  @Post(ApiRoute.GITHUB_WEBHOOK)
  @HttpCode(HttpStatus.NO_CONTENT)
  @ApiOperation({ summary: 'Receive a signed GitHub App webhook' })
  async webhook(
    @Req() request: RawBodyRequest<Request>,
    @Headers('x-github-delivery') deliveryId?: string,
    @Headers('x-github-event') eventName?: string,
    @Headers('x-hub-signature-256') signature?: string,
  ): Promise<void> {
    ensure(
      deliveryId && eventName && signature && request.rawBody,
      ApiErrorCode.VALIDATION,
      400,
    );
    await this.github.receiveWebhook({
      deliveryId,
      eventName,
      signature,
      payload: request.rawBody.toString('utf8'),
    });
  }
}
