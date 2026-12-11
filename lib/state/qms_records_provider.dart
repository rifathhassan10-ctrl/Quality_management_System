import 'package:flutter/foundation.dart';

import '../core/network/connectivity_service.dart';
import '../models/complaint.dart';
import '../models/ncr.dart';
import '../services/qms_records_service.dart';

class QmsRecordsProvider extends ChangeNotifier {
  QmsRecordsProvider(this._service, this._connectivity);

  final QmsRecordsService _service;
  final ConnectivityService _connectivity;

  List<NcrRecord> _ncrs = [];
  List<ComplaintRecord> _complaints = [];
  Map<String, dynamic>? _rbacMatrix;
  bool _isLoadingNcrs = false;
  bool _isLoadingComplaints = false;
  bool _isLoadingRbac = false;
  String? _error;

  Future<void>? _inFlightNcrs;
  Future<void>? _inFlightComplaints;
  Future<void>? _inFlightRbac;
  int _sessionEpoch = 0;
  bool _disposed = false;

  List<NcrRecord> get ncrs => _ncrs;
  List<NcrRecord> get drns => _ncrs.where((n) => n.hasDrn).toList();
  List<ComplaintRecord> get complaints => _complaints;
  Map<String, dynamic>? get rbacMatrix => _rbacMatrix;
  bool get isLoadingNcrs => _isLoadingNcrs;
  bool get isLoadingComplaints => _isLoadingComplaints;
  bool get isLoadingRbac => _isLoadingRbac;
  String? get error => _error;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadNcrs({bool silent = false}) {
    final existing = _inFlightNcrs;
    if (existing != null) return existing;
    final epoch = _sessionEpoch;
    late final Future<void> future;
    future = _runLoadNcrs(silent: silent, epoch: epoch).whenComplete(() {
      if (identical(_inFlightNcrs, future)) _inFlightNcrs = null;
    });
    _inFlightNcrs = future;
    return future;
  }

  Future<void> _runLoadNcrs({required bool silent, required int epoch}) async {
    if (!silent) {
      _isLoadingNcrs = true;
      _error = null;
      _safeNotify();
    }
    try {
      final reachable = _connectivity.isApiReachable ||
          await _connectivity.verifyApiReachability();
      if (!reachable) return;
      final list = await _service.fetchNcrs();
      if (epoch != _sessionEpoch || _disposed) return;
      _ncrs = list;
      _error = null;
    } catch (e) {
      if (epoch != _sessionEpoch || _disposed) return;
      _error = e.toString();
    } finally {
      if (epoch == _sessionEpoch && !_disposed) {
        _isLoadingNcrs = false;
        _safeNotify();
      }
    }
  }

  Future<void> loadComplaints({bool silent = false}) {
    final existing = _inFlightComplaints;
    if (existing != null) return existing;
    final epoch = _sessionEpoch;
    late final Future<void> future;
    future = _runLoadComplaints(silent: silent, epoch: epoch).whenComplete(() {
      if (identical(_inFlightComplaints, future)) _inFlightComplaints = null;
    });
    _inFlightComplaints = future;
    return future;
  }

  Future<void> _runLoadComplaints({
    required bool silent,
    required int epoch,
  }) async {
    if (!silent) {
      _isLoadingComplaints = true;
      _error = null;
      _safeNotify();
    }
    try {
      final reachable = _connectivity.isApiReachable ||
          await _connectivity.verifyApiReachability();
      if (!reachable) return;
      final list = await _service.fetchComplaints();
      if (epoch != _sessionEpoch || _disposed) return;
      _complaints = list;
      _error = null;
    } catch (e) {
      if (epoch != _sessionEpoch || _disposed) return;
      _error = e.toString();
    } finally {
      if (epoch == _sessionEpoch && !_disposed) {
        _isLoadingComplaints = false;
        _safeNotify();
      }
    }
  }

  Future<ComplaintRecord> createComplaint(Map<String, dynamic> payload) async {
    final epoch = _sessionEpoch;
    final created = await _service.createComplaint(payload);
    if (epoch != _sessionEpoch || _disposed) return created;
    _complaints = [created, ..._complaints];
    _safeNotify();
    await loadComplaints(silent: true);
    return created;
  }

  Future<void> loadRbacMatrix() {
    final existing = _inFlightRbac;
    if (existing != null) return existing;
    final epoch = _sessionEpoch;
    late final Future<void> future;
    future = _runLoadRbac(epoch: epoch).whenComplete(() {
      if (identical(_inFlightRbac, future)) _inFlightRbac = null;
    });
    _inFlightRbac = future;
    return future;
  }

  Future<void> _runLoadRbac({required int epoch}) async {
    _isLoadingRbac = true;
    _safeNotify();
    try {
      final reachable = _connectivity.isApiReachable ||
          await _connectivity.verifyApiReachability();
      if (!reachable) return;
      final data = await _service.fetchRbacMatrix();
      if (epoch != _sessionEpoch || _disposed) return;
      _rbacMatrix = data;
    } catch (_) {
      // Keep local RolePermissions fallback if /rbac is unavailable
    } finally {
      if (epoch == _sessionEpoch && !_disposed) {
        _isLoadingRbac = false;
        _safeNotify();
      }
    }
  }

  void clearAll() {
    _sessionEpoch++;
    _inFlightNcrs = null;
    _inFlightComplaints = null;
    _inFlightRbac = null;
    _ncrs = [];
    _complaints = [];
    _rbacMatrix = null;
    _isLoadingNcrs = false;
    _isLoadingComplaints = false;
    _isLoadingRbac = false;
    _error = null;
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
