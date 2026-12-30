part of 'toast.dart';

/// Queueing, promotion and teardown.
extension _ToastEngine on Toast {
  ToastHandle _show(
    ToastConfig config, {
    required Duration delay,
    required bool replaceGroup,
  }) {
    final position = config.position;
    final active = _activeToasts.putIfAbsent(position, () => <ToastItem>[]);
    final pending = _pendingToasts.putIfAbsent(position, () => <ToastItem>[]);

    ToastItem? twin;
    for (final existing
        in active.followedBy(pending).followedBy(_delayed(position))) {
      // A toast on its way out is as good as gone; matching it would swallow
      // the new one and hand back a handle that is about to go inactive.
      if (!existing.isLeaving && existing.config == config) {
        twin = existing;
        break;
      }
    }

    // Before any early return: a merged or dropped repeat still replaces.
    if (replaceGroup) {
      _dismissWhere(
        null,
        (other) =>
            other.group == config.group && !identical(other, twin?.config),
      );
    }

    if (twin != null) {
      twin.repeatCount++;
      if (config.restartOnDuplicate) {
        twin.elapsed = Duration.zero;
        _startTimer(twin);
      }
      if (twin.config.showRepeatCount) _refresh(twin);
      return _handleOf(twin);
    }

    if (_recent.containsKey((position, config))) {
      return ToastHandle._(
        _nextId++,
        Future.value(),
        Future.value(ToastDismissReason.dismissed),
      );
    }

    final item = ToastItem(id: _nextId++, config: config);
    item.onClose = (reason) => _onClose(item, reason);
    _byId[item.id] = item;
    unawaited(item.closed.whenComplete(() => _byId.remove(item.id)));
    _emit(ToastEventType.added, item);
    if (delay > Duration.zero) {
      item.delayTimer = Timer(delay, () {
        item.delayTimer = null;
        _enqueue(item);
      });
    } else {
      _enqueue(item);
    }
    return _handleOf(item);
  }

  ToastHandle _handleOf(ToastItem item) =>
      ToastHandle._(item.id, item.closed, item.dismissReason);

  /// Toasts at [position], or anywhere, still waiting out their `delay`.
  Iterable<ToastItem> _delayed(ToastPosition? position) => _byId.values.where(
    (item) =>
        item.delayTimer != null &&
        (position == null || item.config.position == position),
  );

  void _onClose(ToastItem item, ToastDismissReason reason) {
    final window = item.config.dedupeWindow;
    // A toast nobody saw leaves no window behind.
    if (item.shown &&
        window > Duration.zero &&
        reason != ToastDismissReason.reset) {
      final key = (item.config.position, item.config);
      _recent[key]?.cancel();
      _recent[key] = Timer(window, () => _recent.remove(key));
    }
    _emit(ToastEventType.closed, item, reason);
  }

  void _emit(
    ToastEventType type,
    ToastItem item, [
    ToastDismissReason? reason,
  ]) {
    if (!Toast._events.hasListener) return;
    final config = item.config;
    Toast._events.add(
      ToastEvent(
        type: type,
        handle: _handleOf(item),
        title: config.title,
        description: config.description,
        style: config.style,
        position: config.position,
        group: config.group,
        reason: reason,
      ),
    );
  }

  /// Queues [item], then lets [_promote] put it on screen if there is room.
  void _enqueue(ToastItem item) {
    final position = item.config.position;
    final pending = _pendingToasts[position]!;
    // After the last item of equal or higher priority, so ties stay FIFO.
    final at = pending.lastIndexWhere(
      (each) => each.config.priority.index >= item.config.priority.index,
    );
    pending.insert(at + 1, item);
    _promote(position);
    // Promotion may have taken room; whatever still overflows is dropped from
    // the back, which is the lowest priority and newest.
    // Toasts that only wait for the next frame do not count against the cap.
    final room = _queueHeld
        ? 0
        : math.max(
            0,
            Toast.maxVisibleAt(position) - _activeToasts[position]!.length,
          );
    while (pending.length > Toast.maxQueued + room) {
      final dropped = pending.removeLast();
      dropped.release(ToastDismissReason.overflow);
      dropped.config.onDismissed?.call();
    }
    _drainLater(position);
  }

  /// Puts [item] on screen. Returns false, having changed nothing, when there
  /// is no overlay to insert it into yet.
  bool _addToast(ToastItem item) {
    final position = item.config.position;
    final overlay = Toast.navigatorKey?.currentState?.overlay;
    if (overlay == null) return false;

    final entry = _ensureEntry(position, overlay);
    final controller = AnimationController(
      vsync: Toast._ticker,
      duration: item.config.animationDuration,
    );
    item
      ..controller = controller
      ..shown = true;
    if (item.config.showProgress) {
      item.progress = AnimationController(
        vsync: Toast._ticker,
        // A countdown is information, so reduced motion must not speed it up.
        animationBehavior: AnimationBehavior.preserve,
      );
    }
    item.animation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final active = _activeToasts[position]!;
    // The bottom stack grows downwards and the other two grow away from their
    // anchor, so the newest toast goes to whichever end reads as "latest".
    active.insert(position == ToastPosition.bottom ? active.length : 0, item);
    controller.forward();
    entry.markNeedsBuild();
    _emit(ToastEventType.shown, item);

    _startTimer(item);
    final onShow = item.config.onShow;
    if (onShow != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!item.isClosed && !item.isLeaving) onShow();
      });
    }
    return true;
  }

  /// Moves queued toasts onto the screen while [position] has free slots.
  void _promote(ToastPosition position) {
    // Inserting into the overlay from `initState` or `build` would mark an
    // ancestor dirty mid-build, so that case waits for the frame to end.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      return;
    }
    final pending = _pendingToasts[position];
    final active = _activeToasts[position];
    if (pending == null || active == null) return;

    // A replaced navigator took the stack with it; toasts that never time out
    // would otherwise hold its slots for good.
    final host = _hostOverlays[position];
    final overlay = Toast.navigatorKey?.currentState?.overlay;
    if (host != null && overlay != null && host != overlay) _discard(position);

    if (_queueHeld) return;
    while (pending.isNotEmpty && active.length < Toast.maxVisibleAt(position)) {
      if (!_addToast(pending.first)) return;
      pending.removeAt(0);
    }
  }

  /// Books a post-frame [_promote] when [position] has room but toasts are
  /// still waiting — the navigator has not mounted, or a build is in flight.
  void _drainLater(ToastPosition position) {
    final pending = _pendingToasts[position];
    final active = _activeToasts[position];
    if (_queueHeld || pending == null || pending.isEmpty) return;
    if (active != null && active.length >= Toast.maxVisibleAt(position)) return;
    if (!_drainScheduled.add(position)) return;

    SchedulerBinding.instance.addPostFrameCallback((_) {
      _drainScheduled.remove(position);
      _promote(position);
      _drainLater(position);
    });
  }

  OverlayEntry _ensureEntry(ToastPosition position, OverlayState overlay) {
    final existing = _overlayEntries[position];
    if (existing != null) {
      // `OverlayEntry.mounted` is no help here: it stays false until the
      // overlay first builds the entry, which is a frame away. Comparing the
      // host instead catches the case that matters — a navigator that was
      // replaced, taking the whole stack off screen with it.
      if (_hostOverlays[position] == overlay) return existing;
      _discard(position);
    }

    final entry = OverlayEntry(builder: (ctx) => _buildOverlay(ctx, position));
    _overlayEntries[position] = entry;
    _hostOverlays[position] = overlay;
    overlay.insert(entry);
    return entry;
  }

  /// Takes [position]'s entry out of its overlay and releases it.
  void _detachEntry(ToastPosition position) {
    final entry = _overlayEntries[position];
    _overlayEntries[position] = null;
    _hostOverlays[position] = null;
    if (entry == null) return;
    entry.remove();
    entry.dispose();
  }

  void _dismiss(ToastItem item, ToastDismissReason reason) {
    _stopTimer(item);
    if (item.isLeaving) return;
    item.reason = reason;

    final controller = item.controller;
    if (controller == null) {
      // Still queued: it never reached the screen, so just drop it.
      _pendingToasts[item.config.position]?.remove(item);
      item.release();
      item.config.onDismissed?.call();
      return;
    }

    item.isLeaving = true;
    controller.reverse().whenComplete(() => _removeToast(item));
  }

  void _removeToast(ToastItem item) {
    final position = item.config.position;
    final active = _activeToasts[position];
    // Already reaped — a swipe and the timer can both land on the same toast.
    if (active == null || !active.remove(item)) return;

    item.release();

    final pending = _pendingToasts[position];
    if (active.isEmpty && (pending == null || pending.isEmpty)) {
      _detachEntry(position);
    } else {
      _overlayEntries[position]?.markNeedsBuild();
    }

    // Promote first: a throwing callback must not leave the queue stuck.
    _promote(position);
    item.config.onDismissed?.call();
  }

  void _dismissWhere(
    ToastPosition? position,
    bool Function(ToastConfig config) matches,
  ) {
    for (final item in _delayed(position).toList()) {
      if (matches(item.config)) _dismiss(item, ToastDismissReason.dismissed);
    }
    for (final each in _positions(position)) {
      final dropped = <ToastItem>[];
      _pendingToasts[each]?.removeWhere((item) {
        if (!matches(item.config)) return false;
        dropped.add(item);
        return true;
      });
      for (final item in dropped) {
        item.release(ToastDismissReason.dismissed);
        item.config.onDismissed?.call();
      }
      // Copied, since dismissing mutates the active list.
      for (final item in _activeToasts[each]?.toList() ?? const <ToastItem>[]) {
        if (matches(item.config)) _dismiss(item, ToastDismissReason.dismissed);
      }
    }
  }

  void _reset() {
    _drainScheduled.clear();
    _queueHeld = false;
    _pausedAll = false;
    for (final item in _delayed(null).toList()) {
      item.release();
    }
    for (final position in ToastPosition.values) {
      _pendingToasts[position]?.forEach((item) => item.release());
      _pendingToasts[position]?.clear();
      _discard(position);
    }
    // Last, as releasing the toasts above must not leave a window behind.
    for (final timer in _recent.values) {
      timer.cancel();
    }
    _recent.clear();
  }

  /// Tears down everything on screen at [position] without animating it out.
  void _discard(ToastPosition position) {
    for (final item in _activeToasts[position] ?? const <ToastItem>[]) {
      item.release();
    }
    _activeToasts[position]?.clear();
    _detachEntry(position);
  }

  /// Rebuilds [item]'s card, leaving its neighbours as they are.
  void _refresh(ToastItem item) {
    item.view = null;
    final position = item.config.position;
    _outsideBuild(() => _overlayEntries[position]?.markNeedsBuild());
  }

  /// Runs [change] now, or after the frame when called from `build` or
  /// `initState`, where marking the overlay dirty would throw.
  void _outsideBuild(VoidCallback change) {
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      binding.addPostFrameCallback((_) => change());
    } else {
      change();
    }
  }

  Iterable<ToastPosition> _positions(ToastPosition? position) =>
      position == null ? ToastPosition.values : [position];

  int _countIn(
    Map<ToastPosition, Iterable<ToastItem>> source,
    ToastPosition? position,
  ) => _positions(
    position,
  ).fold(0, (sum, each) => sum + (source[each]?.length ?? 0));
}
