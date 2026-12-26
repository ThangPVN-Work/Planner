import {
  TaskStatus,
  UserRole,
  UserStatus,
} from '../../../common/domain/planner.enum.js';
import type {
  Task,
  Topic,
  User,
} from '../../../common/domain/planner.types.js';
import { buildWorkspaceGraph } from './workspace-graph.js';

describe('buildWorkspaceGraph', () => {
  const now = new Date('2026-12-17T12:00:00.000Z');
  const workspace = { id: 'ws-1', name: 'Product Core' };

  const topics: Topic[] = [
    {
      id: 'top-1',
      workspaceId: 'ws-1',
      title: 'Backend API',
      position: 'a0',
      creator: 'u-1',
      createdAt: now,
      updatedAt: now,
    },
  ];

  const members: User[] = [
    {
      id: 'u-1',
      firebaseUid: 'fb-1',
      email: 'alice@planner.dev',
      displayName: 'Alice Nguyen',
      role: UserRole.USER,
      status: UserStatus.ACTIVE,
      workspace_owner: ['ws-1'],
      workspace_member: ['ws-1'],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'u-2',
      firebaseUid: 'fb-2',
      email: 'bob@planner.dev',
      displayName: 'Bob Tran',
      role: UserRole.USER,
      status: UserStatus.ACTIVE,
      workspace_owner: [],
      workspace_member: ['ws-1'],
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'u-3',
      firebaseUid: 'fb-3',
      email: 'idle@planner.dev',
      displayName: 'Idle Member',
      role: UserRole.USER,
      status: UserStatus.ACTIVE,
      workspace_owner: [],
      workspace_member: ['ws-1'],
      createdAt: now,
      updatedAt: now,
    },
  ];

  const tasks: Task[] = [
    {
      id: 'task-1',
      workspaceId: 'ws-1',
      topicId: 'top-1',
      key: 'CORE-1',
      title: 'Design Graph Endpoint',
      description: {},
      creator: 'u-1',
      assignee: ['u-1'],
      mentions: ['u-2'],
      status: TaskStatus.IN_PROGRESS,
      progress: 60,
      dueAt: new Date('2026-12-16T12:00:00.000Z'), // overdue
      position: 'a0',
      version: 1,
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'task-2',
      workspaceId: 'ws-1',
      key: 'CORE-2',
      title: 'Standalone Cleanup',
      description: {},
      creator: 'u-1',
      assignee: ['u-2'],
      mentions: [],
      status: TaskStatus.DONE,
      progress: 100,
      dueAt: new Date('2026-12-16T12:00:00.000Z'), // done, not overdue
      position: 'a1',
      version: 1,
      createdAt: now,
      updatedAt: now,
    },
  ];

  it('builds topic, task, and connected member nodes with edges and stats', () => {
    const graph = buildWorkspaceGraph({
      workspace,
      topics,
      tasks,
      members,
      now,
    });

    expect(graph.workspaceId).toBe('ws-1');
    expect(graph.workspaceName).toBe('Product Core');
    expect(graph.stats).toEqual({
      totalTopics: 2,
      totalTasks: 2,
      totalMembers: 2,
      totalEdges: 5,
      overdueTasks: 1,
      completedTasks: 1,
    });

    expect(graph.nodes.map((n) => n.id)).toEqual([
      'topic:top-1',
      'topic:standalone',
      'task:task-1',
      'task:task-2',
      'member:u-1',
      'member:u-2',
    ]);

    expect(
      graph.edges.map((e) => `${e.kind}:${e.source}->${e.target}`),
    ).toEqual([
      'CONTAINS:topic:top-1->task:task-1',
      'ASSIGNED_TO:task:task-1->member:u-1',
      'MENTIONS:task:task-1->member:u-2',
      'CONTAINS:topic:standalone->task:task-2',
      'ASSIGNED_TO:task:task-2->member:u-2',
    ]);
  });
});
