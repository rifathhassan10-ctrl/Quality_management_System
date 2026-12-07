import 'package:flutter/foundation.dart';

import '../models/iir_report.dart';
import '../models/task.dart';
import '../services/task_service.dart';

class TaskProvider extends ChangeNotifier {
  TaskProvider(this._taskService);

  final TaskService _taskService;

  List<InspectionTask> _tasks = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  String _statusFilter = 'All';

  List<InspectionTask> get tasks => _tasks;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get statusFilter => _statusFilter;

  List<InspectionTask> get filteredTasks {
    return _tasks.where((task) {
      final matchesStatus =
          _statusFilter == 'All' || task.status == _statusFilter;
      if (!matchesStatus) return false;
      final q = _searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return task.title.toLowerCase().contains(q) ||
          task.taskCode.toLowerCase().contains(q) ||
          task.reference.toLowerCase().contains(q) ||
          task.category.toLowerCase().contains(q) ||
          task.subCategory.toLowerCase().contains(q) ||
          (task.serialNumber?.toLowerCase().contains(q) ?? false) ||
          (task.deviceModel?.toLowerCase().contains(q) ?? false) ||
          (task.vendorName?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _statusFilter = status;
    notifyListeners();
  }

  Future<void> loadTasks() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _tasks = await _taskService.fetchTasks();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<InspectionTask> createTask(Map<String, dynamic> payload) async {
    final created = await _taskService.createTask(payload);
    _tasks = [created, ..._tasks];
    notifyListeners();
    return created;
  }

  Future<void> updateTaskStatus(String id, String status) async {
    final updated = await _taskService.updateTask(id, {'status': status});
    _replaceTask(updated);
  }

  Future<void> deleteTask(String id) async {
    await _taskService.deleteTask(id);
    _tasks.removeWhere((t) => t.id == id);
    notifyListeners();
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
    _replaceTask(updated);
    return updated;
  }

  void _replaceTask(InspectionTask updated) {
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      _tasks[idx] = updated;
      notifyListeners();
    }
  }
}
