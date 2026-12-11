import '../core/network/connectivity_service.dart';
import '../core/storage/local_storage_service.dart';
import '../models/iir_report.dart';
import '../models/task.dart';
import '../services/api_client.dart';
import '../services/task_service.dart';

class TaskFetchResult {
  const TaskFetchResult({
    required this.tasks,
    required this.isFromCache,
    this.syncedAt,
  });

  final List<InspectionTask> tasks;
  final bool isFromCache;
  final DateTime? syncedAt;
}

/// Coordinates [TaskService], [LocalStorageService], and [ConnectivityService].
///
/// - Verifies API reachability before fetching.
/// - Protects newer task records from stale server responses using `updatedAt`.
/// - Supports read-only offline cache fallback.
/// - Supports optimistic status updates with guaranteed rollback on failure.
/// - Never automatically replays offline POST/PATCH/PUT operations.
class TaskRepository {
  TaskRepository({
    required TaskService taskService,
    required LocalStorageService storage,
    required ConnectivityService connectivity,
  })  : _taskService = taskService,
        _storage = storage,
        _connectivity = connectivity;

  final TaskService _taskService;
  final LocalStorageService _storage;
  final ConnectivityService _connectivity;

  Future<TaskFetchResult> fetchTasks({
    List<InspectionTask> currentTasks = const [],
  }) async {
    final reachable = _connectivity.isApiReachable ||
        await _connectivity.verifyApiReachability();

    if (!reachable) {
      return _readFromCache();
    }

    try {
      final serverTasks = await _taskService.fetchTasks();
      final merged = _mergeProtectingNewer(
        incoming: serverTasks,
        existing: currentTasks,
      );
      await _storage.cacheTasks(merged.map((t) => t.toJson()).toList());
      return TaskFetchResult(
        tasks: merged,
        isFromCache: false,
        syncedAt: DateTime.now(),
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        return _readFromCache();
      }
      rethrow;
    }
  }

  Future<TaskFetchResult> _readFromCache() async {
    final cachedJson = await _storage.readCachedTasks();
    final syncedAt = await _storage.readTasksSyncedAt();
    final cached = cachedJson
        .map(
          (json) => InspectionTask.fromJson(json)
              .copyWith(syncState: SyncState.savedLocally),
        )
        .toList();
    return TaskFetchResult(
      tasks: cached,
      isFromCache: true,
      syncedAt: syncedAt,
    );
  }

  List<InspectionTask> _mergeProtectingNewer({
    required List<InspectionTask> incoming,
    required List<InspectionTask> existing,
  }) {
    if (existing.isEmpty) return incoming;
    final byId = {for (final t in existing) t.id: t};

    return incoming.map((serverTask) {
      final known = byId[serverTask.id];
      if (known == null ||
          known.updatedAt == null ||
          serverTask.updatedAt == null) {
        return serverTask;
      }
      if (known.updatedAt!.isAfter(serverTask.updatedAt!)) {
        return known;
      }
      return serverTask;
    }).toList();
  }

  Future<InspectionTask> createTask(Map<String, dynamic> payload) async {
    final sanitized = Map<String, dynamic>.from(payload)..remove('syncState');
    final created = await _taskService.createTask(sanitized);
    await _storage.clearCreateTaskDraft();
    return created;
  }

  /// Optimistically updates task status, rolling back to [previousTask]
  /// if the server rejects or fails the request.
  Future<InspectionTask> updateTaskStatusOptimistic({
    required InspectionTask previousTask,
    required String newStatus,
    required void Function(InspectionTask optimisticTask) onOptimisticUpdate,
    required void Function(InspectionTask restoredTask) onRollback,
  }) async {
    onOptimisticUpdate(
      previousTask.copyWith(
        status: newStatus,
        syncState: SyncState.savedLocally,
      ),
    );

    try {
      final confirmed = await _taskService.updateTask(
        previousTask.id,
        {'status': newStatus},
      );
      return confirmed.copyWith(syncState: SyncState.synced);
    } catch (_) {
      onRollback(previousTask);
      rethrow;
    }
  }

  Future<InspectionTask> saveIir({
    required String taskId,
    required IirReport report,
    String? nextStatus,
  }) async {
    final updated = await _taskService.saveIir(
      taskId: taskId,
      report: report,
      nextStatus: nextStatus,
    );
    await _storage.clearIirDraft(taskId);
    return updated.copyWith(syncState: SyncState.synced);
  }

  Future<void> deleteTask(String id) async {
    await _taskService.deleteTask(id);
  }

  Future<void> cacheTasksSnapshot(List<InspectionTask> tasks) async {
    await _storage.cacheTasks(tasks.map((t) => t.toJson()).toList());
  }
}
