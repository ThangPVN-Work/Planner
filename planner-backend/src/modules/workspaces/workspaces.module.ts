import { Module } from '@nestjs/common';
import { UsersModule } from '../users/users.module.js';
import { WorkspacesService } from './application/workspaces.service.js';
import { WORKSPACES_REPOSITORY } from './domain/workspaces.repository.js';
import { MongooseWorkspacesRepository } from './infrastructure/mongoose-workspaces.repository.js';
import { WorkspacesController } from './presentation/workspaces.controller.js';
import { InvitationsController } from './presentation/invitations.controller.js';

@Module({
  imports: [UsersModule],
  controllers: [WorkspacesController, InvitationsController],
  providers: [
    WorkspacesService,
    MongooseWorkspacesRepository,
    {
      provide: WORKSPACES_REPOSITORY,
      useExisting: MongooseWorkspacesRepository,
    },
  ],
  exports: [WorkspacesService, WORKSPACES_REPOSITORY],
})
export class WorkspacesModule {}
