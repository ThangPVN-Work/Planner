import 'package:planner_frontend/core/constants/workspace_defaults.dart';
import 'package:planner_frontend/core/error/failure_codes.dart';
import 'package:planner_frontend/core/l10n/app_strings.dart';

import '../../features/tasks/domain/entities/task_import_job.dart';
import '../../features/tasks/domain/entities/task_notification.dart';
import '../../features/tasks/domain/repositories/task_tools_repository.dart';

import 'dart:async';
import 'dart:typed_data';

import '../../core/error/failure.dart';
import '../../core/error/result.dart';
import '../../features/admin/domain/entities/admin_user.dart';
import '../../features/admin/domain/repositories/admin_repository.dart';
import '../../features/assets/domain/entities/task_asset.dart';
import '../../features/assets/domain/repositories/asset_repository.dart';
import '../../features/auth/domain/entities/auth_identity.dart';
import '../../features/auth/domain/entities/planner_session.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/github_integrations/domain/entities/connected_repository.dart';
import '../../features/github_integrations/domain/repositories/github_integration_repository.dart';
import '../../features/graph/domain/entities/workspace_graph.dart';
import '../../features/graph/domain/repositories/graph_repository.dart';
import '../../features/profile/domain/entities/user_profile.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/task_reviews/domain/entities/evidence.dart';
import '../../features/task_reviews/domain/entities/submission_snapshot.dart';
import '../../features/task_reviews/domain/repositories/task_review_repository.dart';
import '../../features/task_updates/domain/entities/task_update.dart';
import '../../features/task_updates/domain/repositories/task_update_repository.dart';
import '../../features/tasks/domain/entities/planner_task.dart';
import '../../features/tasks/domain/entities/task_capabilities.dart';
import '../../features/tasks/domain/entities/task_filter.dart';
import '../../features/tasks/domain/entities/task_status.dart';
import '../../features/tasks/domain/repositories/task_repository.dart';
import '../../features/topics/domain/entities/topic.dart';
import '../../features/topics/domain/repositories/topic_repository.dart';
import '../../features/workspaces/domain/entities/invitation.dart';
import '../../features/workspaces/domain/entities/workspace.dart';
import '../../features/workspaces/domain/entities/workspace_member.dart';
import '../../features/workspaces/domain/repositories/workspace_repository.dart';
import '../../shared/domain/models/disnote_document.dart';
import '../../shared/domain/models/page_result.dart';

/// Self-contained in-memory Demo Store matching Figma screens (`Acme Corp Dev`,
/// `Sprint 14`, `#TASK-01..12`, `planner-backend`, `planner-flutter-app`, etc.)
/// Used ONLY when `DEMO_MODE` is explicitly enabled by user or tests.
final class DemoStore {
  DemoStore() {
    _seed();
  }

  static const String currentUserId = '674000000000000000000001';
  static const String marcusUserId = '674000000000000000000002';
  static const String anUserId = '674000000000000000000003';
  static const String acmeWorkspaceId = '674000000000000000000101';
  static const String openHubWorkspaceId = '674000000000000000000102';

  final StreamController<AuthIdentity?> _authController =
      StreamController<AuthIdentity?>.broadcast();

  AuthIdentity? identity = const AuthIdentity(
    firebaseUid: 'demo-firebase-uid',
    email: 'thang.phan@acme.com',
    emailVerified: true,
    displayName: AppStrings.appThangPhan,
  );

  late PlannerSession session;
  final Map<String, Workspace> workspaces = {};
  final Map<String, String> workspaceOwners = {
    acmeWorkspaceId: currentUserId,
    openHubWorkspaceId: marcusUserId,
  };
  final Map<String, TaskImportJob> importJobs = {};
  final Map<String, Set<String>> readNotifications = {};
  final Map<String, List<WorkspaceMember>> members = {};
  final Map<String, List<Invitation>> invitations = {};
  final Map<String, List<Topic>> topics = {};
  final Map<String, PlannerTask> tasks = {};
  final Map<String, List<TaskUpdate>> updates = {};
  final Map<String, List<TaskReview>> reviews = {};
  final Map<String, List<TaskAsset>> assets = {};

  void _seed() {
    session = PlannerSession(
      id: currentUserId,
      firebaseUid: 'demo-firebase-uid',
      email: 'thang.phan@acme.com',
      displayName: AppStrings.appThangPhan,
      role: SystemUserRole.admin,
      status: AccountStatus.active,
      ownerWorkspaceIds: const [acmeWorkspaceId],
      memberWorkspaceIds: const [acmeWorkspaceId, openHubWorkspaceId],
      isDemo: true,
    );

    const repoBackend = WorkspaceRepoSummary(
      githubId: 'gh-repo-101',
      fullName: 'acme-org/planner-backend',
      installationId: 'inst-9001',
    );
    const repoFlutter = WorkspaceRepoSummary(
      githubId: 'gh-repo-102',
      fullName: 'acme-org/planner-flutter-app',
      installationId: 'inst-9001',
    );

    workspaces[acmeWorkspaceId] = Workspace(
      id: acmeWorkspaceId,
      name: 'Planner Team',
      taskPrefix: 'PLN',
      version: 3,
      repositories: const [repoBackend, repoFlutter],
      joinCode: 'PLN7K9M2QX',
      joinCodeExpiresAt: DateTime.now().toUtc().add(const Duration(days: 14)),
    );
    workspaces[openHubWorkspaceId] = Workspace(
      id: openHubWorkspaceId,
      name: 'OpenSource Hub',
      taskPrefix: 'HUB',
      version: 1,
      repositories: const [],
    );

    members[acmeWorkspaceId] = const [
      WorkspaceMember(
        id: currentUserId,
        displayName: AppStrings.appThangPhan,
        email: 'thang.phan@acme.com',
      ),
      WorkspaceMember(
        id: marcusUserId,
        displayName: 'Minh Anh',
        email: 'marcus.phan@acme.com',
      ),
      WorkspaceMember(
        id: anUserId,
        displayName: AppStrings.appQuocBao,
        email: 'an.nguyen@acme.com',
      ),
    ];
    members[openHubWorkspaceId] = members[acmeWorkspaceId]!;

    invitations[acmeWorkspaceId] = [
      Invitation(
        id: '674000000000000000000201',
        workspaceId: acmeWorkspaceId,
        email: 'bich.tran@acme.com',
        creatorId: currentUserId,
        status: InvitationStatus.pending,
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
        createdAt: DateTime.now().toUtc().subtract(const Duration(days: 2)),
      ),
    ];

    const topicAuthId = '674000000000000000000301';
    const topicWsId = '674000000000000000000302';
    const topicTaskId = '674000000000000000000303';
    const topicProfileId = '674000000000000000000304';

    topics[acmeWorkspaceId] = const [
      Topic(
        id: topicAuthId,
        workspaceId: acmeWorkspaceId,
        title: AppStrings.appAuthentication,
        color: 'butter',
        description: AppStrings.appNhomTinhNangXacThucVaQuan,
        position: '1000',
      ),
      Topic(
        id: topicWsId,
        workspaceId: acmeWorkspaceId,
        title: AppStrings.navigationDashboard,
        color: 'teal',
        description: AppStrings.appGiaoDienVaCongViecCuaNhom,
        position: '2000',
      ),
      Topic(
        id: topicTaskId,
        workspaceId: acmeWorkspaceId,
        title: AppStrings.appHaTang,
        color: 'coral',
        position: '3000',
      ),
      Topic(
        id: topicProfileId,
        workspaceId: acmeWorkspaceId,
        title: AppStrings.appHoSo,
        color: 'neutral',
        position: '4000',
      ),
    ];

    final now = DateTime.now().toUtc();
    void addSeedTask({
      required String id,
      required String key,
      required String topicId,
      required String title,
      String priority = 'low',
      List<String> labels = const [],
      required String body,
      required TaskStatus status,
      required int progress,
      required DateTime dueAt,
      required List<String> assignees,
      required String position,
      int? prNumber,
    }) {
      final doc = DisNoteDocumentValue.fromPlainText(
        body,
        documentId: 'doc-$key',
        mentions: const [
          DisNoteMentionRef(userId: marcusUserId, label: AppStrings.appMarcus),
          DisNoteMentionRef(userId: currentUserId, label: AppStrings.appThang),
        ],
      );
      final updateId = prNumber != null
          ? '6740000000000000000009$prNumber'
          : null;
      final isEditable = status.isEditableByPolicy;
      tasks[id] = PlannerTask(
        id: id,
        workspaceId: acmeWorkspaceId,
        topicId: topicId,
        key: key,
        title: title,
        priority: priority,
        labels: labels,
        startAt: now.subtract(const Duration(days: 5)),
        createdAt: now.subtract(const Duration(days: 7)),
        description: doc,
        creatorId: currentUserId,
        assigneeIds: assignees,
        mentionIds: const [marcusUserId, currentUserId],
        status: status,
        progress: progress,
        dueAt: dueAt,
        position: position,
        version: 3,
        updatedAt: now,
        currentUpdateId: updateId,
        capabilities: TaskCapabilities(
          overdue:
              (status == TaskStatus.todo || status == TaskStatus.inProgress) &&
              dueAt.isBefore(now),
          canEdit: isEditable,
          canSubmit: assignees.contains(currentUserId) && isEditable,
          canReview:
              status == TaskStatus.inReview &&
              !assignees.contains(currentUserId),
        ),
      );

      final taskUpdates = <TaskUpdate>[
        TaskUpdate(
          id: 'upd-$id-1',
          taskId: id,
          updaterId: marcusUserId,
          type: UpdateType.started,
          status: TaskStatus.inProgress,
          progress: 15,
          summary: AppStrings.appKhoiTaoRepoVaCauHinhOauth,
          taskVersion: 1,
          createdAt: now.subtract(const Duration(days: 3)),
        ),
        TaskUpdate(
          id: 'upd-$id-2',
          taskId: id,
          updaterId: currentUserId,
          type: UpdateType.progress,
          status: status,
          progress: progress,
          summary: AppStrings.appTaoButtonGoogleSignInVaTest,
          taskVersion: 2,
          createdAt: now.subtract(const Duration(hours: 18)),
        ),
      ];

      if (prNumber != null && updateId != null) {
        taskUpdates.insert(
          0,
          TaskUpdate(
            id: updateId,
            taskId: id,
            updaterId: assignees.first,
            type: UpdateType.submission,
            status: status,
            progress: progress,
            summary: AppStrings.appHoanTatTichHopPrSanSang(prNumber),
            taskVersion: 3,
            createdAt: now.subtract(const Duration(hours: 4)),
            evidence: [
              PullRequestEvidence(
                url:
                    'https://github.com/acme-org/planner-backend/pull/$prNumber',
                repositoryId: 'gh-repo-101',
                prNumber: prNumber,
              ),
            ],
            snapshot: SubmissionSnapshot(
              title: title,
              description: doc,
              assigneeIds: assignees,
              mentionIds: const [marcusUserId],
            ),
          ),
        );
      }
      updates[id] = taskUpdates;
      reviews[id] = const [];
      assets[id] = const [];
    }

    addSeedTask(
      id: '674000000000000000000501',
      key: 'PLN-2',
      topicId: topicAuthId,
      title: AppStrings.appDangNhapBangGoogleFirebase,
      priority: 'high',
      labels: const ['backend'],
      body: AppStrings.appLaNguoiDungToiCoTheDang,
      status: TaskStatus.inProgress,
      progress: 65,
      dueAt: now.subtract(const Duration(days: 11)),
      assignees: const [marcusUserId, currentUserId],
      position: '1000',
      prNumber: 14,
    );
    addSeedTask(
      id: '674000000000000000000502',
      key: 'PLN-1',
      topicId: topicAuthId,
      title: AppStrings.appThietKeSchemaChoTaskVaTopic,
      priority: 'high',
      labels: const ['backend'],
      body: AppStrings.appXoaSachScopeCacheKhiDangXuat,
      status: TaskStatus.done,
      progress: 100,
      dueAt: now.subtract(const Duration(days: 3)),
      assignees: const [marcusUserId],
      position: '2000',
      prNumber: 9,
    );
    addSeedTask(
      id: '674000000000000000000505',
      key: 'PLN-3',
      topicId: topicWsId,
      title: AppStrings.appVerifyFirebaseIdTokenOBackend,
      priority: 'high',
      labels: const ['backend', 'api'],
      body: AppStrings.appKetNoiNhieuRepositoryTrongMotWorkspace,
      status: TaskStatus.inReview,
      progress: 100,
      dueAt: now.subtract(const Duration(days: 1)),
      assignees: const [marcusUserId],
      position: '3000',
      prNumber: 28,
    );
    addSeedTask(
      id: '674000000000000000000508',
      key: 'PLN-5',
      topicId: topicWsId,
      title: AppStrings.appCalendarViewTheoThang,
      labels: const ['frontend'],
      body: AppStrings.appTaoOneTimeInvitationTokenGuiCho,
      status: TaskStatus.todo,
      progress: 0,
      dueAt: now.add(const Duration(days: 5)),
      assignees: const [marcusUserId],
      position: '4000',
    );
    addSeedTask(
      id: '674000000000000000000507',
      key: 'PLN-10',
      topicId: topicTaskId,
      title: AppStrings.appApiLayTaskTheoKhoangNgay,
      priority: 'high',
      labels: const ['backend', 'api'],
      body: AppStrings.appHoTroLocTheoPillTopicVa,
      status: TaskStatus.inReview,
      progress: 100,
      dueAt: now.add(const Duration(days: 1)),
      assignees: const [anUserId],
      position: '5000',
      prNumber: 31,
    );
    addSeedTask(
      id: '674000000000000000000512',
      key: 'PLN-6',
      topicId: topicTaskId,
      title: AppStrings.appGanttChartTheoTopic,
      priority: 'high',
      labels: const ['frontend'],
      body: AppStrings.appDoiLinhHoatGiuaKanbanBoardVa,
      status: TaskStatus.todo,
      progress: 0,
      dueAt: now.add(const Duration(days: 7)),
      assignees: const [currentUserId],
      position: '6000',
    );
    addSeedTask(
      id: '674000000000000000000503',
      key: 'PLN-4',
      topicId: topicProfileId,
      title: AppStrings.appKanbanBoardKeoThaTask,
      labels: const ['frontend'],
      body: AppStrings.appChoPhepCapNhatDisplayNameVa,
      status: TaskStatus.inProgress,
      progress: 40,
      dueAt: now.add(const Duration(days: 4)),
      assignees: const [currentUserId],
      position: '7000',
    );
    for (final entry in [
      (
        '674000000000000000000581',
        'PLN-8',
        AppStrings.appDeadlineHienThiLechMuiGio,
        topicProfileId,
        TaskStatus.todo,
        0,
        'urgent',
        -10,
        ['bug'],
        [currentUserId],
      ),
      (
        '674000000000000000000582',
        'PLN-12',
        AppStrings.appBoSungBoLocCongViec,
        topicWsId,
        TaskStatus.todo,
        0,
        'low',
        7,
        ['frontend'],
        [anUserId],
      ),
      (
        '674000000000000000000583',
        'PLN-7',
        AppStrings.appThietLapCiChoPlannerWeb,
        topicTaskId,
        TaskStatus.inProgress,
        80,
        'urgent',
        1,
        ['infra'],
        [marcusUserId],
      ),
      (
        '674000000000000000000584',
        'PLN-11',
        AppStrings.appChinhSuaHoSoCaNhan,
        topicProfileId,
        TaskStatus.inProgress,
        20,
        'low',
        5,
        ['frontend'],
        [anUserId],
      ),
      (
        '674000000000000000000585',
        'PLN-9',
        AppStrings.appMoiThanhVienQuaEmail,
        topicAuthId,
        TaskStatus.done,
        100,
        'low',
        -14,
        ['api'],
        [currentUserId],
      ),
    ].indexed) {
      final (
        id,
        key,
        title,
        topic,
        status,
        progress,
        priority,
        delta,
        labels,
        assignees,
      ) = entry.$2;
      addSeedTask(
        id: id,
        key: key,
        title: title,
        topicId: topic,
        body: title,
        status: status,
        progress: progress,
        dueAt: now.add(Duration(days: delta)),
        assignees: assignees,
        position: '${(entry.$1 + 8) * 1000}',
        priority: priority,
        labels: labels,
      );
    }
  }

  Stream<AuthIdentity?> watchAuth() async* {
    yield identity;
    yield* _authController.stream;
  }

  void setSignedIn(bool signedIn) {
    identity = signedIn
        ? const AuthIdentity(
            firebaseUid: 'demo-firebase-uid',
            email: 'thang.phan@acme.com',
            emailVerified: true,
            displayName: AppStrings.appThangPhan,
          )
        : null;
    _authController.add(identity);
  }
}

final class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._store);
  final DemoStore _store;

  @override
  bool get isFirebaseConfigured => true;

  @override
  Stream<AuthIdentity?> watchIdentity() => _store.watchAuth();

  @override
  AuthIdentity? get currentIdentity => _store.identity;

  @override
  Future<Result<AuthIdentity>> signInWithGoogle() async {
    _store.setSignedIn(true);
    return Success(_store.identity!);
  }

  @override
  Future<Result<PlannerSession>> bootstrapSession() async =>
      Success(_store.session);

  @override
  Future<Result<PlannerSession>> fetchCurrentSession() async =>
      Success(_store.session);

  @override
  Future<Result<void>> revokeAllSessions() async {
    _store.setSignedIn(false);
    return const Success(null);
  }

  @override
  Future<Result<void>> signOut() async {
    _store.setSignedIn(false);
    return const Success(null);
  }
}

final class DemoProfileRepository implements ProfileRepository {
  DemoProfileRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<UserProfile>> getMyProfile() async =>
      Success(UserProfile.fromSession(_store.session));

  @override
  Future<Result<UserProfile>> updateDisplayName(String displayName) async {
    _store.session = _store.session.copyWith(displayName: displayName.trim());
    return Success(UserProfile.fromSession(_store.session));
  }
}

final class DemoAdminRepository implements AdminRepository {
  DemoAdminRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<AdminUser>> updateUserStatus({
    required String userId,
    required AccountStatus status,
  }) async {
    if (userId.trim() == _store.session.id) {
      return const Failed(
        Failure(
          FailureCodes.forbidden,
          AppStrings.appQuanTriVienKhongTheTuKhoa,
          statusCode: 403,
        ),
      );
    }
    return Success(
      AdminUser(
        id: userId.trim(),
        email: 'member@acme.com',
        displayName: AppStrings.appThanhVien(userId),
        role: SystemUserRole.user,
        status: status,
      ),
    );
  }
}

final class DemoWorkspaceRepository implements WorkspaceRepository {
  DemoWorkspaceRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<PageResult<Workspace>>> listWorkspaces({
    String? cursor,
    int limit = 50,
  }) async =>
      Success(PageResult(items: _store.workspaces.values, nextCursor: null));

  @override
  Future<Result<Workspace>> getWorkspace(String workspaceId) async {
    final ws = _store.workspaces[workspaceId];
    if (ws == null) {
      return const Failed(
        Failure(
          FailureCodes.resourceNotFound,
          AppStrings.appKhongTimThayWorkspace,
          statusCode: 404,
        ),
      );
    }
    return Success(ws);
  }

  @override
  Future<Result<Workspace>> createWorkspace({
    required String name,
    required String taskPrefix,
  }) async {
    final id =
        '674000000000${DateTime.now().millisecondsSinceEpoch % 999999999999}'
            .padRight(24, '0')
            .substring(0, 24);
    final created = Workspace(
      id: id,
      name: name.trim(),
      taskPrefix: taskPrefix.trim().toUpperCase(),
      version: 1,
      repositories: const [],
    );
    _store.workspaces[id] = created;
    _store.workspaceOwners[id] = _store.session.id;
    _store.members[id] = [
      WorkspaceMember(
        id: _store.session.id,
        displayName: _store.session.displayName,
        email: _store.session.email,
      ),
    ];
    _store.topics[id] = const [];
    _store.invitations[id] = const [];
    _store.session = _store.session.copyWith(
      ownerWorkspaceIds: [..._store.session.ownerWorkspaceIds, id],
      memberWorkspaceIds: [..._store.session.memberWorkspaceIds, id],
    );
    return Success(created);
  }

  @override
  Future<Result<Workspace>> updateWorkspace({
    required String workspaceId,
    required String name,
    required int expectedVersion,
    String? description,
    String? timezone,
    int? weekStartsOn,
    List<String>? labels,
    List<String>? reviewerIds,
  }) async {
    final existing = _store.workspaces[workspaceId];
    if (existing == null) {
      return const Failed(
        Failure(
          FailureCodes.resourceNotFound,
          AppStrings.appKhongTimThayWorkspace,
        ),
      );
    }
    final updated = Workspace(
      id: existing.id,
      name: name.trim(),
      description: description ?? existing.description,
      timezone: timezone ?? existing.timezone,
      weekStartsOn: weekStartsOn ?? existing.weekStartsOn,
      labels: labels ?? existing.labels,
      reviewerIds: reviewerIds ?? existing.reviewerIds,
      taskPrefix: existing.taskPrefix,
      version: existing.version + 1,
      repositories: existing.repositories,
      joinCode: existing.joinCode,
      joinCodeExpiresAt: existing.joinCodeExpiresAt,
    );
    _store.workspaces[workspaceId] = updated;
    return Success(updated);
  }

  @override
  Future<Result<Workspace>> joinByCode(String code) async {
    final normalized = code.trim().toUpperCase();
    for (final ws in _store.workspaces.values) {
      if (ws.joinCode == normalized) return Success(ws);
    }
    return const Failed(
      Failure(
        FailureCodes.resourceNotFound,
        AppStrings.appMaThamGiaKhongHopLeHoac,
      ),
    );
  }

  @override
  Future<Result<JoinCodeInfo>> getJoinCode(String workspaceId) async {
    final ws = _store.workspaces[workspaceId];
    if (ws == null) {
      return const Failed(
        Failure(
          FailureCodes.resourceNotFound,
          AppStrings.appKhongTimThayWorkspace,
        ),
      );
    }
    return Success(
      JoinCodeInfo(
        version: ws.version,
        joinCode: ws.joinCode,
        joinCodeExpiresAt: ws.joinCodeExpiresAt,
      ),
    );
  }

  @override
  Future<Result<Workspace>> rotateJoinCode({
    required String workspaceId,
    required int expectedVersion,
    DateTime? expiresAt,
  }) async {
    final ws = _store.workspaces[workspaceId]!;
    final nextCode =
        'PLN${(DateTime.now().millisecondsSinceEpoch % 8999999 + 1000000)}';
    final updated = Workspace(
      id: ws.id,
      name: ws.name,
      description: ws.description,
      timezone: ws.timezone,
      weekStartsOn: ws.weekStartsOn,
      labels: ws.labels,
      taskPrefix: ws.taskPrefix,
      version: ws.version + 1,
      repositories: ws.repositories,
      joinCode: nextCode.padRight(10, 'X').substring(0, 10),
      joinCodeExpiresAt:
          expiresAt ?? DateTime.now().toUtc().add(const Duration(days: 14)),
    );
    _store.workspaces[workspaceId] = updated;
    return Success(updated);
  }

  @override
  Future<Result<void>> clearJoinCode({
    required String workspaceId,
    required int expectedVersion,
  }) async {
    final ws = _store.workspaces[workspaceId]!;
    _store.workspaces[workspaceId] = Workspace(
      id: ws.id,
      name: ws.name,
      description: ws.description,
      timezone: ws.timezone,
      weekStartsOn: ws.weekStartsOn,
      labels: ws.labels,
      taskPrefix: ws.taskPrefix,
      version: ws.version + 1,
      repositories: ws.repositories,
    );
    return const Success(null);
  }

  @override
  Future<Result<PageResult<WorkspaceMember>>> listMembers({
    required String workspaceId,
    String? cursor,
    String? query,
    int limit = 100,
  }) async {
    final list = _store.members[workspaceId] ?? const [];
    final filtered = (query == null || query.trim().isEmpty)
        ? list
        : list
              .where(
                (m) =>
                    m.displayName.toLowerCase().contains(query.toLowerCase()) ||
                    m.email.toLowerCase().contains(query.toLowerCase()),
              )
              .toList();
    return Success(
      PageResult(
        items: filtered.map(
          (m) => WorkspaceMember(
            id: m.id,
            displayName: m.displayName,
            email: m.email,
            role: _store.workspaceOwners[workspaceId] == m.id
                ? "owner"
                : "member",
            joinedAt: m.joinedAt,
          ),
        ),
        nextCursor: null,
      ),
    );
  }

  @override
  Future<Result<void>> removeMember({
    required String workspaceId,
    required String userId,
  }) async {
    final list = List<WorkspaceMember>.from(_store.members[workspaceId] ?? []);
    list.removeWhere((m) => m.id == userId);
    _store.members[workspaceId] = list;
    return const Success(null);
  }

  @override
  Future<Result<void>> leaveWorkspace(String workspaceId) async {
    if (_store.session.ownsWorkspace(workspaceId)) {
      return const Failed(
        Failure(
          FailureCodes.ownerTransferRequired,
          AppStrings.appWorkspaceOwnerCanChuyenQuyenSoHuu,
          statusCode: 409,
        ),
      );
    }
    _store.workspaces.remove(workspaceId);
    return const Success(null);
  }

  @override
  Future<Result<Workspace>> transferOwnership({
    required String workspaceId,
    required String newOwnerId,
    required int expectedVersion,
  }) async {
    final ws = _store.workspaces[workspaceId]!;
    _store.workspaceOwners[workspaceId] = newOwnerId;
    final updatedOwners = _store.session.ownerWorkspaceIds
        .where((id) => id != workspaceId)
        .toList();
    _store.session = _store.session.copyWith(ownerWorkspaceIds: updatedOwners);
    return Success(ws);
  }

  @override
  Future<Result<PageResult<Invitation>>> listInvitations({
    required String workspaceId,
    String? cursor,
    int limit = 50,
  }) async => Success(
    PageResult(
      items: _store.invitations[workspaceId] ?? const [],
      nextCursor: null,
    ),
  );

  @override
  Future<Result<CreatedInvitation>> createInvitation({
    required String workspaceId,
    required String email,
    int expiresInDays = 7,
  }) async {
    final inv = Invitation(
      id: 'inv-${DateTime.now().millisecondsSinceEpoch}',
      workspaceId: workspaceId,
      email: email.trim(),
      creatorId: _store.session.id,
      status: InvitationStatus.pending,
      expiresAt: DateTime.now().toUtc().add(Duration(days: expiresInDays)),
      createdAt: DateTime.now().toUtc(),
    );
    final current = List<Invitation>.from(
      _store.invitations[workspaceId] ?? [],
    );
    current.insert(0, inv);
    _store.invitations[workspaceId] = current;
    return Success(
      CreatedInvitation(
        invitation: inv,
        oneTimeToken:
            'demo_invite_tok_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
  }

  @override
  Future<Result<void>> revokeInvitation({
    required String workspaceId,
    required String invitationId,
  }) async {
    final current = List<Invitation>.from(
      _store.invitations[workspaceId] ?? [],
    );
    current.removeWhere((item) => item.id == invitationId);
    _store.invitations[workspaceId] = current;
    return const Success(null);
  }

  @override
  Future<Result<Workspace>> acceptInvitation(String token) async =>
      Success(_store.workspaces.values.first);
}

final class DemoGithubRepository implements GithubIntegrationRepository {
  DemoGithubRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<GithubInstallationLink>> createInstallationLink(
    String workspaceId,
  ) async => Success(
    GithubInstallationLink(
      url: Uri.parse('https://github.com/apps/planner-dev/installations/new'),
      state: 'demo-state-$workspaceId',
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
    ),
  );

  @override
  Future<Result<GithubSetupCompletion>> completeSetup({
    required String state,
    required String installationId,
  }) async => Success(
    GithubSetupCompletion(
      workspaceId: DemoStore.acmeWorkspaceId,
      repositories: const [
        ConnectedRepository(
          githubId: 'gh-repo-101',
          fullName: 'acme-org/planner-backend',
          installationId: 'inst-9001',
        ),
      ],
    ),
  );

  @override
  Future<Result<List<ConnectedRepository>>> listConnectedRepositories(
    String workspaceId,
  ) async {
    final ws = _store.workspaces[workspaceId];
    if (ws == null) return const Success([]);
    return Success(
      ws.repositories
          .map(
            (r) => ConnectedRepository(
              githubId: r.githubId,
              fullName: r.fullName,
              installationId: r.installationId,
            ),
          )
          .toList(),
    );
  }

  @override
  Future<Result<List<ConnectedRepository>>> listAvailableRepositories({
    required String workspaceId,
    required String installationId,
  }) async => const Success([
    ConnectedRepository(
      githubId: 'gh-repo-103',
      fullName: 'acme-org/planner-design-tokens',
      installationId: 'inst-9001',
    ),
  ]);

  @override
  Future<Result<List<ConnectedRepository>>> connectRepository({
    required String workspaceId,
    required String githubId,
    required String installationId,
    required int expectedVersion,
  }) async {
    final ws = _store.workspaces[workspaceId]!;
    final nextRepos = [
      ...ws.repositories,
      WorkspaceRepoSummary(
        githubId: githubId,
        fullName: 'acme-org/$githubId',
        installationId: installationId,
      ),
    ];
    _store.workspaces[workspaceId] = Workspace(
      id: ws.id,
      name: ws.name,
      description: ws.description,
      timezone: ws.timezone,
      weekStartsOn: ws.weekStartsOn,
      labels: ws.labels,
      taskPrefix: ws.taskPrefix,
      version: ws.version + 1,
      repositories: nextRepos,
      joinCode: ws.joinCode,
      joinCodeExpiresAt: ws.joinCodeExpiresAt,
    );
    return listConnectedRepositories(workspaceId);
  }

  @override
  Future<Result<List<ConnectedRepository>>> unlinkRepository({
    required String workspaceId,
    required String githubId,
    required int expectedVersion,
  }) async {
    final ws = _store.workspaces[workspaceId]!;
    final nextRepos = ws.repositories
        .where((r) => r.githubId != githubId)
        .toList();
    _store.workspaces[workspaceId] = Workspace(
      id: ws.id,
      name: ws.name,
      description: ws.description,
      timezone: ws.timezone,
      weekStartsOn: ws.weekStartsOn,
      labels: ws.labels,
      taskPrefix: ws.taskPrefix,
      version: ws.version + 1,
      repositories: nextRepos,
      joinCode: ws.joinCode,
      joinCodeExpiresAt: ws.joinCodeExpiresAt,
    );
    return listConnectedRepositories(workspaceId);
  }
}

final class DemoTopicRepository implements TopicRepository {
  DemoTopicRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<PageResult<Topic>>> listTopics({
    required String workspaceId,
    String? cursor,
    int limit = 100,
  }) async => Success(
    PageResult(items: _store.topics[workspaceId] ?? const [], nextCursor: null),
  );

  @override
  Future<Result<Topic>> createTopic({
    required String workspaceId,
    required String title,
    String description = '',
    String color = 'teal',
  }) async {
    final current = List<Topic>.from(_store.topics[workspaceId] ?? []);
    final topic = Topic(
      id: '674000000000${DateTime.now().millisecondsSinceEpoch % 999999999999}'
          .padRight(24, '0')
          .substring(0, 24),
      workspaceId: workspaceId,
      title: title.trim(),
      description: description,
      color: color,
      position: '${(current.length + 1) * 1000}',
    );
    current.add(topic);
    _store.topics[workspaceId] = current;
    return Success(topic);
  }

  @override
  Future<Result<Topic>> updateTopic({
    required String workspaceId,
    required String topicId,
    required String title,
    String description = '',
    String color = 'teal',
    required int expectedWorkspaceVersion,
  }) async {
    final current = List<Topic>.from(_store.topics[workspaceId] ?? []);
    final idx = current.indexWhere((t) => t.id == topicId);
    if (idx < 0) {
      return const Failed(
        Failure(FailureCodes.resourceNotFound, AppStrings.appKhongTimThayTopic),
      );
    }
    final updated = Topic(
      id: topicId,
      workspaceId: workspaceId,
      title: title.trim(),
      description: description,
      color: color,
      position: current[idx].position,
    );
    current[idx] = updated;
    _store.topics[workspaceId] = current;
    return Success(updated);
  }
}

final class DemoTaskRepository implements TaskRepository {
  DemoTaskRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<PageResult<PlannerTask>>> listTasks({
    required String workspaceId,
    required TaskFilter filter,
  }) async {
    final now = DateTime.now().toUtc();
    final items = _store.tasks.values.where((task) {
      if (task.workspaceId != workspaceId) return false;
      if (filter.topicId != null &&
          filter.topicId!.isNotEmpty &&
          task.topicId != filter.topicId) {
        return false;
      }
      if (filter.standalone == true && task.topicId != null) return false;
      if (filter.statuses.isNotEmpty &&
          !filter.statuses.contains(task.status)) {
        return false;
      }
      if (filter.assigneeId != null &&
          !task.assigneeIds.contains(filter.assigneeId)) {
        return false;
      }
      if (filter.overdueOnly && !task.isOverdueAt(now)) return false;
      if (filter.query.trim().isNotEmpty) {
        final q = filter.query.trim().toLowerCase();
        final matchKey = task.key.toLowerCase().contains(q);
        final matchTitle = task.title.toLowerCase().contains(q);
        if (!matchKey && !matchTitle) return false;
      }
      return true;
    }).toList();
    return Success(PageResult(items: items, nextCursor: null));
  }

  @override
  Future<Result<PlannerTask>> getTask({
    required String workspaceId,
    required String taskId,
  }) async {
    final task = _store.tasks[taskId];
    if (task == null || task.workspaceId != workspaceId) {
      return const Failed(
        Failure(
          FailureCodes.resourceNotFound,
          AppStrings.appKhongTimThayCongViec,
          statusCode: 404,
        ),
      );
    }
    return Success(task);
  }

  @override
  Future<Result<PlannerTask>> getTaskByKey({
    required String workspaceId,
    required String key,
  }) async {
    final normalized = key.replaceFirst('#', '').toUpperCase();
    for (final task in _store.tasks.values) {
      if (task.workspaceId == workspaceId &&
          task.key.toUpperCase() == normalized) {
        return Success(task);
      }
    }
    return const Failed(
      Failure(
        FailureCodes.resourceNotFound,
        AppStrings.appKhongTimThayTask,
        statusCode: 404,
      ),
    );
  }

  @override
  Future<Result<PlannerTask>> createTask(CreateTaskCommand command) async {
    final ws = _store.workspaces[command.workspaceId];
    final prefix = ws?.taskPrefix ?? WorkspaceDefaults.taskPrefix;
    final nextNum = _store.tasks.length + 13;
    final id =
        command.clientRequestId ?? nextNum.toRadixString(16).padLeft(24, '0');
    final existing = _store.tasks[id];
    if (existing != null && existing.importBatch == command.importBatch) {
      return Success(existing);
    }
    if (command.externalId != null &&
        _store.tasks.values.any(
          (task) =>
              task.workspaceId == command.workspaceId &&
              task.externalId == command.externalId,
        )) {
      return const Failed(
        Failure(
          FailureCodes.resourceConflict,
          AppStrings.appMaNgoaiDaTonTai,
          statusCode: 409,
        ),
      );
    }
    final task = PlannerTask(
      id: id,
      workspaceId: command.workspaceId,
      topicId: command.topicId,
      key: '$prefix-$nextNum',
      title: command.title.trim(),
      description: command.description,
      creatorId: _store.session.id,
      assigneeIds: command.assigneeIds,
      mentionIds: command.description.mentions.map((m) => m.userId),
      status: command.initialProgress == null
          ? TaskStatus.todo
          : TaskStatus.inProgress,
      progress: command.initialProgress ?? 0,
      dueAt: command.dueAt,
      priority: command.priority,
      labels: command.labels,
      startAt: command.startAt,
      externalId: command.externalId,
      importBatch: command.importBatch,
      position: '${nextNum * 1000}',
      version: 1,
      updatedAt: DateTime.now().toUtc(),
      capabilities: TaskCapabilities(
        overdue: false,
        canEdit: true,
        canSubmit: command.assigneeIds.contains(_store.session.id),
        canReview: false,
      ),
    );
    _store.tasks[id] = task;
    _store.updates[id] = [
      TaskUpdate(
        id: 'upd-$id-create',
        taskId: id,
        updaterId: _store.session.id,
        type: UpdateType.created,
        status: TaskStatus.todo,
        progress: 0,
        summary: AppStrings.appKhoiTaoCongViecMoi,
        taskVersion: 1,
        createdAt: DateTime.now().toUtc(),
      ),
    ];
    return Success(task);
  }

  @override
  Future<Result<PlannerTask>> editTask(EditTaskCommand command) async {
    final current = _store.tasks[command.taskId];
    if (current == null) {
      return const Failed(
        Failure(FailureCodes.resourceNotFound, AppStrings.appTaskKhongTonTai),
      );
    }
    if (!current.status.isEditableByPolicy) {
      return const Failed(
        Failure(
          FailureCodes.invalidTaskTransition,
          AppStrings.appTaskDangOTrangThaiInReview,
          statusCode: 409,
        ),
      );
    }
    final next = PlannerTask(
      id: current.id,
      workspaceId: current.workspaceId,
      topicId: current.topicId,
      key: current.key,
      priority: current.priority,
      startAt: current.startAt,
      labels: current.labels,
      externalId: current.externalId,
      importBatch: current.importBatch,
      title: command.title?.trim() ?? current.title,
      description: command.description ?? current.description,
      creatorId: current.creatorId,
      assigneeIds: current.assigneeIds,
      mentionIds: (command.description ?? current.description).mentions.map(
        (m) => m.userId,
      ),
      status: current.status,
      progress: current.progress,
      dueAt: command.dueAt ?? current.dueAt,
      position: current.position,
      version: current.version + 1,
      updatedAt: DateTime.now().toUtc(),
      currentUpdateId: current.currentUpdateId,
      capabilities: current.capabilities,
    );
    _store.tasks[next.id] = next;
    return Success(next);
  }

  @override
  Future<Result<PlannerTask>> assignTask(AssignTaskCommand command) async {
    final current = _store.tasks[command.taskId]!;
    final next = PlannerTask(
      id: current.id,
      workspaceId: current.workspaceId,
      topicId: current.topicId,
      key: current.key,
      priority: current.priority,
      startAt: current.startAt,
      labels: current.labels,
      externalId: current.externalId,
      importBatch: current.importBatch,
      title: current.title,
      description: current.description,
      creatorId: current.creatorId,
      assigneeIds: command.assigneeIds,
      mentionIds: current.mentionIds,
      status: current.status,
      progress: current.progress,
      dueAt: current.dueAt,
      position: current.position,
      version: current.version + 1,
      updatedAt: DateTime.now().toUtc(),
      currentUpdateId: current.currentUpdateId,
      capabilities: TaskCapabilities(
        overdue: current.isOverdueAt(DateTime.now().toUtc()),
        canEdit: current.status.isEditableByPolicy,
        canSubmit:
            command.assigneeIds.contains(_store.session.id) &&
            current.status.isEditableByPolicy,
        canReview:
            current.status == TaskStatus.inReview &&
            !command.assigneeIds.contains(_store.session.id),
      ),
    );
    _store.tasks[next.id] = next;
    return Success(next);
  }

  @override
  Future<Result<PlannerTask>> moveTask(MoveTaskCommand command) async {
    final current = _store.tasks[command.taskId]!;
    final topic = command.standalone
        ? null
        : command.topicId ?? current.topicId;
    final siblings =
        _store.tasks.values
            .where(
              (t) =>
                  t.id != current.id &&
                  t.workspaceId == current.workspaceId &&
                  t.topicId == topic,
            )
            .toList()
          ..sort(
            (a, b) =>
                double.parse(a.position).compareTo(double.parse(b.position)),
          );
    final index = command.beforeId != null
        ? siblings.indexWhere((t) => t.id == command.beforeId)
        : command.afterId != null
        ? siblings.indexWhere((t) => t.id == command.afterId) + 1
        : siblings.length;
    if (index < 0) {
      return const Failed(
        Failure(FailureCodes.validationFailed, AppStrings.appViTriKhongHopLe),
      );
    }
    final lo = index > 0 ? double.parse(siblings[index - 1].position) : 0;
    final hi = index < siblings.length
        ? double.parse(siblings[index].position)
        : lo + 2048;
    final next = PlannerTask(
      id: current.id,
      workspaceId: current.workspaceId,
      topicId: command.standalone ? null : (command.topicId ?? current.topicId),
      key: current.key,
      priority: current.priority,
      startAt: current.startAt,
      labels: current.labels,
      externalId: current.externalId,
      importBatch: current.importBatch,
      title: current.title,
      description: current.description,
      creatorId: current.creatorId,
      assigneeIds: current.assigneeIds,
      mentionIds: current.mentionIds,
      status: current.status,
      progress: current.progress,
      dueAt: current.dueAt,
      position: "${(lo + hi) / 2}",
      version: current.version + 1,
      updatedAt: DateTime.now().toUtc(),
      currentUpdateId: current.currentUpdateId,
      capabilities: current.capabilities,
    );
    _store.tasks[next.id] = next;
    return Success(next);
  }
}

final class DemoTaskUpdateRepository implements TaskUpdateRepository {
  DemoTaskUpdateRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<PlannerTask>> workflow(
    PlannerTask task,
    String action,
    String summary, {
    String? target,
    int? progress,
  }) async {
    final current = _store.tasks[task.id]!, actor = _store.session;
    if (current.version != task.version) {
      return const Failed(
        Failure(
          FailureCodes.taskVersionConflict,
          AppStrings.appTaskDaThayDoiHayTaiLai,
          statusCode: 409,
        ),
      );
    }
    final owner = actor.ownsWorkspace(task.workspaceId),
        assigned = task.assigneeIds.contains(actor.id),
        request = current.reopenRequest;
    final allowed = switch (action) {
      'withdraw' => assigned && current.status == TaskStatus.inReview,
      'request' =>
        assigned &&
            !owner &&
            current.status == TaskStatus.done &&
            request == null,
      'cancel' =>
        current.status == TaskStatus.done && request?.requester == actor.id,
      'reject' || 'approve' =>
        owner && current.status == TaskStatus.done && request != null,
      'reopen' => owner && current.status == TaskStatus.done && request == null,
      _ => false,
    };
    if (!allowed) {
      return const Failed(
        Failure(
          FailureCodes.forbidden,
          AppStrings.appBanKhongTheThucHienThaoTac,
          statusCode: 403,
        ),
      );
    }
    if (summary.trim().isEmpty) {
      return const Failed(
        Failure(FailureCodes.validationFailed, AppStrings.appVuiLongNhapGhiChu),
      );
    }
    final destination = action == 'withdraw'
        ? TaskStatus.inProgress
        : action == 'approve'
        ? request!.target
        : action == 'request' || action == 'reopen'
        ? TaskStatus.parse(target!)
        : TaskStatus.done;
    final value = action == 'approve' ? request!.progress : progress ?? 100;
    if (destination == TaskStatus.inProgress && (value < 0 || value > 99) ||
        destination == TaskStatus.inReview && value != 100) {
      return const Failed(
        Failure(
          FailureCodes.validationFailed,
          AppStrings.appKiemTraTienDoSauKhiChuyen,
        ),
      );
    }
    if ((action == 'approve' || action == 'reopen') &&
        destination == TaskStatus.inReview) {
      final submission = (_store.updates[task.id] ?? [])
          .where((u) => u.id == current.currentUpdateId)
          .firstOrNull;
      if (submission?.snapshot == null || submission!.evidence.isEmpty) {
        return const Failed(
          Failure(
            FailureCodes.staleSubmission,
            AppStrings.appKhongTimThayBanNopCoMinh,
            statusCode: 409,
          ),
        );
      }
    }
    final type = switch (action) {
      'cancel' => UpdateType.cancelled,
      'request' => UpdateType.requested,
      'reject' => UpdateType.rejected,
      'withdraw' => UpdateType.withdrawn,
      _ => UpdateType.reopened,
    };
    return Success(
      _mutateTask(
        task.id,
        status: action == 'request' ? TaskStatus.done : destination,
        progress: action == 'request' ? 100 : value,
        updateType: type,
        summary: summary,
        request: action == 'request'
            ? ReopenRequest(actor.id, destination, value, summary)
            : null,
      ),
    );
  }

  PlannerTask _mutateTask(
    String taskId, {
    required TaskStatus status,
    required int progress,
    required UpdateType updateType,
    ReopenRequest? request,
    required String summary,
  }) {
    final current = _store.tasks[taskId]!;
    final nextVersion = current.version + 1;
    final eventId = "upd-${DateTime.now().microsecondsSinceEpoch}";
    final copied = (_store.updates[taskId] ?? [])
        .where((u) => u.id == current.currentUpdateId)
        .firstOrNull;
    final carry =
        updateType == UpdateType.reopened && status == TaskStatus.inReview;
    final setCurrent =
        updateType == UpdateType.reopened || updateType == UpdateType.withdrawn;
    final next = PlannerTask(
      id: current.id,
      workspaceId: current.workspaceId,
      topicId: current.topicId,
      key: current.key,
      priority: current.priority,
      startAt: current.startAt,
      labels: current.labels,
      externalId: current.externalId,
      importBatch: current.importBatch,
      title: current.title,
      description: current.description,
      creatorId: current.creatorId,
      assigneeIds: current.assigneeIds,
      mentionIds: current.mentionIds,
      status: status,
      progress: progress,
      dueAt: current.dueAt,
      position: current.position,
      version: nextVersion,
      reopenRequest: request,
      updatedAt: DateTime.now().toUtc(),
      currentUpdateId: setCurrent ? eventId : current.currentUpdateId,
      capabilities: TaskCapabilities(
        overdue: false,
        canEdit: status.isEditableByPolicy,
        canSubmit:
            current.assigneeIds.contains(_store.session.id) &&
            status.isEditableByPolicy,
        canReview:
            status == TaskStatus.inReview &&
            !current.assigneeIds.contains(_store.session.id),
      ),
    );
    _store.tasks[taskId] = next;
    final list = List<TaskUpdate>.from(_store.updates[taskId] ?? []);
    list.insert(
      0,
      TaskUpdate(
        id: eventId,
        taskId: taskId,
        updaterId: _store.session.id,
        type: updateType,
        status: status,
        progress: progress,
        summary: summary.trim(),
        taskVersion: nextVersion,
        createdAt: DateTime.now().toUtc(),
        evidence: carry ? copied?.evidence ?? [] : [],
        snapshot: carry ? copied?.snapshot : null,
      ),
    );
    _store.updates[taskId] = list;
    return next;
  }

  @override
  Future<Result<PlannerTask>> startTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String summary,
  }) async => Success(
    _mutateTask(
      taskId,
      status: TaskStatus.inProgress,
      progress: _store.tasks[taskId]!.progress,
      updateType: UpdateType.started,
      summary: summary,
    ),
  );

  @override
  Future<Result<PlannerTask>> recordProgress({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required int progress,
    required String summary,
  }) async => Success(
    _mutateTask(
      taskId,
      status: TaskStatus.inProgress,
      progress: progress,
      updateType: UpdateType.progress,
      summary: summary,
    ),
  );

  @override
  Future<Result<PlannerTask>> reopenTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required int progress,
    required String summary,
  }) async => Success(
    _mutateTask(
      taskId,
      status: TaskStatus.inProgress,
      progress: progress,
      updateType: UpdateType.reopened,
      summary: summary,
    ),
  );

  @override
  Future<Result<PageResult<TaskUpdate>>> listUpdates({
    required String workspaceId,
    required String taskId,
    String? cursor,
    int limit = 50,
  }) async => Success(
    PageResult(items: _store.updates[taskId] ?? const [], nextCursor: null),
  );

  @override
  Future<Result<TaskUpdate>> getUpdate({
    required String workspaceId,
    required String taskId,
    required String updateId,
  }) async {
    final list = _store.updates[taskId] ?? const [];
    for (final item in list) {
      if (item.id == updateId) return Success(item);
    }
    return const Failed(
      Failure(
        FailureCodes.resourceNotFound,
        AppStrings.appKhongTimThayBanNop,
        statusCode: 404,
      ),
    );
  }
}

final class DemoTaskReviewRepository implements TaskReviewRepository {
  DemoTaskReviewRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<PlannerTask>> submitTask({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String summary,
    required List<Evidence> evidence,
  }) async {
    final current = _store.tasks[taskId]!;
    final updateId = 'sub-${DateTime.now().millisecondsSinceEpoch}';
    final nextVersion = current.version + 1;
    final subUpdate = TaskUpdate(
      id: updateId,
      taskId: taskId,
      updaterId: _store.session.id,
      type: UpdateType.submission,
      status: TaskStatus.inReview,
      progress: 100,
      summary: summary.trim(),
      taskVersion: nextVersion,
      createdAt: DateTime.now().toUtc(),
      evidence: evidence,
      snapshot: SubmissionSnapshot(
        title: current.title,
        description: current.description,
        assigneeIds: current.assigneeIds,
        mentionIds: current.mentionIds,
      ),
    );
    final list = List<TaskUpdate>.from(_store.updates[taskId] ?? []);
    list.insert(0, subUpdate);
    _store.updates[taskId] = list;

    final next = PlannerTask(
      id: current.id,
      workspaceId: current.workspaceId,
      topicId: current.topicId,
      key: current.key,
      priority: current.priority,
      startAt: current.startAt,
      labels: current.labels,
      externalId: current.externalId,
      importBatch: current.importBatch,
      title: current.title,
      description: current.description,
      creatorId: current.creatorId,
      assigneeIds: current.assigneeIds,
      mentionIds: current.mentionIds,
      status: TaskStatus.inReview,
      progress: 100,
      dueAt: current.dueAt,
      position: current.position,
      version: nextVersion,
      updatedAt: DateTime.now().toUtc(),
      currentUpdateId: updateId,
      capabilities: TaskCapabilities(
        overdue: false,
        canEdit: false,
        canSubmit: false,
        canReview: !current.assigneeIds.contains(_store.session.id),
      ),
    );
    _store.tasks[taskId] = next;
    return Success(next);
  }

  @override
  Future<Result<PlannerTask>> reviewSubmission({
    required String workspaceId,
    required String taskId,
    required int expectedVersion,
    required String updateId,
    required ReviewVerdict verdict,
    required String comment,
    int? progress,
  }) async {
    final current = _store.tasks[taskId]!;
    final submitted = (_store.updates[taskId] ?? [])
        .where((u) => u.id == updateId)
        .firstOrNull;
    if (current.version != expectedVersion) {
      return const Failed(
        Failure(
          FailureCodes.taskVersionConflict,
          AppStrings.appTaskDaThayDoi,
          statusCode: 409,
        ),
      );
    }
    if (verdict != ReviewVerdict.comment &&
        (!_store.session.ownsWorkspace(workspaceId) ||
            current.status != TaskStatus.inReview ||
            current.currentUpdateId != updateId ||
            submitted?.snapshot == null)) {
      return const Failed(
        Failure(
          FailureCodes.staleSubmission,
          AppStrings.appKhongTheDuyetBanNopNay,
          statusCode: 409,
        ),
      );
    }
    if (verdict != ReviewVerdict.comment &&
        (submitted?.snapshot?.assigneeIds.contains(_store.session.id) ??
            false)) {
      return const Failed(
        Failure(
          FailureCodes.forbidden,
          AppStrings.appNguoiThucHienKhongTheTuPhe,
          statusCode: 403,
        ),
      );
    }
    final review = TaskReview(
      id: 'rev-${DateTime.now().millisecondsSinceEpoch}',
      taskId: taskId,
      updateId: updateId,
      creatorId: _store.session.id,
      verdict: verdict,
      comment: comment.trim(),
      createdAt: DateTime.now().toUtc(),
    );
    final revList = List<TaskReview>.from(_store.reviews[taskId] ?? []);
    revList.insert(0, review);
    _store.reviews[taskId] = revList;

    final nextStatus = switch (verdict) {
      ReviewVerdict.approved => TaskStatus.done,
      ReviewVerdict.changesRequested => TaskStatus.inProgress,
      ReviewVerdict.comment => current.status,
    };
    final nextProgress = switch (verdict) {
      ReviewVerdict.approved => 100,
      ReviewVerdict.changesRequested => progress ?? 80,
      ReviewVerdict.comment => current.progress,
    };

    final next = PlannerTask(
      id: current.id,
      workspaceId: current.workspaceId,
      topicId: current.topicId,
      key: current.key,
      priority: current.priority,
      startAt: current.startAt,
      labels: current.labels,
      externalId: current.externalId,
      importBatch: current.importBatch,
      title: current.title,
      description: current.description,
      creatorId: current.creatorId,
      assigneeIds: current.assigneeIds,
      mentionIds: current.mentionIds,
      status: nextStatus,
      progress: nextProgress,
      dueAt: current.dueAt,
      position: current.position,
      version: current.version + 1,
      updatedAt: DateTime.now().toUtc(),
      currentUpdateId: current.currentUpdateId,
      capabilities: TaskCapabilities(
        overdue: false,
        canEdit: nextStatus.isEditableByPolicy,
        canSubmit:
            current.assigneeIds.contains(_store.session.id) &&
            nextStatus.isEditableByPolicy,
        canReview:
            nextStatus == TaskStatus.inReview &&
            !current.assigneeIds.contains(_store.session.id),
      ),
    );
    _store.tasks[taskId] = next;
    _store.updates
        .putIfAbsent(taskId, () => [])
        .insert(
          0,
          TaskUpdate(
            id: "decision-${DateTime.now().microsecondsSinceEpoch}",
            taskId: taskId,
            updaterId: _store.session.id,
            type: verdict == ReviewVerdict.approved
                ? UpdateType.approved
                : verdict == ReviewVerdict.changesRequested
                ? UpdateType.changesRequested
                : UpdateType.commented,
            status: nextStatus,
            progress: nextProgress,
            summary: comment,
            taskVersion: next.version,
            createdAt: DateTime.now().toUtc(),
          ),
        );
    return Success(next);
  }

  @override
  Future<Result<PageResult<TaskReview>>> listReviews({
    required String workspaceId,
    required String taskId,
    String? updateId,
    String? cursor,
    int limit = 50,
  }) async {
    final all = _store.reviews[taskId] ?? const [];
    final filtered = updateId == null
        ? all
        : all.where((r) => r.updateId == updateId).toList();
    return Success(PageResult(items: filtered, nextCursor: null));
  }
}

final class DemoAssetRepository implements AssetRepository {
  DemoAssetRepository(this._store);
  final DemoStore _store;

  @override
  Future<Result<UploadIntent>> createUploadIntent({
    required String workspaceId,
    required String taskId,
    required String fileName,
    required String mimeType,
    required int byteSize,
  }) async {
    final assetId =
        '674000000000${DateTime.now().millisecondsSinceEpoch % 999999999999}'
            .padRight(24, '0')
            .substring(0, 24);
    return Success(
      UploadIntent(
        assetId: assetId,
        uploadUrl: Uri.parse('https://demo-r2.local/upload/$assetId'),
        uploadToken: 'demo_upload_token_$assetId',
        expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 15)),
      ),
    );
  }

  @override
  Future<Result<void>> putBytesToSignedUrl({
    required Uri uploadUrl,
    required Uint8List bytes,
    required String mimeType,
    void Function(int sent, int total)? onProgress,
  }) async {
    onProgress?.call(bytes.length, bytes.length);
    return const Success(null);
  }

  @override
  Future<Result<TaskAsset>> completeUpload({
    required String workspaceId,
    required String taskId,
    required String uploadToken,
  }) async {
    final assetId = uploadToken.replaceFirst('demo_upload_token_', '');
    final asset = TaskAsset(
      id: assetId,
      taskId: taskId,
      creatorId: _store.session.id,
      fileName: 'screenshot-${assetId.substring(18)}.png',
      mimeType: 'image/png',
      byteSize: 245760,
      createdAt: DateTime.now().toUtc(),
    );
    final list = List<TaskAsset>.from(_store.assets[taskId] ?? []);
    list.add(asset);
    _store.assets[taskId] = list;
    return Success(asset);
  }

  @override
  Future<Result<PageResult<TaskAsset>>> listTaskAssets({
    required String workspaceId,
    required String taskId,
    String? cursor,
    int limit = 50,
  }) async => Success(
    PageResult(items: _store.assets[taskId] ?? const [], nextCursor: null),
  );

  @override
  Future<Result<SignedDownloadUrl>> getDownloadUrl({
    required String workspaceId,
    required String taskId,
    required String assetId,
  }) async => Success(
    SignedDownloadUrl(
      url: Uri.parse('https://demo-r2.local/download/$assetId'),
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
    ),
  );
}

final class DemoGraphRepository implements GraphRepository {
  const DemoGraphRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<WorkspaceGraph>> getWorkspaceGraph(String workspaceId) async {
    final workspace = _store.workspaces[workspaceId];
    if (workspace == null) {
      return const Failed(
        Failure(
          FailureCodes.notFound,
          AppStrings.appKhongTimThayWorkspace,
          statusCode: 404,
        ),
      );
    }

    final topics = _store.topics[workspaceId] ?? const <Topic>[];
    final members = _store.members[workspaceId] ?? const <WorkspaceMember>[];
    final tasks = _store.tasks.values
        .where((task) => task.workspaceId == workspaceId)
        .toList(growable: false);
    final memberById = {for (final m in members) m.id: m};
    final topicIds = {for (final t in topics) t.id};
    final now = DateTime.now().toUtc();

    final nodes = <WorkspaceGraphNode>[];
    final edges = <WorkspaceGraphEdge>[];

    for (final topic in topics) {
      final group = tasks.where((t) => t.topicId == topic.id).toList();
      final avg = group.isEmpty
          ? 0
          : (group.fold<int>(0, (s, t) => s + t.progress) / group.length)
                .round();
      nodes.add(
        WorkspaceGraphNode(
          id: 'topic:${topic.id}',
          entityId: topic.id,
          kind: GraphNodeKind.topic,
          label: topic.title,
          subtitle: AppStrings.fieldTopic,
          progress: avg,
          taskCount: group.length,
        ),
      );
    }

    final standalone = tasks
        .where((t) => t.topicId == null || !topicIds.contains(t.topicId))
        .toList();
    if (standalone.isNotEmpty) {
      final avg =
          (standalone.fold<int>(0, (s, t) => s + t.progress) /
                  standalone.length)
              .round();
      nodes.add(
        WorkspaceGraphNode(
          id: 'topic:standalone',
          entityId: 'standalone',
          kind: GraphNodeKind.topic,
          label: AppStrings.appChuaPhanNhom,
          subtitle: AppStrings.appStandalone,
          progress: avg,
          taskCount: standalone.length,
        ),
      );
    }

    final connectedMembers = <String>{};
    final memberTaskCounts = <String, int>{};
    var overdueCount = 0;
    var doneCount = 0;

    for (final task in tasks) {
      final isDone = task.status == TaskStatus.done;
      final isOverdue = !isDone && task.dueAt.isBefore(now);
      if (isDone) doneCount += 1;
      if (isOverdue) overdueCount += 1;

      final resolvedTopicId =
          task.topicId != null && topicIds.contains(task.topicId)
          ? task.topicId!
          : 'standalone';
      final taskNodeId = 'task:${task.id}';
      final topicNodeId = 'topic:$resolvedTopicId';

      nodes.add(
        WorkspaceGraphNode(
          id: taskNodeId,
          entityId: task.id,
          kind: GraphNodeKind.task,
          label: task.title,
          subtitle: task.key,
          status: switch (task.status) {
            TaskStatus.todo => GraphTaskStatus.todo,
            TaskStatus.inProgress => GraphTaskStatus.inProgress,
            TaskStatus.inReview => GraphTaskStatus.inReview,
            TaskStatus.done => GraphTaskStatus.done,
          },
          progress: task.progress,
          dueAt: task.dueAt,
          overdue: isOverdue,
          topicId: resolvedTopicId,
        ),
      );

      edges.add(
        WorkspaceGraphEdge(
          id: 'edge:contains:$topicNodeId->$taskNodeId',
          source: topicNodeId,
          target: taskNodeId,
          kind: GraphEdgeKind.contains,
        ),
      );

      final assignedSet = task.assigneeIds.toSet();
      for (final memberId in assignedSet) {
        if (!memberById.containsKey(memberId)) continue;
        connectedMembers.add(memberId);
        memberTaskCounts[memberId] = (memberTaskCounts[memberId] ?? 0) + 1;
        edges.add(
          WorkspaceGraphEdge(
            id: 'edge:assigned:$taskNodeId->member:$memberId',
            source: taskNodeId,
            target: 'member:$memberId',
            kind: GraphEdgeKind.assignedTo,
          ),
        );
      }

      for (final memberId in task.mentionIds.toSet()) {
        if (assignedSet.contains(memberId) ||
            !memberById.containsKey(memberId)) {
          continue;
        }
        connectedMembers.add(memberId);
        edges.add(
          WorkspaceGraphEdge(
            id: 'edge:mentions:$taskNodeId->member:$memberId',
            source: taskNodeId,
            target: 'member:$memberId',
            kind: GraphEdgeKind.mentions,
          ),
        );
      }
    }

    for (final member in members) {
      if (!connectedMembers.contains(member.id)) continue;
      nodes.add(
        WorkspaceGraphNode(
          id: 'member:${member.id}',
          entityId: member.id,
          kind: GraphNodeKind.member,
          label: member.displayName,
          subtitle: member.email,
          taskCount: memberTaskCounts[member.id] ?? 0,
        ),
      );
    }

    return Success(
      WorkspaceGraph(
        workspaceId: workspace.id,
        workspaceName: workspace.name,
        nodes: nodes,
        edges: edges,
        stats: WorkspaceGraphStats(
          totalTopics: topics.length + (standalone.isNotEmpty ? 1 : 0),
          totalTasks: tasks.length,
          totalMembers: connectedMembers.length,
          totalEdges: edges.length,
          overdueTasks: overdueCount,
          completedTasks: doneCount,
        ),
      ),
    );
  }
}

class DemoTaskToolsRepository implements TaskToolsRepository {
  @override
  Future<Result<List<TaskNotification>>> reviewHistory(String workspace) async {
    final result = <TaskNotification>[];
    for (final task in store.tasks.values.where(
      (t) =>
          t.workspaceId == workspace &&
          (store.session.ownsWorkspace(workspace) ||
              t.assigneeIds.contains(store.session.id)),
    )) {
      for (final update in store.updates[task.id] ?? <TaskUpdate>[]) {
        if (!{
          UpdateType.approved,
          UpdateType.changesRequested,
          UpdateType.reopened,
          UpdateType.cancelled,
          UpdateType.rejected,
        }.contains(update.type)) {
          continue;
        }
        result.add(
          TaskNotification(
            id: update.id,
            taskId: task.id,
            taskKey: task.key,
            title: task.title,
            actor: update.updaterId,
            type: update.type.apiValue,
            summary: update.summary,
            createdAt: update.createdAt,
            read: true,
          ),
        );
      }
    }
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Success(result);
  }

  DemoTaskToolsRepository(this.store);
  final DemoStore store;
  @override
  Future<Result<List<TaskImportJob>>> importJobs(String workspace) async =>
      Success(
        store.importJobs.values
            .where((j) => j.workspaceId == workspace)
            .toList()
            .reversed
            .toList(),
      );
  @override
  Future<Result<TaskImportJob>> saveImportJob(TaskImportJob value) async {
    final old = store.importJobs[value.id];
    if ((old?.version ?? 0) != value.version) {
      return const Failed(
        Failure(
          FailureCodes.taskVersionConflict,
          AppStrings.appLoImportDaThayDoiHayTai,
          statusCode: 409,
        ),
      );
    }
    final updated = TaskImportJob(
      id: value.id,
      workspaceId: value.workspaceId,
      creator: value.creator,
      fileName: value.fileName,
      sheet: value.sheet,
      mapping: value.mapping,
      rows: value.rows,
      version: value.version + 1,
      createdAt: old?.createdAt ?? value.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    store.importJobs[value.id] = updated;
    return Success(updated);
  }

  @override
  Future<Result<List<TaskNotification>>> notifications(String workspace) async {
    final tasks = store.tasks.values.where((t) => t.workspaceId == workspace);
    final items = <TaskNotification>[];
    for (final task in tasks) {
      if (!store.session.ownsWorkspace(workspace) &&
          !task.assigneeIds.contains(store.session.id)) {
        continue;
      }
      for (final update in store.updates[task.id] ?? <TaskUpdate>[]) {
        if (update.updaterId == store.session.id) continue;
        items.add(
          TaskNotification(
            id: update.id,
            taskId: task.id,
            taskKey: task.key,
            title: task.title,
            actor: update.updaterId,
            type: update.type.apiValue,
            summary: update.summary,
            createdAt: update.createdAt,
            read:
                store.readNotifications[workspace]?.contains(update.id) ??
                false,
          ),
        );
      }
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Success(items);
  }

  @override
  Future<Result<void>> readNotifications(String workspace, {String? id}) async {
    final ids = store.readNotifications.putIfAbsent(workspace, () => {});
    if (id != null) {
      ids.add(id);
    } else {
      ids.addAll(
        (await notifications(workspace)).valueOrNull!.map((n) => n.id),
      );
    }
    return const Success(null);
  }
}
