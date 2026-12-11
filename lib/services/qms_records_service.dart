import '../models/complaint.dart';
import '../models/ncr.dart';
import 'api_client.dart';

class QmsRecordsService {
  QmsRecordsService(this._api);

  final ApiClient _api;

  Future<List<NcrRecord>> fetchNcrs() async {
    final res = await _api.get('/ncrs');
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(NcrRecord.fromJson)
        .toList();
  }

  Future<List<ComplaintRecord>> fetchComplaints() async {
    final res = await _api.get('/complaints');
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ComplaintRecord.fromJson)
        .toList();
  }

  Future<ComplaintRecord> createComplaint(Map<String, dynamic> payload) async {
    final res = await _api.post('/complaints', body: payload);
    final data = res['data'] as Map<String, dynamic>? ?? res;
    return ComplaintRecord.fromJson(data);
  }

  Future<Map<String, dynamic>> fetchRbacMatrix() async {
    final res = await _api.get('/rbac');
    final data = res['data'] as Map<String, dynamic>? ?? res;
    return data;
  }
}
