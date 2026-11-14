import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// A mixin for [ChangeNotifier] that provides [safeNotifyListeners].
///
/// If [notifyListeners] is triggered during persistent or post-frame callbacks
/// (such as during frame rendering or MouseTracker updates), execution is safely
/// deferred to a microtask after the current callback phase completes.
mixin SafeNotifier on ChangeNotifier {
  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void safeNotifyListeners() {
    if (_isDisposed) return;
    final binding = WidgetsBinding.instance;
    final phase = binding.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.postFrameCallbacks) {
      Future.microtask(() {
        if (!_isDisposed) {
          notifyListeners();
        }
      });
    } else {
      notifyListeners();
    }
  }
}
