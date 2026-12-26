import { TaskStatus } from '../../../common/domain/planner.enum.js';
import type {
  Task,
  Topic,
  User,
  Workspace,
} from '../../../common/domain/planner.types.js';

const GRAPH_LABELS = {
  UNGROUPED: 'Chưa phân nhóm',
  STANDALONE: 'Standalone',
} as const;

export type GraphNodeKind = 'TOPIC' | 'TASK' | 'MEMBER';
export type GraphEdgeKind = 'CONTAINS' | 'ASSIGNED_TO' | 'MENTIONS';

export interface WorkspaceGraphNode {
  id: string;
  entityId: string;
  kind: GraphNodeKind;
  label: string;
  subtitle?: string;
  status?: TaskStatus;
  progress?: number;
  dueAt?: string;
  overdue?: boolean;
  taskCount?: number;
  topicId?: string;
}

export interface WorkspaceGraphEdge {
  id: string;
  source: string;
  target: string;
  kind: GraphEdgeKind;
}

export interface WorkspaceGraphStats {
  totalTopics: number;
  totalTasks: number;
  totalMembers: number;
  totalEdges: number;
  overdueTasks: number;
  completedTasks: number;
}

export interface WorkspaceGraph {
  workspaceId: string;
  workspaceName: string;
  nodes: WorkspaceGraphNode[];
  edges: WorkspaceGraphEdge[];
  stats: WorkspaceGraphStats;
}

export interface BuildWorkspaceGraphInput {
  workspace: Pick<Workspace, 'id' | 'name'>;
  topics: Topic[];
  tasks: Task[];
  members: Array<Pick<User, 'id' | 'displayName' | 'email'>>;
  now: Date;
}

const STANDALONE_TOPIC_ID = 'standalone';

export function buildWorkspaceGraph(
  input: BuildWorkspaceGraphInput,
): WorkspaceGraph {
  const { workspace, topics, tasks, members, now } = input;
  const memberById = new Map(members.map((member) => [member.id, member]));
  const topicIds = new Set(topics.map((topic) => topic.id));

  const topicTasks = new Map<string, Task[]>();
  for (const topic of topics) {
    topicTasks.set(topic.id, []);
  }

  const standaloneTasks: Task[] = [];
  for (const task of tasks) {
    if (task.topicId && topicIds.has(task.topicId)) {
      topicTasks.get(task.topicId)!.push(task);
    } else {
      standaloneTasks.push(task);
    }
  }

  const nodes: WorkspaceGraphNode[] = [];
  const edges: WorkspaceGraphEdge[] = [];

  for (const topic of topics) {
    const group = topicTasks.get(topic.id) ?? [];
    const avgProgress =
      group.length === 0
        ? 0
        : Math.round(
            group.reduce((sum, item) => sum + item.progress, 0) / group.length,
          );
    nodes.push({
      id: `topic:${topic.id}`,
      entityId: topic.id,
      kind: 'TOPIC',
      label: topic.title,
      subtitle: 'Topic',
      progress: avgProgress,
      taskCount: group.length,
    });
  }

  if (standaloneTasks.length > 0) {
    const avgProgress = Math.round(
      standaloneTasks.reduce((sum, item) => sum + item.progress, 0) /
        standaloneTasks.length,
    );
    nodes.push({
      id: `topic:${STANDALONE_TOPIC_ID}`,
      entityId: STANDALONE_TOPIC_ID,
      kind: 'TOPIC',
      label: GRAPH_LABELS.UNGROUPED,
      subtitle: GRAPH_LABELS.STANDALONE,
      progress: avgProgress,
      taskCount: standaloneTasks.length,
    });
  }

  const memberTaskCounts = new Map<string, number>();
  const connectedMemberIds = new Set<string>();
  let overdueTasks = 0;
  let completedTasks = 0;

  for (const task of tasks) {
    const isDone = task.status === TaskStatus.DONE;
    const isOverdue = !isDone && task.dueAt.getTime() < now.getTime();
    if (isDone) completedTasks += 1;
    if (isOverdue) overdueTasks += 1;

    const resolvedTopicId =
      task.topicId && topicIds.has(task.topicId)
        ? task.topicId
        : STANDALONE_TOPIC_ID;
    const taskNodeId = `task:${task.id}`;
    const topicNodeId = `topic:${resolvedTopicId}`;

    nodes.push({
      id: taskNodeId,
      entityId: task.id,
      kind: 'TASK',
      label: task.title,
      subtitle: task.key,
      status: task.status,
      progress: task.progress,
      dueAt: task.dueAt.toISOString(),
      overdue: isOverdue,
      topicId: resolvedTopicId,
    });

    edges.push({
      id: `edge:contains:${topicNodeId}->${taskNodeId}`,
      source: topicNodeId,
      target: taskNodeId,
      kind: 'CONTAINS',
    });

    const assignedSet = new Set(task.assignee);
    for (const memberId of assignedSet) {
      if (!memberById.has(memberId)) continue;
      connectedMemberIds.add(memberId);
      memberTaskCounts.set(memberId, (memberTaskCounts.get(memberId) ?? 0) + 1);
      edges.push({
        id: `edge:assigned:${taskNodeId}->member:${memberId}`,
        source: taskNodeId,
        target: `member:${memberId}`,
        kind: 'ASSIGNED_TO',
      });
    }

    for (const memberId of new Set(task.mentions)) {
      if (assignedSet.has(memberId) || !memberById.has(memberId)) continue;
      connectedMemberIds.add(memberId);
      edges.push({
        id: `edge:mentions:${taskNodeId}->member:${memberId}`,
        source: taskNodeId,
        target: `member:${memberId}`,
        kind: 'MENTIONS',
      });
    }
  }

  for (const member of members) {
    if (!connectedMemberIds.has(member.id)) continue;
    nodes.push({
      id: `member:${member.id}`,
      entityId: member.id,
      kind: 'MEMBER',
      label: member.displayName,
      subtitle: member.email,
      taskCount: memberTaskCounts.get(member.id) ?? 0,
    });
  }

  return {
    workspaceId: workspace.id,
    workspaceName: workspace.name,
    nodes,
    edges,
    stats: {
      totalTopics: topics.length + (standaloneTasks.length > 0 ? 1 : 0),
      totalTasks: tasks.length,
      totalMembers: connectedMemberIds.size,
      totalEdges: edges.length,
      overdueTasks,
      completedTasks,
    },
  };
}
