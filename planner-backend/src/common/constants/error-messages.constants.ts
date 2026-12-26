/** Internal diagnostics. API consumers branch on ApiErrorCode, never this text. */
export const PersistenceErrorMessage = {
  WRITE_RECOVERY_FAILED: 'Write recovery failed',
  TOPIC_INSERT_FAILED: 'Topic insert did not return a document',
  TASK_INSERT_FAILED: 'Task insert did not return a document',
  WORKSPACE_KEY_ALLOCATION_FAILED:
    'Workspace not found while allocating task key',
  JOIN_CODE_ALLOCATION_FAILED: 'Unable to allocate a join code',
  MISSING_ACTIVE_OWNER: 'Missing active owner',
  WORKSPACE_INSERT_FAILED: 'Workspace insert did not return a document',
  MISSING_ACTIVE_MEMBER: 'Missing active member',
  OWNER_PROMOTION_FAILED: 'Owner promotion failed',
  OWNER_TRANSFER_FAILED: 'Owner transfer failed',
  INVITATION_INSERT_FAILED: 'Invitation insert did not return a document',
} as const;
