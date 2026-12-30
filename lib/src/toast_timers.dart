part of 'toast.dart';

/// Starting, stopping and holding the dismissal timers.
extension _ToastTimers on Toast {
  /// (Re)starts [item]'s dismissal timer and countdown, unless something is
  /// holding it, it has none or it is leaving.
  void _startTimer(ToastItem item) {
    _stopTimer(item);
    final config = item.config;
    final duration = config.duration;
    if (duration > Duration.zero &&
        item.holds == 0 &&
        !item.paused &&
        !_pausedAll &&
        !_isSuspended &&
        item.controller != null &&
        !item.isLeaving) {
      if (!config.resumeRemaining) item.elapsed = Duration.zero;
      final left = duration - item.elapsed;
      item.timer = Timer(
        left > Duration.zero ? left : Duration.zero,
        () => _dismiss(item, ToastDismissReason.timeout),
      );
      if (config.resumeRemaining) {
        item.elapsedTimer = Timer.periodic(
          Toast._elapsedStep,
          (_) => item.elapsed += Toast._elapsedStep,
        );
      }
      item.progress?.duration = duration;
      final from = item.elapsed.inMicroseconds / duration.inMicroseconds;
      _outsideBuild(() {
        // Stopped or closed again before the frame ended.
        if (item.timer != null) item.progress?.forward(from: from);
      });
    }
  }

  void _stopTimer(ToastItem item) {
    item.timer?.cancel();
    item.timer = null;
    item.elapsedTimer?.cancel();
    item.elapsedTimer = null;
    item.progress?.stop();
  }

  bool get _isSuspended =>
      Toast.pauseInBackground &&
      const {
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.detached,
      }.contains(SchedulerBinding.instance.lifecycleState);

  /// Stops or restarts every timer after the app's lifecycle changed.
  void _syncTimers() {
    for (final item in _activeToasts.values.expand((items) => items)) {
      if (_isSuspended) {
        _stopTimer(item);
      } else if (item.timer == null) {
        _startTimer(item);
      }
    }
  }

  void _setPaused(int id, bool paused) {
    final item = _byId[id];
    if (item == null || item.isLeaving || item.paused == paused) return;
    item.paused = paused;
    _startTimer(item);
  }

  /// A pointer started holding [item]; its timer stays stopped until every
  /// holder has let go.
  void _hold(ToastItem item) {
    item.holds++;
    _stopTimer(item);
  }

  void _release(ToastItem item) {
    if (item.holds > 0) item.holds--;
    _startTimer(item);
  }
}
