import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

/// Centralized network connectivity, API reachability, app lifecycle, and
/// controlled foreground polling coordinator.
///
/// This is the single [WidgetsBindingObserver] in the application.
/// Network connectivity alone never triggers synchronization: [verifyApiReachability]
/// must succeed via [healthCheck] before [isApiReachable] becomes true.
class ConnectivityService extends ChangeNotifier with WidgetsBindingObserver {
  ConnectivityService({
    required Future<bool> Function() healthCheck,
    Connectivity? connectivity,
    Stream<List<ConnectivityResult>>? connectivityStream,
    Duration pollingInterval = const Duration(seconds: 30),
    bool observeLifecycle = true,
  })  : _healthCheck = healthCheck,
        _connectivity = connectivity ?? Connectivity(),
        _connectivityStreamOverride = connectivityStream,
        _pollingInterval = pollingInterval,
        _observeLifecycle = observeLifecycle;

  final Future<bool> Function() _healthCheck;
  final Connectivity _connectivity;
  final Stream<List<ConnectivityResult>>? _connectivityStreamOverride;
  final Duration _pollingInterval;
  final bool _observeLifecycle;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _pollingTimer;
  Future<void> Function()? _onPollTick;
  Future<bool>? _inFlightReachability;

  bool _initialized = false;
  bool _disposed = false;
  bool _hasNetwork = true;
  bool _isApiReachable = false;
  bool _isForeground = true;
  bool _pollingEnabled = false;

  bool get hasNetwork => _hasNetwork;
  bool get isApiReachable => _isApiReachable;
  bool get isForeground => _isForeground;
  bool get isPollingActive => _pollingTimer != null && _pollingTimer!.isActive;

  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    _initialized = true;

    if (_observeLifecycle) {
      WidgetsBinding.instance.addObserver(this);
    }

    if (_connectivityStreamOverride != null) {
      _connectivitySub = _connectivityStreamOverride.listen(_handleNetwork);
    } else {
      try {
        final initial = await _connectivity.checkConnectivity();
        _hasNetwork = _hasActiveTransport(initial);
      } catch (_) {
        _hasNetwork = true;
      }
      _connectivitySub =
          _connectivity.onConnectivityChanged.listen(_handleNetwork);
    }

    await verifyApiReachability();
  }

  void configurePolling({
    required bool enabled,
    required Future<void> Function() onPollTick,
  }) {
    final wasEnabled = _pollingEnabled;
    _pollingEnabled = enabled;
    _onPollTick = onPollTick;
    if (wasEnabled == enabled && isPollingActive == (enabled && _isForeground && _isApiReachable)) {
      return;
    }
    _syncPollingTimer(triggerImmediate: enabled);
  }

  Future<bool> verifyApiReachability() async {
    if (_disposed) return false;
    if (_inFlightReachability != null) {
      return _inFlightReachability!;
    }

    final future = _runReachabilityCheck();
    _inFlightReachability = future;
    try {
      return await future;
    } finally {
      _inFlightReachability = null;
    }
  }

  Future<bool> _runReachabilityCheck() async {
    if (!_hasNetwork) {
      _updateReachability(false);
      return false;
    }

    bool reachable = false;
    try {
      reachable = await _healthCheck();
    } catch (_) {
      reachable = false;
    }

    if (_disposed) return false;
    _updateReachability(reachable);
    return reachable;
  }

  void _handleNetwork(List<ConnectivityResult> results) {
    if (_disposed) return;
    final nextHasNetwork = _hasActiveTransport(results);
    final changed = nextHasNetwork != _hasNetwork;
    _hasNetwork = nextHasNetwork;

    if (!nextHasNetwork) {
      _updateReachability(false);
    } else {
      verifyApiReachability();
    }

    if (changed) {
      notifyListeners();
    }
  }

  void _updateReachability(bool reachable) {
    final changed = _isApiReachable != reachable;
    _isApiReachable = reachable;
    _syncPollingTimer(triggerImmediate: changed && reachable);
    if (changed && !_disposed) {
      notifyListeners();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    final nextForeground = state == AppLifecycleState.resumed;
    if (nextForeground == _isForeground) return;
    _isForeground = nextForeground;
    _syncPollingTimer(triggerImmediate: _isForeground && _isApiReachable);

    if (_isForeground && _hasNetwork) {
      verifyApiReachability();
    }
    notifyListeners();
  }

  Future<void>? _inFlightPollTick;

  void _syncPollingTimer({bool triggerImmediate = false}) {
    final shouldPoll = !_disposed &&
        _pollingEnabled &&
        _isForeground &&
        _isApiReachable &&
        _onPollTick != null;

    if (!shouldPoll) {
      _pollingTimer?.cancel();
      _pollingTimer = null;
      return;
    }

    if (_pollingTimer == null || !_pollingTimer!.isActive) {
      _pollingTimer = Timer.periodic(_pollingInterval, (_) async {
        if (_disposed || !_isForeground || !_hasNetwork || !_pollingEnabled) {
          return;
        }
        final reachable = await verifyApiReachability();
        if (reachable && !_disposed && _isForeground && _pollingEnabled) {
          await _runPollTick();
        }
      });
    }

    if (triggerImmediate) {
      _runPollTick();
    }
  }

  Future<void> _runPollTick() {
    final existing = _inFlightPollTick;
    if (existing != null) return existing;
    final tick = _onPollTick?.call() ?? Future<void>.value();
    _inFlightPollTick = tick;
    return tick.whenComplete(() {
      if (identical(_inFlightPollTick, tick)) {
        _inFlightPollTick = null;
      }
    });
  }

  static bool _hasActiveTransport(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  @override
  void dispose() {
    _disposed = true;
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _connectivitySub?.cancel();
    _connectivitySub = null;
    if (_observeLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }
}
