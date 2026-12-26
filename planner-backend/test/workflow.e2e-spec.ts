import 'reflect-metadata';
import { Test } from '@nestjs/testing';
import { MongooseModule, getModelToken } from '@nestjs/mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { type Model, Types } from 'mongoose';
import { INJECTION_TOKENS } from '../src/common/constants/injection-tokens.constants.js';
import {
  TaskStatus,
  UpdateType,
  ReviewVerdict,
  EvidenceType,
} from '../src/common/domain/planner.enum.js';
import { PlannerPersistenceModule } from '../src/infrastructure/database/planner-persistence.module.js';
import {
  MODEL_NAMES,
  type UserDb,
  type TaskDb,
  type UpdateDb,
} from '../src/infrastructure/database/planner.schemas.js';
import { MongoUnitOfWorkService } from '../src/infrastructure/database/mongo-unit-of-work.service.js';
import { TasksService } from '../src/modules/tasks/application/tasks.service.js';
import { TASKS_REPOSITORY } from '../src/modules/tasks/domain/tasks.repository.js';
import { MongooseTasksRepository } from '../src/modules/tasks/infrastructure/mongoose-tasks.repository.js';
import { UsersService } from '../src/modules/users/application/users.service.js';
import { AssetsService } from '../src/modules/assets/application/assets.service.js';
import { GithubIntegrationsService } from '../src/modules/github-integrations/application/github-integrations.service.js';
import { WORKSPACES_REPOSITORY } from '../src/modules/workspaces/domain/workspaces.repository.js';
import { MongooseWorkspacesRepository } from '../src/modules/workspaces/infrastructure/mongoose-workspaces.repository.js';

it('runs the review and reopen cycle on standalone MongoDB, including interrupted history writes', async () => {
  const server = await MongoMemoryServer.create();
  const module = await Test.createTestingModule({
    imports: [
      MongooseModule.forRoot(server.getUri('workflow')),
      PlannerPersistenceModule,
    ],
    providers: [
      TasksService,
      { provide: TASKS_REPOSITORY, useClass: MongooseTasksRepository },
      {
        provide: WORKSPACES_REPOSITORY,
        useClass: MongooseWorkspacesRepository,
      },
      {
        provide: UsersService,
        useValue: {
          current: ({ firebaseUid }: { firebaseUid: string }) => ({
            id: firebaseUid,
          }),
        },
      },
      { provide: AssetsService, useValue: {} },
      { provide: GithubIntegrationsService, useValue: {} },
      {
        provide: INJECTION_TOKENS.UNIT_OF_WORK,
        useClass: MongoUnitOfWorkService,
      },
    ],
  }).compile();
  try {
    await module.init();
    const users = module.get<Model<UserDb>>(getModelToken(MODEL_NAMES.USER));
    const tasks = module.get<Model<TaskDb>>(getModelToken(MODEL_NAMES.TASK));
    const updates = module.get<Model<UpdateDb>>(
      getModelToken(MODEL_NAMES.UPDATE),
    );
    const svc = module.get(TasksService);
    const uow = module.get<MongoUnitOfWorkService>(
      INJECTION_TOKENS.UNIT_OF_WORK,
    );
    const ws = module.get<MongooseWorkspacesRepository>(WORKSPACES_REPOSITORY);
    const people = await users.create(
      ['owner', 'worker', 'other'].map((name) => ({
        firebaseUid: name,
        email: name + '@example.com',
        displayName: name,
        status: 'active',
        role: 'user',
      })),
    );
    const identity = (i: number) => ({
      firebaseUid: people[i]!._id.toHexString(),
      email: null,
      emailVerified: true,
      name: null,
      picture: null,
      signInProvider: 'google.com',
      authTime: null,
    });
    const owner = identity(0),
      worker = identity(1),
      other = identity(2);
    const { id: w } = await uow.execute((tx) =>
      ws.create(
        { name: 'Test', taskPrefix: 'PLAN', ownerId: owner.firebaseUid },
        tx,
      ),
    );
    for (const p of [worker, other]) await ws.addMember(p.firebaseUid, w);
    const prefs = await ws.updateName(
      w,
      'Planner Team',
      1,
      { compensate: () => {} },
      {
        description: 'Không gian của nhóm',
        timezone: 'Asia/Ho_Chi_Minh',
        weekStartsOn: 0,
        labels: ['api', 'web'],
      },
    );
    expect(prefs?.description).toBe('Không gian của nhóm');
    expect(prefs?.weekStartsOn).toBe(0);
    const topic = await svc.createTopic(owner, w, 'Dashboard', {
      description: 'Giao diện',
      color: 'coral',
    });
    expect(
      (await svc.listTopics(worker, w, undefined, 100)).items[0]?.color,
    ).toBe('coral');
    const changed = await svc.updateTopic(
      owner,
      w,
      topic.id,
      'Dashboard Web',
      (await ws.findById(w))!.version,
      { color: 'butter', description: 'Đã cập nhật' },
    );
    expect(changed.description).toBe('Đã cập nhật');
    const created = await svc.createTask(owner, w, {
      title: 'Test',
      description: {
        format: 'disnote-document',
        schemaVersion: 1,
        id: 'doc',
        blocks: [],
        metadata: {},
      },
      dueAt: new Date(Date.now() + 86400000).toISOString(),
      assignee: [worker.firebaseUid],
      priority: 'high',
      labels: ['web'],
    });
    const imported = {
      title: 'Imported row',
      description: {
        format: 'disnote-document',
        schemaVersion: 1,
        id: 'imported',
        blocks: [],
        metadata: {},
      },
      dueAt: new Date(Date.now() + 86400000).toISOString(),
      assignee: [worker.firebaseUid],
      importBatch: new Types.ObjectId().toHexString(),
      clientRequestId: new Types.ObjectId().toHexString(),
      externalId: 'DOC-001',
      initialProgress: 45,
    };
    const jobInput = {
      fileName: 'tasks.json',
      sheet: 'JSON',
      mapping: { title: 'title' },
      rows: [
        {
          id: imported.clientRequestId,
          values: { title: imported.title, external_id: imported.externalId },
          saved: true,
        },
      ],
      expectedVersion: 0,
    };
    await expect(
      svc.saveImportJob(worker, w, imported.importBatch, jobInput),
    ).rejects.toThrow();
    const job = await svc.saveImportJob(
      owner,
      w,
      imported.importBatch,
      jobInput,
    );
    expect(job.rows[0]?.saved).toBe(false);
    await expect(
      svc.saveImportJob(owner, w, imported.importBatch, jobInput),
    ).rejects.toThrow();
    await expect(svc.createTask(worker, w, imported)).rejects.toThrow();
    const [row, retry] = await Promise.all([
      svc.createImportedTask(owner, w, imported.importBatch, imported),
      svc.createImportedTask(owner, w, imported.importBatch, imported),
    ]);
    const report = await svc.saveImportJob(owner, w, imported.importBatch, {
      ...jobInput,
      expectedVersion: 1,
    });
    expect(report.rows[0]?.saved).toBe(true);
    expect((await svc.importJobs(owner, w))[0]?.id).toBe(imported.importBatch);
    expect((await svc.importJob(owner, w, imported.importBatch)).version).toBe(
      2,
    );
    const movedBefore = await svc.moveTask(owner, w, row.id, {
      standalone: true,
      beforeId: created.id,
      expectedVersion: row.version,
    });
    expect(Number(movedBefore.position)).toBeLessThan(Number(created.position));
    const movedAfter = await svc.moveTask(owner, w, row.id, {
      standalone: true,
      afterId: created.id,
      expectedVersion: movedBefore.version,
    });
    expect(Number(movedAfter.position)).toBeGreaterThan(
      Number(created.position),
    );
    await expect(
      svc.moveTask(owner, w, row.id, {
        standalone: true,
        beforeId: row.id,
        expectedVersion: movedAfter.version,
      }),
    ).rejects.toThrow();
    expect(row.id).toBe(retry.id);
    expect(row.progress).toBe(45);
    expect(row.status).toBe(TaskStatus.IN_PROGRESS);
    expect(await updates.countDocuments({ taskId: row.id })).toBe(3);
    await expect(
      svc.createTask(owner, w, {
        ...imported,
        importBatch: new Types.ObjectId().toHexString(),
      }),
    ).rejects.toThrow();
    await expect(
      svc.createTask(owner, w, {
        ...imported,
        clientRequestId: new Types.ObjectId().toHexString(),
      }),
    ).rejects.toThrow();
    expect(
      await tasks.countDocuments({
        workspaceId: w,
        externalId: imported.externalId,
      }),
    ).toBe(1);
    const t = created.id;
    const proof = [{ type: EvidenceType.LINK, url: 'https://example.com/pr' }];
    await svc.startTask(worker, w, t, 1, 'Start');
    await expect(svc.submit(worker, w, t, 2, 'Early', proof)).rejects.toThrow();
    await svc.updateProgress(worker, w, t, 2, 'Ready', 100);
    const sub = await svc.submit(worker, w, t, 3, 'Submit', proof);
    const decision = {
      expectedVersion: 4,
      updateId: sub.currentUpdateId!,
      verdict: ReviewVerdict.APPROVED,
      comment: 'OK',
    };
    await expect(svc.review(other, w, t, decision)).rejects.toThrow();
    await svc.workflow(worker, w, t, {
      action: 'withdraw',
      expectedVersion: 4,
      summary: 'Fix',
      progress: 90,
    });
    await svc.updateProgress(worker, w, t, 5, 'Fixed', 100);
    const again = await svc.submit(worker, w, t, 6, 'Again', proof);
    await svc.review(owner, w, t, {
      ...decision,
      expectedVersion: 7,
      updateId: again.currentUpdateId!,
    });
    const request = {
      action: 'request' as const,
      target: TaskStatus.IN_REVIEW as const,
      progress: 100,
      expectedVersion: 8,
      summary: 'Recheck',
    };
    const waiting = await svc.workflow(worker, w, t, request);
    expect(waiting.status).toBe(TaskStatus.DONE);
    await expect(
      svc.workflow(worker, w, t, { ...request, expectedVersion: 9 }),
    ).rejects.toThrow();
    await svc.workflow(worker, w, t, {
      action: 'cancel',
      expectedVersion: 9,
      summary: 'Cancel',
    });
    await svc.workflow(worker, w, t, { ...request, expectedVersion: 10 });
    const reviewed = await svc.workflow(owner, w, t, {
      action: 'approve',
      expectedVersion: 11,
      summary: 'Reopen',
    });
    expect(reviewed.currentUpdateId).not.toBe(again.currentUpdateId);
    expect(
      (await svc.getUpdate(owner, w, t, reviewed.currentUpdateId!)).snapshot
        ?.title,
    ).toBe('Test');
    await expect(
      svc.review(owner, w, t, { ...decision, expectedVersion: 12 }),
    ).rejects.toThrow();
    await svc.review(owner, w, t, {
      ...decision,
      expectedVersion: 12,
      updateId: reviewed.currentUpdateId!,
    });
    await svc.workflow(owner, w, t, {
      action: 'reopen',
      expectedVersion: 13,
      summary: 'Fix',
      target: TaskStatus.IN_PROGRESS,
      progress: 40,
    });
    const last = await updates
      .findOne({ taskId: t, taskVersion: 14 })
      .lean()
      .orFail();
    await tasks.updateOne(
      { _id: t },
      { $set: { pendingHistory: { update: last } } },
    );
    await updates.deleteOne({ _id: last._id });
    await module.get<MongooseTasksRepository>(TASKS_REPOSITORY).onModuleInit();
    expect(await updates.countDocuments({ taskId: t })).toBe(14);
    expect((await svc.getTask(worker, w, t)).progress).toBe(40);
    let current = await svc.getTask(worker, w, t);
    await svc.updateProgress(worker, w, t, current.version, 'Ready again', 100);
    current = await svc.getTask(worker, w, t);
    const reviseSubmission = await svc.submit(
      worker,
      w,
      t,
      current.version,
      'Review revisions',
      proof,
    );
    const returned = await svc.review(owner, w, t, {
      expectedVersion: reviseSubmission.version,
      updateId: reviseSubmission.currentUpdateId!,
      verdict: ReviewVerdict.CHANGES_REQUESTED,
      progress: 70,
      comment: 'Bổ sung kiểm thử',
    });
    expect(returned.status).toBe(TaskStatus.IN_PROGRESS);
    expect(returned.progress).toBe(70);
    expect(
      (await svc.getUpdate(worker, w, t, reviseSubmission.currentUpdateId!))
        .snapshot?.title,
    ).toBe('Test');
    await svc.updateProgress(worker, w, t, returned.version, 'Đã bổ sung', 100);
    current = await svc.getTask(worker, w, t);
    const finalSubmission = await svc.submit(
      worker,
      w,
      t,
      current.version,
      'Final',
      proof,
    );
    current = await svc.review(owner, w, t, {
      ...decision,
      expectedVersion: finalSubmission.version,
      updateId: finalSubmission.currentUpdateId!,
    });
    const rejectedRequest = await svc.workflow(worker, w, t, {
      action: 'request',
      target: TaskStatus.IN_PROGRESS,
      progress: 35,
      expectedVersion: current.version,
      summary: 'Cần làm thêm',
    });
    current = await svc.workflow(owner, w, t, {
      action: 'reject',
      expectedVersion: rejectedRequest.version,
      summary: 'Chưa cần mở lại',
    });
    expect(current.status).toBe(TaskStatus.DONE);
    expect(current.reopenRequest).toBeUndefined();
    const approvedRequest = await svc.workflow(worker, w, t, {
      action: 'request',
      target: TaskStatus.IN_PROGRESS,
      progress: 35,
      expectedVersion: current.version,
      summary: 'Cần bổ sung',
    });
    current = await svc.workflow(owner, w, t, {
      action: 'approve',
      expectedVersion: approvedRequest.version,
      summary: 'Đồng ý bổ sung',
    });
    expect(current.status).toBe(TaskStatus.IN_PROGRESS);
    expect(current.progress).toBe(35);
    await svc.updateProgress(
      worker,
      w,
      t,
      current.version,
      'Đủ minh chứng',
      100,
    );
    current = await svc.getTask(worker, w, t);
    const finished = await svc.submit(
      worker,
      w,
      t,
      current.version,
      'Complete',
      proof,
    );
    current = await svc.review(owner, w, t, {
      ...decision,
      expectedVersion: finished.version,
      updateId: finished.currentUpdateId!,
    });
    current = await svc.workflow(owner, w, t, {
      action: 'reopen',
      target: TaskStatus.IN_REVIEW,
      progress: 100,
      expectedVersion: current.version,
      summary: 'Duyệt lại trực tiếp',
    });
    expect(current.status).toBe(TaskStatus.IN_REVIEW);
    expect(
      (await svc.getUpdate(owner, w, t, current.currentUpdateId!)).snapshot
        ?.title,
    ).toBe('Test');
    const history = await svc.reviewHistory(owner, w);
    expect(
      history.some(
        (event) =>
          event.actor === owner.firebaseUid &&
          event.type === UpdateType.APPROVED,
      ),
    ).toBe(true);
    expect(history.some((event) => event.type === UpdateType.REOPENED)).toBe(
      true,
    );
    expect(
      history.every(
        (event) => event.type !== 'overdue' && event.type !== 'member_joined',
      ),
    ).toBe(true);
    expect(await svc.reviewHistory(other, w)).toHaveLength(0);
    const notifications = await svc.notifications(owner, w);
    expect(notifications.some((n) => n.taskId === t && !n.read)).toBe(true);
    await svc.readNotifications(owner, w, notifications[0]!.id);
    expect(
      (await svc.notifications(owner, w)).find(
        (n) => n.id === notifications[0]!.id,
      )?.read,
    ).toBe(true);
    await svc.readNotifications(owner, w);
    expect((await svc.notifications(owner, w)).every((n) => n.read)).toBe(true);
    expect((await svc.notifications(worker, w)).some((n) => !n.read)).toBe(
      true,
    );
    expect(
      (await svc.notifications(other, w)).filter((n) => n.taskId !== ''),
    ).toHaveLength(0);
    await expect(
      svc.readNotifications(other, w, notifications[0]!.id),
    ).rejects.toThrow();
  } finally {
    await module.close();
    await server.stop();
  }
}, 60000);
