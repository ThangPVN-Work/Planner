import 'package:flutter_test/flutter_test.dart';
import 'package:planner_frontend/app/router/app_routes.dart';
import 'package:planner_frontend/app/router/auth_redirect.dart';
import 'package:planner_frontend/app/router/pending_destination.dart';
import 'package:planner_frontend/core/config/app_config.dart';
import 'package:planner_frontend/core/config/app_environment.dart';
import 'package:planner_frontend/shared/domain/models/disnote_document.dart';

void main() {
  group('AppConfig validation', () {
    test(
      'accepts localhost HTTP in development and normalizes trailing slash',
      () {
        final config = AppConfig.parse(
          environment: 'development',
          rawBaseUrl: 'http://localhost:3000/api/v1/',
        );
        expect(config.environment, AppEnvironment.development);
        expect(config.normalizedBaseUrl, 'http://localhost:3000/api/v1');
      },
    );

    test('rejects non-HTTPS URL in production', () {
      expect(
        () => AppConfig.parse(
          environment: 'production',
          rawBaseUrl: 'http://api.planner.example.com/api/v1',
        ),
        throwsFormatException,
      );
    });

    test('rejects URL not ending with /api/v1', () {
      expect(
        () => AppConfig.parse(
          environment: 'development',
          rawBaseUrl: 'http://localhost:3000/v1',
        ),
        throwsFormatException,
      );
    });
  });

  group('DisNoteDocumentValue contract', () {
    test('preserves unknown custom blocks and props on round-trip edit', () {
      final original = <String, Object?>{
        'format': 'disnote-document',
        'schemaVersion': 1,
        'id': 'doc-pln-1',
        'blocks': <Object?>[
          <String, Object?>{
            'id': 'p1',
            'type': 'paragraph',
            'version': 1,
            'props': const <String, Object?>{},
            'content': <Object?>[
              const <String, Object?>{
                'type': 'text',
                'text': 'Nội dung ban đầu',
              },
              const <String, Object?>{
                'type': 'mention',
                'props': <String, Object?>{
                  'entityType': 'user',
                  'entityId': '674000000000000000000002',
                  'label': 'Marcus',
                },
              },
            ],
          },
          <String, Object?>{
            'id': 'callout-custom-1',
            'type': 'callout',
            'version': 1,
            'props': const <String, Object?>{
              'tone': 'warning',
              'icon': 'sparkles',
            },
            'content': const <Object?>[],
          },
          <String, Object?>{
            'id': 'img-1',
            'type': 'image',
            'version': 1,
            'props': const <String, Object?>{
              'assetId': '674000000000000000000777',
              'alt': 'architecture.png',
            },
          },
        ],
        'metadata': const <String, Object?>{
          'createdAt': '2026-11-15T00:00:00Z',
          'updatedAt': '2026-11-15T00:00:00Z',
          'locale': 'vi',
        },
      };

      final parsed = DisNoteDocumentValue.fromJson(original);
      expect(parsed.mentions.single.userId, '674000000000000000000002');
      expect(parsed.images.single.assetId, '674000000000000000000777');

      final edited = parsed.copyWithUpdatedContent(
        plainText: 'Nội dung cập nhật mới',
        mentions: parsed.mentions,
        images: parsed.images,
      );
      final jsonOut = edited.toJson();
      final blocksOut = (jsonOut['blocks'] as List)
          .cast<Map<String, Object?>>();

      expect(edited.toPlainText(), contains('Nội dung cập nhật mới'));
      expect(
        blocksOut.any(
          (b) =>
              b['type'] == 'callout' &&
              (b['props'] as Map)['tone'] == 'warning',
        ),
        isTrue,
      );
      expect(edited.images.single.assetId, '674000000000000000000777');
    });

    test('rejects unsupported future schemaVersion', () {
      expect(
        () => DisNoteDocumentValue.fromJson(const <String, Object?>{
          'format': 'disnote-document',
          'schemaVersion': 2,
          'id': 'doc-future',
          'blocks': <Object?>[],
          'metadata': <String, Object?>{},
        }),
        throwsFormatException,
      );
    });
  });

  group('PendingDestinationStore & invitation fragment scrubbing', () {
    test(
      'captures one-time invitation token and blocks external open redirects',
      () {
        final store = PendingDestinationStore();
        store.captureInvitationFragment('#token=secret_invite_token_123');
        expect(store.consumeInvitationToken(), 'secret_invite_token_123');
        expect(store.consumeInvitationToken(), isNull);

        store.rememberDestination(Uri.parse('https://evil.example.com/phish'));
        expect(store.pendingDestination, isNull);

        store.rememberDestination(
          Uri.parse('/workspaces/674000000000000000000101/tasks?view=list'),
        );
        expect(
          store.consumeDestination(),
          '/workspaces/674000000000000000000101/tasks?view=list',
        );
        expect(AppRoutes.acceptInvitation, '/invitations/accept');
        expect(computeAuthRedirect, isNotNull);
      },
    );
  });
}
