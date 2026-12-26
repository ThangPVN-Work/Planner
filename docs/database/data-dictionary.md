# Data dictionary — Planner embedded

ObjectId là tham chiếu logic; ? = optional/omitted, không lưu null. Array workspace/assignee chỉ chứa ID.

## users

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| firebaseUid | string | yes |  |
| email | string | yes |  |
| displayName | string | yes |  |
| role | string | yes | admin, user |
| status | string | yes | active, suspended |
| workspace_owner | array <objectId> | yes |  -> workspaces |
| workspace_member | array <objectId> | yes |  -> workspaces |
| createdAt | date | yes |  |
| updatedAt | date | yes |  |

Indexes: `[{"key": {"firebaseUid": 1}, "options": {"unique": true}}, {"key": {"workspace_owner": 1}, "options": {}}, {"key": {"workspace_member": 1}, "options": {}}]`

## workspaces

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| name | string | yes |  |
| taskPrefix | string | yes |  |
| joinCode | string | no |  |
| joinCodeExpiresAt | date | no |  |
| nextTaskNumber | int | yes |  |
| version | int | yes |  |
| repositories | array <object> | yes |  |
| repositories[].githubId | string | yes |  |
| repositories[].fullName | string | yes |  |
| repositories[].installationId | string | yes |  |
| createdAt | date | yes |  |
| updatedAt | date | yes |  |

Indexes: `[{"key": {"taskPrefix": 1}, "options": {"unique": true}}, {"key": {"joinCode": 1}, "options": {"unique": true, "partialFilterExpression": {"joinCode": {"$type": "string"}}}}]`

## workspace_invitations

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| workspaceId | objectId | yes |  -> workspaces |
| email | string | yes |  |
| tokenHash | string | yes |  |
| creator | objectId | yes |  -> users |
| status | string | yes | pending, accepted, revoked, expired |
| expiresAt | date | yes |  |
| createdAt | date | yes |  |

Indexes: `[{"key": {"tokenHash": 1}, "options": {"unique": true}}, {"key": {"workspaceId": 1, "email": 1}, "options": {"unique": true, "partialFilterExpression": {"status": "pending"}}}, {"key": {"status": 1, "expiresAt": 1}, "options": {}}]`

## topics

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| workspaceId | objectId | yes |  -> workspaces |
| title | string | yes |  |
| position | decimal | yes |  |
| creator | objectId | yes |  -> users |
| createdAt | date | yes |  |
| updatedAt | date | yes |  |

Indexes: `[{"key": {"workspaceId": 1, "position": 1, "_id": 1}, "options": {}}]`

## tasks

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| workspaceId | objectId | yes |  -> workspaces |
| topicId | objectId | no |  -> topics |
| key | string | yes |  |
| title | string | yes |  |
| description | object | yes |  |
| description.format | string | yes | disnote-document |
| description.schemaVersion | int | yes | 1 |
| description.id | string | yes |  |
| description.blocks | array <object> | yes |  |
| description.metadata | object | yes |  |
| description.metadata.createdAt | string | yes |  |
| description.metadata.updatedAt | string | yes |  |
| description.metadata.title | string | no |  |
| description.metadata.description | string | no |  |
| description.metadata.locale | string | no | vi, en |
| description.metadata.createdBy | string | no |  |
| description.metadata.tags | array <string> | no |  |
| description.metadata.attributes | object | no |  |
| creator | objectId | yes |  -> users |
| assignee | array <objectId> | yes |  -> users |
| mentions | array <objectId> | yes |  -> users |
| status | string | yes | todo, in_progress, in_review, done |
| progress | int | yes |  |
| dueAt | date | yes |  |
| position | decimal | yes |  |
| version | int | yes |  |
| currentUpdateId | objectId | no |  -> task_updates |
| createdAt | date | yes |  |
| updatedAt | date | yes |  |

Indexes: `[{"key": {"key": 1}, "options": {"unique": true}}, {"key": {"workspaceId": 1, "topicId": 1, "status": 1, "position": 1, "_id": 1}, "options": {}}, {"key": {"workspaceId": 1, "assignee": 1, "status": 1}, "options": {}}, {"key": {"workspaceId": 1, "status": 1, "dueAt": 1}, "options": {}}, {"key": {"workspaceId": 1, "createdAt": -1, "_id": -1}, "options": {}}, {"key": {"workspaceId": 1, "title": "text"}, "options": {}}]`

## task_updates

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| taskId | objectId | yes |  -> tasks |
| task_updater | objectId | yes |  -> users |
| update_type | string | yes | created, started, progress, submission, review_commented, approved, changes_requested, edited, moved, assigned, reopened |
| status | string | yes | todo, in_progress, in_review, done |
| progress | int | yes |  |
| summary | string | yes |  |
| taskVersion | int | yes |  |
| mentions | array <objectId> | yes |  -> users |
| evidence | array <object> | no |  |
| snapshot | object | no |  |
| snapshot.title | string | yes |  |
| snapshot.description | object | yes |  |
| snapshot.description.format | string | yes | disnote-document |
| snapshot.description.schemaVersion | int | yes | 1 |
| snapshot.description.id | string | yes |  |
| snapshot.description.blocks | array <object> | yes |  |
| snapshot.description.metadata | object | yes |  |
| snapshot.description.metadata.createdAt | string | yes |  |
| snapshot.description.metadata.updatedAt | string | yes |  |
| snapshot.description.metadata.title | string | no |  |
| snapshot.description.metadata.description | string | no |  |
| snapshot.description.metadata.locale | string | no | vi, en |
| snapshot.description.metadata.createdBy | string | no |  |
| snapshot.description.metadata.tags | array <string> | no |  |
| snapshot.description.metadata.attributes | object | no |  |
| snapshot.assignee | array <objectId> | yes |  -> users |
| snapshot.mentions | array <objectId> | yes |  -> users |
| changes | object | no |  |
| createdAt | date | yes |  |

Indexes: `[{"key": {"taskId": 1, "taskVersion": 1}, "options": {"unique": true}}]`

## task_reviews

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| taskId | objectId | yes |  -> tasks |
| updateId | objectId | yes |  -> task_updates |
| creator | objectId | yes |  -> users |
| verdict | string | yes | comment, approved, changes_requested |
| comment | string | yes |  |
| createdAt | date | yes |  |

Indexes: `[{"key": {"updateId": 1, "createdAt": 1}, "options": {}}]`

## assets

| Field | BSON | Required | Ref / enum |
|---|---|---|---|
| _id | objectId | yes |  |
| taskId | objectId | yes |  -> tasks |
| creator | objectId | yes |  -> users |
| objectKey | string | yes |  |
| fileName | string | yes |  |
| mimeType | string | yes |  |
| byteSize | long | yes |  |
| createdAt | date | yes |  |

Indexes: `[{"key": {"objectKey": 1}, "options": {"unique": true}}, {"key": {"taskId": 1}, "options": {}}]`
