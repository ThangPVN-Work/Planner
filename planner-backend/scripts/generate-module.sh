#!/usr/bin/env bash

set -Eeuo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly MODULE_ROOT="src/modules"

usage() {
  cat <<'EOF'
Usage:
  ./scripts/generate-module.sh <module-name> [--dry-run]

Examples:
  ./scripts/generate-module.sh tasks
  ./scripts/generate-module.sh task-comments --dry-run

Rules:
  - Run this command from the NestJS project root.
  - module-name must use kebab-case, for example: tasks or task-comments.
  - The command never overwrites an existing module directory.
EOF
}

die() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

to_pascal_case() {
  local input="$1"
  local output=""
  local part

  IFS='-' read -ra parts <<< "$input"
  for part in "${parts[@]}"; do
    output+="${part^}"
  done

  printf '%s' "$output"
}

to_constant_case() {
  printf '%s' "$1" | tr '[:lower:]-' '[:upper:]_'
}

singularize() {
  local input="$1"

  case "$input" in
    *ies) printf '%sy' "${input%ies}" ;;
    *sses) printf '%s' "${input%es}" ;;
    *s) printf '%s' "${input%s}" ;;
    *) printf '%s' "$input" ;;
  esac
}

write_file() {
  local path="$1"
  local content="$2"

  if [[ "$DRY_RUN" == "true" ]]; then
    printf '[dry-run] create %s\n' "$path"
    return
  fi

  mkdir -p "$(dirname "$path")"
  printf '%s\n' "$content" > "$path"
  printf 'created %s\n' "$path"
}

write_file_if_missing() {
  local path="$1"
  local content="$2"

  if [[ -e "$path" ]]; then
    printf 'skipped %s (already exists)\n' "$path"
    return
  fi

  write_file "$path" "$content"
}

[[ $# -ge 1 ]] || {
  usage
  exit 1
}

MODULE_NAME="$1"
DRY_RUN="false"

if [[ $# -ge 2 ]]; then
  [[ "$2" == "--dry-run" ]] || die "Unknown option: $2"
  DRY_RUN="true"
fi

[[ $# -le 2 ]] || die "Too many arguments."
[[ "$MODULE_NAME" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] || \
  die "module-name must use kebab-case, for example: tasks or task-comments."
[[ -f "package.json" && -d "src" ]] || \
  die "Run $SCRIPT_NAME from the NestJS project root."

MODULE_DIR="$MODULE_ROOT/$MODULE_NAME"
[[ ! -e "$MODULE_DIR" ]] || die "$MODULE_DIR already exists; nothing was overwritten."

ENTITY_FILE="$(singularize "$MODULE_NAME")"
MODULE_CLASS="$(to_pascal_case "$MODULE_NAME")"
ENTITY_CLASS="$(to_pascal_case "$ENTITY_FILE")"
MODULE_CONSTANT="$(to_constant_case "$MODULE_NAME")"

write_file_if_missing "src/common/domain/transaction-context.ts" "export interface TransactionContext {
  readonly nativeSession: unknown;
}"

write_file_if_missing "src/common/application/unit-of-work.ts" "import type { TransactionContext } from '../domain/transaction-context.js';

export interface UnitOfWork {
  execute<T>(
    work: (context: TransactionContext) => Promise<T>,
  ): Promise<T>;
}"

write_file "$MODULE_DIR/domain/entities/$ENTITY_FILE.entity.ts" "export class ${ENTITY_CLASS}Entity {
  constructor(
    public readonly id: string,
    public name: string,
    public readonly createdAt: Date,
    public updatedAt: Date,
  ) {}
}"

write_file "$MODULE_DIR/domain/repositories/$ENTITY_FILE.repository.ts" "import type { TransactionContext } from '../../../../common/domain/transaction-context.js';
import type { ${ENTITY_CLASS}Entity } from '../entities/$ENTITY_FILE.entity.js';

export interface ${ENTITY_CLASS}Repository {
  create(
    entity: ${ENTITY_CLASS}Entity,
    transaction?: TransactionContext,
  ): Promise<${ENTITY_CLASS}Entity>;
  findById(
    id: string,
    transaction?: TransactionContext,
  ): Promise<${ENTITY_CLASS}Entity | null>;
}"

write_file "$MODULE_DIR/constants/$MODULE_NAME.tokens.ts" "export const ${MODULE_CONSTANT}_TOKENS = {
  REPOSITORY: Symbol('${MODULE_CONSTANT}_REPOSITORY'),
} as const;"

write_file "$MODULE_DIR/presentation/dto/create-$ENTITY_FILE.dto.ts" "import { IsNotEmpty, IsString, MaxLength } from 'class-validator';

export class Create${ENTITY_CLASS}Dto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  name!: string;
}"

write_file "$MODULE_DIR/application/use-cases/create-$ENTITY_FILE.use-case.ts" "import { Inject, Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { ${MODULE_CONSTANT}_TOKENS } from '../../constants/$MODULE_NAME.tokens.js';
import { ${ENTITY_CLASS}Entity } from '../../domain/entities/$ENTITY_FILE.entity.js';
import type { ${ENTITY_CLASS}Repository } from '../../domain/repositories/$ENTITY_FILE.repository.js';

export type Create${ENTITY_CLASS}Command = {
  name: string;
};

@Injectable()
export class Create${ENTITY_CLASS}UseCase {
  constructor(
    @Inject(${MODULE_CONSTANT}_TOKENS.REPOSITORY)
    private readonly repository: ${ENTITY_CLASS}Repository,
  ) {}

  async execute(command: Create${ENTITY_CLASS}Command): Promise<${ENTITY_CLASS}Entity> {
    const now = new Date();
    const entity = new ${ENTITY_CLASS}Entity(
      randomUUID(),
      command.name,
      now,
      now,
    );

    return this.repository.create(entity);
  }
}"

write_file "$MODULE_DIR/infrastructure/persistence/mongoose/schemas/$ENTITY_FILE.schema.ts" "import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { HydratedDocument } from 'mongoose';

export type ${ENTITY_CLASS}Document = HydratedDocument<${ENTITY_CLASS}MongoDocument>;

@Schema({
  collection: '$MODULE_NAME',
  timestamps: true,
  versionKey: false,
})
export class ${ENTITY_CLASS}MongoDocument {
  @Prop({ type: String })
  _id!: string;

  @Prop({ required: true, trim: true, maxlength: 200 })
  name!: string;

  createdAt!: Date;
  updatedAt!: Date;
}

export const ${ENTITY_CLASS}Schema = SchemaFactory.createForClass(
  ${ENTITY_CLASS}MongoDocument,
);"

write_file "$MODULE_DIR/infrastructure/persistence/mongoose/$MODULE_NAME.mongo.repository.ts" "import { Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import type { ClientSession, Model } from 'mongoose';
import type { TransactionContext } from '../../../../../common/domain/transaction-context.js';
import { ${ENTITY_CLASS}Entity } from '../../../domain/entities/$ENTITY_FILE.entity.js';
import type { ${ENTITY_CLASS}Repository } from '../../../domain/repositories/$ENTITY_FILE.repository.js';
import {
  ${ENTITY_CLASS}MongoDocument,
  type ${ENTITY_CLASS}Document,
} from './schemas/$ENTITY_FILE.schema.js';

function getSession(
  transaction?: TransactionContext,
): ClientSession | undefined {
  return transaction?.nativeSession as ClientSession | undefined;
}

@Injectable()
export class ${MODULE_CLASS}MongoRepository implements ${ENTITY_CLASS}Repository {
  constructor(
    @InjectModel(${ENTITY_CLASS}MongoDocument.name)
    private readonly model: Model<${ENTITY_CLASS}Document>,
  ) {}

  async create(
    entity: ${ENTITY_CLASS}Entity,
    transaction?: TransactionContext,
  ): Promise<${ENTITY_CLASS}Entity> {
    const [document] = await this.model.create(
      [
        {
          _id: entity.id,
          name: entity.name,
          createdAt: entity.createdAt,
          updatedAt: entity.updatedAt,
        },
      ],
      { session: getSession(transaction) },
    );

    return new ${ENTITY_CLASS}Entity(
      document.id,
      document.name,
      document.createdAt,
      document.updatedAt,
    );
  }

  async findById(
    id: string,
    transaction?: TransactionContext,
  ): Promise<${ENTITY_CLASS}Entity | null> {
    const query = this.model.findById(id).lean();
    const session = getSession(transaction);
    if (session) query.session(session);

    const document = await query.exec();
    if (!document) return null;

    return new ${ENTITY_CLASS}Entity(
      document._id.toString(),
      document.name,
      document.createdAt,
      document.updatedAt,
    );
  }
}"

write_file "$MODULE_DIR/presentation/controllers/$MODULE_NAME.controller.ts" "import { Body, Controller, Post } from '@nestjs/common';
import { Create${ENTITY_CLASS}UseCase } from '../../application/use-cases/create-$ENTITY_FILE.use-case.js';
import { Create${ENTITY_CLASS}Dto } from '../dto/create-$ENTITY_FILE.dto.js';

@Controller('$MODULE_NAME')
export class ${MODULE_CLASS}Controller {
  constructor(private readonly create${ENTITY_CLASS}: Create${ENTITY_CLASS}UseCase) {}

  @Post()
  create(@Body() dto: Create${ENTITY_CLASS}Dto) {
    return this.create${ENTITY_CLASS}.execute(dto);
  }
}"

write_file "$MODULE_DIR/$MODULE_NAME.module.ts" "import { Module } from '@nestjs/common';
import { MongooseModule } from '@nestjs/mongoose';
import { Create${ENTITY_CLASS}UseCase } from './application/use-cases/create-$ENTITY_FILE.use-case.js';
import { ${MODULE_CONSTANT}_TOKENS } from './constants/$MODULE_NAME.tokens.js';
import { ${MODULE_CLASS}MongoRepository } from './infrastructure/persistence/mongoose/$MODULE_NAME.mongo.repository.js';
import {
  ${ENTITY_CLASS}MongoDocument,
  ${ENTITY_CLASS}Schema,
} from './infrastructure/persistence/mongoose/schemas/$ENTITY_FILE.schema.js';
import { ${MODULE_CLASS}Controller } from './presentation/controllers/$MODULE_NAME.controller.js';

@Module({
  imports: [
    MongooseModule.forFeature([
      { name: ${ENTITY_CLASS}MongoDocument.name, schema: ${ENTITY_CLASS}Schema },
    ]),
  ],
  controllers: [${MODULE_CLASS}Controller],
  providers: [
    Create${ENTITY_CLASS}UseCase,
    {
      provide: ${MODULE_CONSTANT}_TOKENS.REPOSITORY,
      useClass: ${MODULE_CLASS}MongoRepository,
    },
  ],
})
export class ${MODULE_CLASS}Module {}"

write_file "$MODULE_DIR/index.ts" "export { ${MODULE_CLASS}Module } from './$MODULE_NAME.module.js';"

printf '\nModule generated at %s\n' "$MODULE_DIR"
printf 'Next steps:\n'
printf '  1. Replace the example name field with the real domain fields.\n'
printf '  2. Import %sModule into src/app.module.ts.\n' "$MODULE_CLASS"
printf '  3. Run npm run format, npm run lint, npm test, npm run build.\n'
