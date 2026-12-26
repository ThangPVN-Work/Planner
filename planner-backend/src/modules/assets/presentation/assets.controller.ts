import { ApiRoute } from '../../../common/domain/planner.enum.js';
import { Body, Controller, Get, Param, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { CurrentUser } from '../../../common/auth/current-user.decorator.js';
import type { Asset, Page } from '../../../common/domain/planner.types.js';
import { AssetsService } from '../application/assets.service.js';
import {
  AssetPageQueryDto,
  CompleteUploadDto,
  CreateUploadIntentDto,
} from './assets.dto.js';

@ApiTags('assets')
@ApiBearerAuth('firebase')
@Controller(ApiRoute.ASSETS)
export class AssetsController {
  constructor(private readonly assets: AssetsService) {}

  @Post(ApiRoute.UPLOAD_INTENTS)
  @ApiOperation({ summary: 'Create a private R2 image upload intent' })
  createIntent(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: CreateUploadIntentDto,
  ): Promise<{
    assetId: string;
    uploadUrl: string;
    uploadToken: string;
    expiresAt: string;
  }> {
    return this.assets.createIntent(identity, workspaceId, taskId, input);
  }

  @Post(ApiRoute.COMPLETE)
  @ApiOperation({ summary: 'Verify and finalize an uploaded image' })
  complete(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: CompleteUploadDto,
  ): Promise<Asset> {
    return this.assets.complete(
      identity,
      workspaceId,
      taskId,
      input.uploadToken,
    );
  }

  @Get()
  list(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Query() query: AssetPageQueryDto,
  ): Promise<Page<Asset>> {
    return this.assets.list(
      identity,
      workspaceId,
      taskId,
      query.cursor,
      query.limit,
    );
  }

  @Post(ApiRoute.DOWNLOAD)
  downloadUrl(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Param('assetId') assetId: string,
  ): Promise<{ url: string; expiresAt: string }> {
    return this.assets.downloadUrl(identity, workspaceId, taskId, assetId);
  }
}
