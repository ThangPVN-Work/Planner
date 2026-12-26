export const CACHE_KEYS = {
  task: (taskId: string) => `planner:v1:task:${taskId}`,
  workspaceBoard: (workspaceId: string) =>
    `planner:v1:workspace:${workspaceId}:board`,
  githubRepository: (repositoryId: string) =>
    `planner:v1:github:repository:${repositoryId}`,
} as const;
