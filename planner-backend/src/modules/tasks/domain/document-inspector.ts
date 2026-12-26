import { Buffer } from 'node:buffer';
import { LIMITS, PATTERN } from '../../../common/domain/planner.constants.js';
import {
  ApiErrorCode,
  DocumentFormat,
} from '../../../common/domain/planner.enum.js';
import { PlannerError, ensure } from '../../../common/domain/planner-error.js';
import type { DocumentValue } from '../../../common/domain/planner.types.js';

export interface InspectedDocument {
  document: DocumentValue;
  mentions: string[];
  assets: string[];
}

export class DocumentInspector {
  inspect(input: unknown): InspectedDocument {
    ensure(this.isRecord(input), ApiErrorCode.DOCUMENT, 422);
    const encoded = JSON.stringify(input);
    ensure(
      Buffer.byteLength(encoded, 'utf8') <= LIMITS.DOCUMENT_BYTES,
      ApiErrorCode.LIMIT,
      413,
    );
    ensure(
      input.format === DocumentFormat.DISNOTE && input.schemaVersion === 1,
      ApiErrorCode.DOCUMENT,
      422,
    );
    ensure(
      typeof input.id === 'string' &&
        input.id.length > 0 &&
        Array.isArray(input.blocks) &&
        this.isRecord(input.metadata),
      ApiErrorCode.DOCUMENT,
      422,
    );
    ensure(
      input.blocks.length <= LIMITS.DOCUMENT_BLOCKS,
      ApiErrorCode.LIMIT,
      413,
    );

    const mentions = new Set<string>();
    const assets = new Set<string>();
    const queue: Array<{ value: unknown; depth: number }> = [
      { value: input, depth: 0 },
    ];
    let nodes = 0;

    while (queue.length > 0) {
      const current = queue.pop();
      if (!current) break;
      nodes += 1;
      if (nodes > LIMITS.DOCUMENT_NODES) {
        throw new PlannerError(ApiErrorCode.LIMIT, 413);
      }
      if (current.depth > LIMITS.DOCUMENT_DEPTH) {
        throw new PlannerError(ApiErrorCode.LIMIT, 413);
      }
      if (Array.isArray(current.value)) {
        for (const value of current.value) {
          queue.push({ value, depth: current.depth + 1 });
        }
        continue;
      }
      if (!this.isRecord(current.value)) continue;

      this.collectReferences(current.value, mentions, assets);
      for (const value of Object.values(current.value)) {
        if (typeof value === 'string') this.assertSafeUrl(value);
        if (typeof value === 'object' && value !== null) {
          queue.push({ value, depth: current.depth + 1 });
        }
      }
    }

    return {
      document: input as DocumentValue,
      mentions: [...mentions],
      assets: [...assets],
    };
  }

  private collectReferences(
    value: Record<string, unknown>,
    mentions: Set<string>,
    assets: Set<string>,
  ): void {
    if (!this.isRecord(value.props)) return;
    const type = value.type;
    const props = value.props;
    const mentionId = props.entityId ?? props.userId;
    if (
      type === 'mention' &&
      typeof mentionId === 'string' &&
      PATTERN.ID.test(mentionId)
    ) {
      mentions.add(mentionId);
    }
    if (
      type === 'image' &&
      typeof props.assetId === 'string' &&
      PATTERN.ID.test(props.assetId)
    ) {
      assets.add(props.assetId);
    }
  }

  private assertSafeUrl(value: string): void {
    if (!/^[a-z][a-z\d+.-]*:/i.test(value)) return;
    let protocol: string;
    try {
      protocol = new URL(value).protocol;
    } catch {
      throw new PlannerError(ApiErrorCode.DOCUMENT, 422);
    }
    ensure(
      protocol === 'https:' || protocol === 'http:' || protocol === 'mailto:',
      ApiErrorCode.DOCUMENT,
      422,
    );
  }

  private isRecord(value: unknown): value is Record<string, unknown> {
    return typeof value === 'object' && value !== null && !Array.isArray(value);
  }
}
