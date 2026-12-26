import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/repository_providers.dart';
import '../../domain/entities/workspace_graph.dart';
import '../../domain/services/graph_layout_engine.dart';

final class WorkspaceGraphUiState {
  const WorkspaceGraphUiState({
    required this.graphAsync,
    this.filter = const GraphFilter(),
    this.hoveredNodeId,
    this.selectedNodeId,
    this.zoom = 1.0,
  });

  final AsyncValue<WorkspaceGraph> graphAsync;
  final GraphFilter filter;
  final String? hoveredNodeId;
  final String? selectedNodeId;
  final double zoom;

  String? get activeFocusNodeId => hoveredNodeId ?? selectedNodeId;

  WorkspaceGraphUiState copyWith({
    AsyncValue<WorkspaceGraph>? graphAsync,
    GraphFilter? filter,
    String? hoveredNodeId,
    bool clearHover = false,
    String? selectedNodeId,
    bool clearSelection = false,
    double? zoom,
  }) {
    return WorkspaceGraphUiState(
      graphAsync: graphAsync ?? this.graphAsync,
      filter: filter ?? this.filter,
      hoveredNodeId: clearHover ? null : (hoveredNodeId ?? this.hoveredNodeId),
      selectedNodeId: clearSelection
          ? null
          : (selectedNodeId ?? this.selectedNodeId),
      zoom: zoom ?? this.zoom,
    );
  }
}

final workspaceGraphControllerProvider = NotifierProvider.autoDispose
    .family<WorkspaceGraphController, WorkspaceGraphUiState, String>(
      WorkspaceGraphController.new,
    );

final class WorkspaceGraphController extends Notifier<WorkspaceGraphUiState> {
  WorkspaceGraphController(this.workspaceId);

  final String workspaceId;

  @override
  WorkspaceGraphUiState build() {
    Future.microtask(load);
    return const WorkspaceGraphUiState(graphAsync: AsyncLoading());
  }

  Future<void> load() async {
    state = state.copyWith(graphAsync: const AsyncLoading());
    final result = await ref
        .read(graphRepositoryProvider)
        .getWorkspaceGraph(workspaceId);
    result.fold(
      onSuccess: (graph) {
        state = state.copyWith(graphAsync: AsyncData(graph));
      },
      onFailed: (failure) {
        state = state.copyWith(
          graphAsync: AsyncError(failure, StackTrace.current),
        );
      },
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(
      filter: state.filter.copyWith(query: query),
      clearSelection: true,
    );
  }

  void setStatusFilter(GraphTaskStatus? status) {
    state = state.copyWith(
      filter: state.filter.copyWith(
        status: status,
        clearStatus: status == null,
      ),
      clearSelection: true,
    );
  }

  void toggleOverdueOnly() {
    state = state.copyWith(
      filter: state.filter.copyWith(overdueOnly: !state.filter.overdueOnly),
      clearSelection: true,
    );
  }

  void toggleShowMembers() {
    state = state.copyWith(
      filter: state.filter.copyWith(showMembers: !state.filter.showMembers),
      clearSelection: true,
    );
  }

  void clearFilters() {
    state = state.copyWith(filter: const GraphFilter(), clearSelection: true);
  }

  void setHoveredNode(String? nodeId) {
    if (state.hoveredNodeId == nodeId) return;
    state = state.copyWith(hoveredNodeId: nodeId, clearHover: nodeId == null);
  }

  void selectNode(String? nodeId) {
    if (nodeId == null) {
      state = state.copyWith(clearSelection: true);
      return;
    }
    final next = state.selectedNodeId == nodeId ? null : nodeId;
    state = state.copyWith(selectedNodeId: next, clearSelection: next == null);
  }

  void clearSelection() {
    if (state.selectedNodeId == null) return;
    state = state.copyWith(clearSelection: true);
  }

  void updateZoom(double zoom) {
    final clamped = zoom.clamp(0.35, 2.0);
    if ((clamped - state.zoom).abs() < 0.005) return;
    state = state.copyWith(zoom: clamped);
  }

  GraphLayoutResult computeLayout(WorkspaceGraph rawGraph) {
    final filtered = GraphLayoutEngine.filterGraph(rawGraph, state.filter);
    return GraphLayoutEngine.layout(filtered);
  }
}
