import { ApiErrorCode } from '../../../common/domain/planner.enum.js';
import { PlannerError } from '../../../common/domain/planner-error.js';
import { DocumentInspector } from './document-inspector.js';

describe('DocumentInspector', () => {
  const inspector = new DocumentInspector();

  it('preserves the document and extracts unique member and asset references', () => {
    const document = {
      format: 'disnote-document',
      schemaVersion: 1,
      id: 'doc-1',
      blocks: [
        {
          id: 'mention-1',
          type: 'mention',
          props: { entityId: '000000000000000000000001' },
        },
        {
          id: 'mention-2',
          type: 'mention',
          props: { entityId: '000000000000000000000001' },
        },
        {
          id: 'image-1',
          type: 'image',
          props: { assetId: '000000000000000000000002' },
        },
      ],
      metadata: {
        createdAt: '2026-12-03T00:00:00.000Z',
        updatedAt: '2026-12-03T00:00:00.000Z',
      },
    };

    const result = inspector.inspect(document);

    expect(result.document).toEqual(document);
    expect(result.mentions).toEqual(['000000000000000000000001']);
    expect(result.assets).toEqual(['000000000000000000000002']);
  });

  it('rejects unsupported executable URL schemes', () => {
    expect(() =>
      inspector.inspect({
        format: 'disnote-document',
        schemaVersion: 1,
        id: 'doc-1',
        blocks: [{ type: 'link', props: { url: 'javascript:alert(1)' } }],
        metadata: {},
      }),
    ).toThrow(PlannerError);
  });

  it('rejects future document schema versions', () => {
    try {
      inspector.inspect({
        format: 'disnote-document',
        schemaVersion: 2,
        id: 'doc-1',
        blocks: [],
        metadata: {},
      });
      throw new Error('Expected inspect to throw');
    } catch (error: unknown) {
      expect(error).toBeInstanceOf(PlannerError);
      expect((error as PlannerError).code).toBe(ApiErrorCode.DOCUMENT);
    }
  });
});
