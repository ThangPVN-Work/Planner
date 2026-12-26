import { ApiRoute } from '../../../common/domain/planner.enum.js';
import { SaveImportJobDto, NotificationReadDto } from './task-tools.dto.js';
import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Put,
  Query,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { AuthenticatedUserType } from '../../../common/auth/authenticated-user.type.js';
import { CurrentUser } from '../../../common/auth/current-user.decorator.js';
import type {
  Page,
  Task,
  TaskReview,
  TaskUpdate,
  Topic,
} from '../../../common/domain/planner.types.js';
import { TasksService, type TaskDetail } from '../application/tasks.service.js';
import type { WorkspaceGraph } from '../domain/workspace-graph.js';
import {
  AssignTaskDto,
  CreateTaskDto,
  CreateTopicDto,
  MoveTaskDto,
  ProgressTaskDto,
  ReopenTaskDto,
  ReviewTaskDto,
  SubmissionDto,
  TaskCommandDto,
  TaskListQueryDto,
  UpdateTaskDto,
  UpdateTopicDto,
  WorkflowDto,
  UpdatePageDto,
} from './tasks.dto.js';

@ApiTags('tasks')
@ApiBearerAuth('firebase')
@Controller(ApiRoute.WORKSPACE_SCOPE)
export class TasksController {
  constructor(private readonly tasks: TasksService) {}

  @Get(ApiRoute.IMPORTS)
  imports(
    @CurrentUser() user: AuthenticatedUserType,
    @Param('workspaceId') w: string,
  ) {
    return this.tasks.importJobs(user, w);
  }
  @Get(ApiRoute.IMPORT_JOB)
  importJob(
    @CurrentUser() user: AuthenticatedUserType,
    @Param('workspaceId') w: string,
    @Param('jobId') id: string,
  ) {
    return this.tasks.importJob(user, w, id);
  }
  @Put(ApiRoute.IMPORT_JOB)
  saveJob(
    @CurrentUser() user: AuthenticatedUserType,
    @Param('workspaceId') w: string,
    @Param('jobId') id: string,
    @Body() input: SaveImportJobDto,
  ) {
    return this.tasks.saveImportJob(user, w, id, input);
  }
  @Post(ApiRoute.IMPORT_JOB_TASKS)
  @Throttle({ default: { limit: 1100, ttl: 60000 } })
  createImportedTask(
    @CurrentUser() user: AuthenticatedUserType,
    @Param('workspaceId') workspace: string,
    @Param('jobId') job: string,
    @Body() input: CreateTaskDto,
  ): Promise<Task> {
    return this.tasks.createImportedTask(user, workspace, job, input);
  }
  @Get(ApiRoute.REVIEW_HISTORY)
  reviewHistory(
    @CurrentUser() user: AuthenticatedUserType,
    @Param('workspaceId') w: string,
  ) {
    return this.tasks.reviewHistory(user, w);
  }
  @Get(ApiRoute.NOTIFICATIONS)
  notifications(
    @CurrentUser() user: AuthenticatedUserType,
    @Param('workspaceId') w: string,
  ) {
    return this.tasks.notifications(user, w);
  }
  @Put(ApiRoute.NOTIFICATIONS_READ)
  readNotifications(
    @CurrentUser() user: AuthenticatedUserType,
    @Param('workspaceId') w: string,
    @Body() input: NotificationReadDto,
  ) {
    return this.tasks.readNotifications(user, w, input.id);
  }

  @Post(ApiRoute.TOPICS)
  createTopic(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Body() input: CreateTopicDto,
  ): Promise<Topic> {
    return this.tasks.createTopic(identity, workspaceId, input.title, {
      description: input.description,
      color: input.color,
    });
  }

  @Get(ApiRoute.TOPICS)
  listTopics(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Query() query: TaskListQueryDto,
  ): Promise<Page<Topic>> {
    return this.tasks.listTopics(
      identity,
      workspaceId,
      query.cursor,
      query.limit,
    );
  }

  @Patch(ApiRoute.TOPIC_RESOURCE)
  updateTopic(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('topicId') topicId: string,
    @Body() input: UpdateTopicDto,
  ): Promise<Topic> {
    return this.tasks.updateTopic(
      identity,
      workspaceId,
      topicId,
      input.title,
      input.expectedWorkspaceVersion,
      { description: input.description, color: input.color },
    );
  }

  @Post(ApiRoute.TASKS)
  createTask(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Body() input: CreateTaskDto,
  ): Promise<Task> {
    return this.tasks.createTask(identity, workspaceId, input);
  }

  @Get(ApiRoute.GRAPH)
  getWorkspaceGraph(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
  ): Promise<WorkspaceGraph> {
    return this.tasks.getWorkspaceGraph(identity, workspaceId);
  }

  @Get(ApiRoute.TASKS)
  listTasks(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Query() query: TaskListQueryDto,
  ): Promise<Page<Task>> {
    return this.tasks.listTasks(identity, workspaceId, query);
  }

  @Get(ApiRoute.TASK_BY_KEY)
  getByKey(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('key') key: string,
  ): Promise<TaskDetail> {
    return this.tasks.getByKey(identity, workspaceId, key);
  }

  @Get(ApiRoute.TASK_RESOURCE)
  getTask(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
  ): Promise<TaskDetail> {
    return this.tasks.getTask(identity, workspaceId, taskId);
  }

  @Patch(ApiRoute.TASK_RESOURCE)
  editTask(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: UpdateTaskDto,
  ): Promise<Task> {
    return this.tasks.editTask(identity, workspaceId, taskId, input);
  }

  @Put(ApiRoute.TASK_ASSIGNEES)
  assignTask(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: AssignTaskDto,
  ): Promise<Task> {
    return this.tasks.assignTask(
      identity,
      workspaceId,
      taskId,
      input.assignee,
      input.expectedVersion,
    );
  }

  @Post(ApiRoute.TASK_MOVE)
  moveTask(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: MoveTaskDto,
  ): Promise<Task> {
    return this.tasks.moveTask(identity, workspaceId, taskId, input);
  }

  @Post(ApiRoute.TASK_START)
  startTask(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: TaskCommandDto,
  ): Promise<Task> {
    return this.tasks.startTask(
      identity,
      workspaceId,
      taskId,
      input.expectedVersion,
      input.summary,
    );
  }

  @Post(ApiRoute.TASK_UPDATES)
  updateProgress(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: ProgressTaskDto,
  ): Promise<Task> {
    return this.tasks.updateProgress(
      identity,
      workspaceId,
      taskId,
      input.expectedVersion,
      input.summary,
      input.progress,
    );
  }

  @Get(ApiRoute.TASK_UPDATES)
  listUpdates(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Query() query: UpdatePageDto,
  ): Promise<Page<TaskUpdate>> {
    return this.tasks.listUpdates(
      identity,
      workspaceId,
      taskId,
      query.cursor,
      query.limit,
    );
  }

  @Get(ApiRoute.TASK_UPDATE)
  getUpdate(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Param('updateId') updateId: string,
  ): Promise<TaskUpdate> {
    return this.tasks.getUpdate(identity, workspaceId, taskId, updateId);
  }

  @Post(ApiRoute.TASK_SUBMISSIONS)
  submit(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: SubmissionDto,
  ): Promise<Task> {
    return this.tasks.submit(
      identity,
      workspaceId,
      taskId,
      input.expectedVersion,
      input.summary,
      input.evidence,
    );
  }

  @Post(ApiRoute.TASK_REVIEWS)
  review(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: ReviewTaskDto,
  ): Promise<Task> {
    return this.tasks.review(identity, workspaceId, taskId, input);
  }

  @Get(ApiRoute.TASK_REVIEWS)
  listReviews(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Query() query: TaskListQueryDto,
  ): Promise<Page<TaskReview>> {
    return this.tasks.listReviews(
      identity,
      workspaceId,
      taskId,
      query.updateId,
      query.cursor,
      query.limit,
    );
  }

  @Post(ApiRoute.TASK_WORKFLOW)
  workflow(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: WorkflowDto,
  ): Promise<Task> {
    return this.tasks.workflow(identity, workspaceId, taskId, input);
  }

  @Post(ApiRoute.TASK_REOPEN)
  reopen(
    @CurrentUser() identity: AuthenticatedUserType,
    @Param('workspaceId') workspaceId: string,
    @Param('taskId') taskId: string,
    @Body() input: ReopenTaskDto,
  ): Promise<Task> {
    return this.tasks.reopen(
      identity,
      workspaceId,
      taskId,
      input.expectedVersion,
      input.summary,
      input.progress,
    );
  }
}
