import '../config/app_config.dart';
import '../models/iir_report.dart';
import '../models/task.dart';
import 'api_client.dart';
import 'mock_seed_service.dart';

class TaskService {
  TaskService(this._api);

  final ApiClient _api;

  Future<List<InspectionTask>> fetchTasks() async {
    try {
      final res = await _api.get('/tasks');
      final list = (res['data'] as List?) ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(InspectionTask.fromJson)
          .toList();
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      return List<InspectionTask>.from(MockSeedService.instance.tasks);
    }
  }

  Future<InspectionTask> createTask(Map<String, dynamic> payload) async {
    try {
      final res = await _api.post('/tasks', body: payload);
      final data = res['data'] as Map<String, dynamic>? ?? res;
      return InspectionTask.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      final id = 'tsk-${DateTime.now().millisecondsSinceEpoch}';
      final code = (payload['taskCode']?.toString().trim().isNotEmpty ?? false)
          ? payload['taskCode'].toString().trim()
          : 'TSK-${10000 + MockSeedService.instance.tasks.length + 1}';
      final task = InspectionTask.fromJson({
        ...payload,
        '_id': id,
        'taskCode': code,
        'status': payload['status'] ?? 'To Do',
        'reference': payload['reference'] ??
            'IIR/${payload['category'] == 'Device Inspection' ? 'DEV' : 'GEN'}/26-27/00${MockSeedService.instance.tasks.length + 11}',
      });
      MockSeedService.instance.tasks.insert(0, task);
      return task;
    }
  }

  Future<InspectionTask> updateTask(
    String id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final res = await _api.patch('/tasks/$id', body: payload);
      final data = res['data'] as Map<String, dynamic>? ?? res;
      return InspectionTask.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      final idx = MockSeedService.instance.tasks.indexWhere((t) => t.id == id);
      if (idx == -1) throw const ApiException('Task not found', statusCode: 404);
      final current = MockSeedService.instance.tasks[idx];
      final updated = current.copyWith(
        status: payload['status']?.toString(),
        serialNumber: payload['serialNumber']?.toString(),
        progressCompleted: (payload['progressCompleted'] as num?)?.toInt(),
      );
      MockSeedService.instance.tasks[idx] = updated;
      return updated;
    }
  }

  Future<void> deleteTask(String id) async {
    try {
      await _api.delete('/tasks/$id');
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      MockSeedService.instance.tasks.removeWhere((t) => t.id == id);
    }
  }

  Future<InspectionTask> saveIir({
    required String taskId,
    required IirReport report,
    String? nextStatus,
  }) async {
    try {
      final res = await _api.put(
        '/tasks/$taskId/iir',
        body: {
          ...report.toJson(),
          if (nextStatus != null) 'status': nextStatus,
        },
      );
      final data = res['data'] as Map<String, dynamic>? ?? res;
      return InspectionTask.fromJson(data);
    } on ApiException catch (e) {
      if (!e.isNetworkError || !AppConfig.enableOfflineFallback) rethrow;
      final idx =
          MockSeedService.instance.tasks.indexWhere((t) => t.id == taskId);
      if (idx == -1) throw const ApiException('Task not found', statusCode: 404);
      final current = MockSeedService.instance.tasks[idx];
      final progress = nextStatus == 'Complete'
          ? 4
          : (nextStatus == 'Review' ? 3 : 2);
      final updated = current.copyWith(
        iirReport: report,
        serialNumber: report.deviceSerialNumber.isNotEmpty
            ? report.deviceSerialNumber
            : current.serialNumber,
        status: nextStatus ?? current.status,
        progressCompleted: progress,
      );
      MockSeedService.instance.tasks[idx] = updated;
      return updated;
    }
  }
}
