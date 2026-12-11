import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/iir_report.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';

enum TaskSortOption {
  newest,
  dueDate,
  priority,
}

class TaskProvider extends ChangeNotifier {
  TaskProvider(this._taskRepository);

  final TaskRepository _taskRepository;

  List<InspectionTask> _tasks = [];
  bool _isLoading = false;
  bool _isFromCache = false;
  DateTime? _lastSyncedAt;
  String? _error;
  String _searchQuery = '';
  String _statusFilter = 'All';
  String _categoryFilter = 'All';
  String _priorityFilter = 'All';
  TaskSortOption _sortOption = TaskSortOption.newest;

  Timer? _searchDebounce;
  Future<void>? _inFlightLoad;
  int _sessionEpoch = 0;
  bool _disposed = false;

  List<InspectionTask> get tasks => _tasks;
  bool get isLoading => _isLoading;
  bool get isFromCache => _isFromCache;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;
  String get categoryFilter => _categoryFilter;
  String get priorityFilter => _priorityFilter;
  TaskSortOption get sortOption => _sortOption;

  static const Map<String, int> _priorityWeight = {
    'Critical': 4,
    'High': 3,
    'Medium': 2,
    'Low': 1,
  };

  List<InspectionTask> get filteredTasks {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _tasks.where((task) {
      if (_statusFilter != 'All' && task.status != _statusFilter) return false;
      if (_categoryFilter != 'All' && task.category != _categoryFilter) {
        return false;
      }
      if (_priorityFilter != 'All' && task.priority != _priorityFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return task.title.toLowerCase().contains(q) ||
          task.taskCode.toLowerCase().contains(q) ||
          task.reference.toLowerCase().contains(q) ||
          task.category.toLowerCase().contains(q) ||
          task.subCategory.toLowerCase().contains(q) ||
          (task.serialNumber?.toLowerCase().contains(q) ?? false) ||
          (task.deviceModel?.toLowerCase().contains(q) ?? false) ||
          (task.vendorName?.toLowerCase().contains(q) ?? false) ||
          (task.assignedToName?.toLowerCase().contains(q) ?? false);
    }).toList();

    switch (_sortOption) {
      case TaskSortOption.dueDate:
        filtered.sort((a, b) {
          final da = a.dueDate ?? '9999-12-31';
          final db = b.dueDate ?? '9999-12-31';
          return da.compareTo(db);
        });
      case TaskSortOption.priority:
        filtered.sort((a, b) {
          final wa = _priorityWeight[a.priority] ?? 0;
          final wb = _priorityWeight[b.priority] ?? 0;
          return wb.compareTo(wa);
        });
      case TaskSortOption.newest:
        break;
    }

    return filtered;
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchDebounce?.cancel();
    if (_searchQuery == query) return;
    _searchQuery = query;
    _safeNotify();
  }

  void setSearchQueryDebounced(
    String query, {
    Duration delay = const Duration(milliseconds: 300),
  }) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(delay, () {
      if (_disposed || _searchQuery == query) return;
      _searchQuery = query;
      _safeNotify();
    });
  }

  void setStatusFilter(String status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    _safeNotify();
  }

  void setCategoryFilter(String category) {
    if (_categoryFilter == category) return;
    _categoryFilter = category;
    _safeNotify();
  }

  void setPriorityFilter(String priority) {
    if (_priorityFilter == priority) return;
    _priorityFilter = priority;
    _safeNotify();
  }

  void setSortOption(TaskSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    _safeNotify();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    _safeNotify();
  }

  Future<void> loadTasks({bool silent = false}) {
    final existing = _inFlightLoad;
    if (existing != null) return existing;
    final epoch = _sessionEpoch;
    late final Future<void> future;
    future = _runLoadTasks(silent: silent, epoch: epoch).whenComplete(() {
      if (identical(_inFlightLoad, future)) {
        _inFlightLoad = null;
      }
    });
    _inFlightLoad = future;
    return future;
  }

  Future<void> _runLoadTasks({
    required bool silent,
    required int epoch,
  }) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      _safeNotify();
    }

    try {
      final result = await _taskRepository.fetchTasks(currentTasks: _tasks);
      if (epoch != _sessionEpoch || _disposed) return;
      _tasks = result.tasks;
      _isFromCache = result.isFromCache;
      _lastSyncedAt = result.syncedAt ?? _lastSyncedAt;
      _error = null;
    } catch (e) {
      if (epoch != _sessionEpoch || _disposed) return;
      _error = e.toString();
    } finally {
      if (epoch == _sessionEpoch && !_disposed) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<InspectionTask> createTask(Map<String, dynamic> payload) async {
    final epoch = _sessionEpoch;
    final created = await _taskRepository.createTask(payload);
    if (epoch != _sessionEpoch || _disposed) return created;
    _tasks = [created, ..._tasks];
    _safeNotify();
    await loadTasks(silent: true);
    return created;
  }

  /// Optimistically updates status and rolls back on server rejection/failure.
  Future<void> updateTaskStatus(String id, String status) async {
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final previous = _tasks[idx];
    if (previous.status == status) return;
    final epoch = _sessionEpoch;

    _error = null;
    try {
      final confirmed = await _taskRepository.updateTaskStatusOptimistic(
        previousTask: previous,
        newStatus: status,
        onOptimisticUpdate: (optimistic) {
          if (epoch == _sessionEpoch) _replaceTask(optimistic);
        },
        onRollback: (restored) {
          if (epoch == _sessionEpoch) _replaceTask(restored);
        },
      );
      if (epoch != _sessionEpoch || _disposed) return;
      _replaceTask(confirmed);
      await _taskRepository.cacheTasksSnapshot(_tasks);
    } catch (e) {
      if (epoch != _sessionEpoch || _disposed) return;
      _error = e.toString();
      _safeNotify();
      rethrow;
    }
  }

  Future<void> deleteTask(String id) async {
    final epoch = _sessionEpoch;
    await _taskRepository.deleteTask(id);
    if (epoch != _sessionEpoch || _disposed) return;
    _tasks = _tasks.where((t) => t.id != id).toList();
    await _taskRepository.cacheTasksSnapshot(_tasks);
    _safeNotify();
  }

  Future<InspectionTask> saveIir({
    required String taskId,
    required IirReport report,
    String? nextStatus,
  }) async {
    final epoch = _sessionEpoch;
    final updated = await _taskRepository.saveIir(
      taskId: taskId,
      report: report,
      nextStatus: nextStatus,
    );
    if (epoch != _sessionEpoch || _disposed) return updated;
    _replaceTask(updated);
    await _taskRepository.cacheTasksSnapshot(_tasks);
    await loadTasks(silent: true);
    return updated;
  }

  void clearAll() {
    _sessionEpoch++;
    _inFlightLoad = null;
    _tasks = [];
    _isLoading = false;
    _error = null;
    _isFromCache = false;
    _lastSyncedAt = null;
    _safeNotify();
  }

  void _replaceTask(InspectionTask updated) {
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      final next = List<InspectionTask>.from(_tasks);
      next[idx] = updated;
      _tasks = next;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _searchDebounce?.cancel();
    super.dispose();
  }
}
