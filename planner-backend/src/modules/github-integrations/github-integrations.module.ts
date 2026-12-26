import { Module } from '@nestjs/common';
import { UsersModule } from '../users/users.module.js';
import { GithubIntegrationsService } from './application/github-integrations.service.js';
import { GithubIntegrationsController } from './presentation/github-integrations.controller.js';

@Module({
  imports: [UsersModule],
  controllers: [GithubIntegrationsController],
  providers: [GithubIntegrationsService],
  exports: [GithubIntegrationsService],
})
export class GithubIntegrationsModule {}
