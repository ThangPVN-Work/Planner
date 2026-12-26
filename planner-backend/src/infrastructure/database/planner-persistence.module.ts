import { Global, Module } from '@nestjs/common';
import { MongooseModule } from '@nestjs/mongoose';
import {
  AssetSchema,
  ImportJobSchema,
  InvitationSchema,
  MODEL_NAMES,
  ReviewSchema,
  TaskSchema,
  TopicSchema,
  UpdateSchema,
  UserSchema,
  WorkspaceSchema,
} from './planner.schemas.js';

@Global()
@Module({
  imports: [
    MongooseModule.forFeature([
      { name: MODEL_NAMES.USER, schema: UserSchema },
      { name: MODEL_NAMES.WORKSPACE, schema: WorkspaceSchema },
      { name: MODEL_NAMES.INVITATION, schema: InvitationSchema },
      { name: MODEL_NAMES.TOPIC, schema: TopicSchema },
      { name: MODEL_NAMES.TASK, schema: TaskSchema },
      { name: MODEL_NAMES.UPDATE, schema: UpdateSchema },
      { name: MODEL_NAMES.REVIEW, schema: ReviewSchema },
      { name: MODEL_NAMES.ASSET, schema: AssetSchema },
      { name: MODEL_NAMES.IMPORT_JOB, schema: ImportJobSchema },
    ]),
  ],
  exports: [MongooseModule],
})
export class PlannerPersistenceModule {}
