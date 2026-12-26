import { Module } from '@nestjs/common';
import { UsersModule } from '../users/users.module.js';
import { AssetsModule } from '../assets/assets.module.js';
import { GithubIntegrationsModule } from '../github-integrations/github-integrations.module.js';
import { WorkspacesModule } from '../workspaces/workspaces.module.js';
import { TasksService } from './application/tasks.service.js';
import { TASKS_REPOSITORY } from './domain/tasks.repository.js';
import { MongooseTasksRepository } from './infrastructure/mongoose-tasks.repository.js';
import { TasksController } from './presentation/tasks.controller.js';

@Module({
  imports: [
    UsersModule,
    AssetsModule,
    GithubIntegrationsModule,
    WorkspacesModule,
  ],
  controllers: [TasksController],
  providers: [
    TasksService,
    MongooseTasksRepository,
    { provide: TASKS_REPOSITORY, useExisting: MongooseTasksRepository },
  ],
})
export class TasksModule {}
