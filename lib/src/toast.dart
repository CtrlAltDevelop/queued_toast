import 'dart:async';
import 'dart:ui';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'defaults.dart';
import 'enums.dart';
import 'models.dart';
import 'toast_theme.dart';

part 'toast_handle.dart';
part 'toast_view.dart';

/// Wraps a toast in its own enter and exit transition. [animation] runs from 0
/// to 1 on the way in and back to 0 on the way out.
typedef ToastTransitionBuilder =
    Widget Function(
      BuildContext context,
      Animation<double> animation,
      Widget child,
    );

/// Drives the toast animations without borrowing a widget's ticker.
///
/// Tying the controllers to the navigator's `OverlayState` would make a
/// navigator teardown while a toast is on screen throw, so the toasts own
/// their tickers and dispose them themselves.
class _ToastTickerProvider implements TickerProvider {
  const _ToastTickerProvider();

  @override
  Ticker createTicker(TickerCallback onTick) =>
      Ticker(onTick, debugLabel: 'queued_toast');
}

/// Shows overlay toasts that queue per screen position.
///
/// Call [init] once with your root navigator key, then [show] from anywhere —
/// no `BuildContext` is needed at the call site, so toasts can be raised from
/// blocs, repositories and other non-widget code.
///
/// Each [ToastPosition] keeps its own queue. At most [maxVisible] toasts per
/// position are on screen at a time; the rest wait. A toast whose title and
/// description match one already visible or already queued is dropped rather
/// than shown twice, and [show] hands back the existing one's handle.
class Toast {
  Toast._();

  /// The lazily created singleton that owns the queues and overlay entries.
  static Toast get instance => _instance ??= Toast._();

  static Toast? _instance;

  /// The navigator whose overlay hosts the toasts.
  ///
  /// Set by [init]. [show] throws while this is null.
  static GlobalKey<NavigatorState>? navigatorKey;

  /// Colours and text styles applied to every toast, unless overridden per call.
  static ToastTheme theme = const ToastTheme();

  /// Fallbacks for the options a [show] call leaves out.
  static ToastDefaults defaults = const ToastDefaults();

  /// Whether timers stop while the app is in the background. Set by [init].
  static bool get pauseInBackground => _lifecycle != null;

  static AppLifecycleListener? _lifecycle;

  /// The [maxVisible] used when [init] is not told otherwise.
  static const int defaultMaxVisible = 5;

  /// How many toasts one position shows at once before the rest queue.
  static int maxVisible = defaultMaxVisible;

  /// The [maxQueued] used unless set otherwise.
  static const int defaultMaxQueued = 100;

  /// How many toasts one position keeps waiting. When a new toast overflows
  /// this, the lowest priority (then newest) waiting one is dropped, running
  /// its `onDismissed`. Keeps a runaway producer from growing memory forever.
  static int maxQueued = defaultMaxQueued;

  /// Wires up the toast overlay. Call once, before [show].
  ///
  /// [navigatorKey] must be the same key passed to your `MaterialApp`, since
  /// toasts are inserted into that navigator's overlay. Pass [theme] to restyle
  /// every toast at once, and [maxVisible] to change how many toasts a single
  /// position shows before the rest queue, [defaults] to set app-wide options,
  /// and [pauseInBackground] to hold every timer while the app is hidden; each
  /// one starts over in full when the app returns.
  ///
  /// Calling [init] again with a different key clears anything still on screen,
  /// since it belonged to the old navigator.
  static void init({
    required GlobalKey<NavigatorState> navigatorKey,
    ToastTheme? theme,
    int maxVisible = defaultMaxVisible,
    ToastDefaults? defaults,
    bool pauseInBackground = false,
  }) {
    assert(maxVisible >= 1, 'maxVisible must be at least 1.');
    if (Toast.navigatorKey != null && Toast.navigatorKey != navigatorKey) {
      instance._reset();
    }
    Toast.navigatorKey = navigatorKey;
    Toast.maxVisible = maxVisible;
    if (theme != null) {
      Toast.theme = theme;
    }
    if (defaults != null) {
      Toast.defaults = defaults;
    }
    _lifecycle?.dispose();
    _lifecycle = null;
    if (pauseInBackground) {
      WidgetsFlutterBinding.ensureInitialized();
      _lifecycle = AppLifecycleListener(
        onStateChange: (_) => instance._syncTimers(),
      );
    }
  }

  /// Shows a toast, or queues it if [position] already has [maxVisible] on
  /// screen.
  ///
  /// Only [description] is required. [style] picks the default background
  /// colour and icon, both of which [bgColor], [textColor] and [icon] override
  /// for this call alone.
  ///
  /// The toast slides and fades in over [animationDuration], stays for
  /// [duration], then animates out and releases its slot to the next queued
  /// toast. Pass [Duration.zero] as [duration] to keep it up until something
  /// dismisses it — the returned [ToastHandle], [dismissAll], a tap, or a swipe.
  ///
  /// [offset] moves a `top` or `bottom` toast away from that edge by a fixed
  /// number of logical pixels, measured on top of [margin] and the safe area.
  /// Left null it falls back to 30% of the screen height, and it is ignored at
  /// [ToastPosition.center]. Only the offset of the oldest toast still on
  /// screen at a position is applied, since one position is one stack.
  ///
  /// A toast is transparent to pointers unless it is given something to do
  /// with them: [onTap], [dismissOnTap], [dismissOnSwipe] or [onAction]. That
  /// keeps the default toast from ever stealing a tap from the screen below.
  /// [actionLabel] adds a trailing button that runs [onAction] and dismisses
  /// the toast. [onDismissed] runs once the toast has left, however it went.
  /// While a mouse rests on an interactive toast its [duration] timer is held,
  /// so a button can be reached; [pauseOnHover] turns that off.
  ///
  /// [onShow] runs once the toast is on screen, after the frame that first
  /// draws it, so it is the place for haptics or a sound:
  /// `onShow: HapticFeedback.lightImpact`. A toast that waits in the queue
  /// fires it only when it gets its slot, and a toast that is dismissed
  /// before that frame never fires it.
  ///
  /// A screen reader announces the title and description as one live message.
  /// Pass [semanticLabel] to announce something else, such as a fuller
  /// sentence than the visible text.
  ///
  /// Pass [builder] to draw the card's content yourself. It replaces the icon,
  /// title and description (still used for de-duplication) and the default
  /// background, but not the shadow, sizing, animation, timer or queueing. The
  /// toast counts as interactive, so the content can hold buttons; call
  /// `handle.dismiss()` from them to close it.
  ///
  /// Identical toasts are de-duplicated: if one with the same title and
  /// description is already visible or pending at this position, this call
  /// shows nothing new and returns the handle of that existing toast.
  ///
  /// Pass [dedupeKey] to decide what counts as identical yourself: toasts with
  /// equal keys are merged whatever they say (the first one's content stays),
  /// and a keyed toast never merges with an unkeyed one.
  ///
  /// Pass [restartOnDuplicate] to make such a repeat restart the visible
  /// toast's [duration] timer, so a message that keeps being raised stays up
  /// instead of timing out mid-burst.
  ///
  /// [showProgress] draws a bar that empties as [duration] runs out, and
  /// [showCloseButton] adds a trailing close button (which makes the toast
  /// interactive; a [builder] draws its own). [alignment] places the toast at
  /// the start or end of its stack. [group] tags it for [dismissGroup].
  /// [transitionBuilder] replaces the slide and fade; it is skipped, like them,
  /// when the platform asks for reduced motion.
  ///
  /// Options left null come from [defaults].
  ///
  /// Throws if [init] has not been called.
  static ToastHandle show({
    required String description,
    double iconSize = 20.0,
    double elevation = 6.0,
    double borderRadius = 14.0,
    double? maxWidth,
    ToastStyle? style,
    ToastPosition? position,
    Duration? duration,
    Duration? animationDuration,
    EdgeInsets padding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 12,
    ),
    EdgeInsets? margin,
    bool? dismissOnTap,
    bool? dismissOnSwipe,
    bool pauseOnHover = true,
    bool pauseOnTouch = true,
    bool restartOnDuplicate = false,
    bool showRepeatCount = false,
    ToastPriority priority = ToastPriority.normal,
    DismissDirection swipeDirection = DismissDirection.horizontal,
    double? offset,
    int? maxLines,
    String? title,
    Widget? icon,
    Color? bgColor,
    Color? textColor,
    String? actionLabel,
    VoidCallback? onAction,
    VoidCallback? onTap,
    VoidCallback? onDismissed,
    VoidCallback? onShow,
    String? semanticLabel,
    Widget Function(BuildContext context, ToastHandle handle)? builder,
    Object? dedupeKey,
    Object? group,
    ToastAlignment? alignment,
    bool? showProgress,
    bool? showCloseButton,
    ToastTransitionBuilder? transitionBuilder,
  }) {
    if (navigatorKey == null) {
      throw Exception(
        'Toast not initialized. Please call Toast.init() with the root navigator key.',
      );
    }
    assert(
      duration == null || duration >= Duration.zero,
      'duration must not be negative; use Duration.zero for a toast that '
      'stays until it is dismissed.',
    );
    assert(
      actionLabel == null || onAction != null,
      'actionLabel needs an onAction callback to run.',
    );

    return instance._show(
      ToastConfig(
        position: position ?? defaults.position,
        title: title,
        description: description,
        icon: icon,
        style: style ?? defaults.style,
        duration: duration ?? defaults.duration,
        animationDuration: animationDuration ?? defaults.animationDuration,
        bgColor: bgColor,
        textColor: textColor,
        iconSize: iconSize,
        borderRadius: borderRadius,
        elevation: elevation,
        padding: padding,
        margin: margin ?? defaults.margin,
        maxWidth: maxWidth ?? defaults.maxWidth,
        maxLines: maxLines,
        offset: offset ?? defaults.offset,
        dismissOnTap: dismissOnTap ?? defaults.dismissOnTap,
        dismissOnSwipe: dismissOnSwipe ?? defaults.dismissOnSwipe,
        pauseOnHover: pauseOnHover,
        pauseOnTouch: pauseOnTouch,
        restartOnDuplicate: restartOnDuplicate,
        showRepeatCount: showRepeatCount,
        priority: priority,
        swipeDirection: swipeDirection,
        actionLabel: actionLabel,
        onAction: onAction,
        onTap: onTap,
        onDismissed: onDismissed,
        builder: builder,
        onShow: onShow,
        semanticLabel: semanticLabel,
        dedupeKey: dedupeKey,
        group: group,
        alignment: alignment ?? defaults.alignment,
        showProgress: showProgress ?? defaults.showProgress,
        showCloseButton: showCloseButton ?? defaults.showCloseButton,
        transitionBuilder: transitionBuilder,
      ),
    );
  }

  /// Shows a toast with an undo button that stays for five seconds.
  ///
  /// [onUndo] runs only when the button is pressed, never on timeout. Other
  /// options of [show] can be tuned through the parameters here.
  static ToastHandle undo({
    required String description,
    required VoidCallback onUndo,
    String undoLabel = 'Undo',
    Duration duration = const Duration(seconds: 5),
    ToastPosition? position,
    ToastStyle? style,
    double? offset,
    String? title,
    VoidCallback? onDismissed,
  }) => show(
    // Never merged with a twin, or the second one's [onUndo] would be lost.
    dedupeKey: Object(),
    description: description,
    title: title,
    actionLabel: undoLabel,
    onAction: onUndo,
    duration: duration,
    position: position,
    style: style,
    offset: offset,
    dismissOnSwipe: true,
    onDismissed: onDismissed,
  );

  /// Follows [future] with one toast: [loading] stays up while it runs, then
  /// the same toast turns into the [success] or [error] message and leaves
  /// after [resultDuration].
  ///
  /// Returns [future]'s value, or rethrows its error, so it can wrap an
  /// `await` in place. If the loading toast was dismissed meanwhile, the
  /// result is not shown.
  static Future<T> promise<T>(
    Future<T> future, {
    required String loading,
    required String Function(T value) success,
    required String Function(Object error) error,
    ToastPosition? position,
    Duration? resultDuration,
    double? offset,
  }) async {
    final handle = show(
      // Each future needs its own toast, even with the same loading text.
      dedupeKey: Object(),
      description: loading,
      duration: Duration.zero,
      position: position,
      offset: offset,
      icon: const SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
    try {
      final value = await future;
      instance.updateById(
        handle.id,
        description: success(value),
        style: ToastStyle.success,
        duration: resultDuration ?? defaults.duration,
        clearIcon: true,
      );
      return value;
    } catch (e) {
      instance.updateById(
        handle.id,
        description: error(e),
        style: ToastStyle.error,
        duration: resultDuration ?? defaults.duration,
        clearIcon: true,
      );
      rethrow;
    }
  }

  /// Animates out every toast, and drops everything still queued.
  ///
  /// Pass [position] to clear one stack and leave the others alone.
  static void dismissAll({ToastPosition? position}) =>
      instance._dismissWhere(position, (_) => true);

  /// Animates out the toasts shown with this [group], queued ones included.
  static void dismissGroup(Object group, {ToastPosition? position}) =>
      instance._dismissWhere(position, (config) => config.group == group);

  /// Removes every toast at once, without animating, and clears the queues.
  ///
  /// Unlike [dismissAll] this does not run `onDismissed` callbacks and does
  /// not wait for an animation, which is what makes it the right teardown for
  /// tests and for an app that is disposing its navigator.
  static void reset() => instance._reset();

  /// How many toasts are on screen, at [position] or across all of them.
  static int visibleCount({ToastPosition? position}) =>
      instance._countIn(instance._activeToasts, position);

  /// How many toasts are waiting for a slot, at [position] or across all of
  /// them.
  static int queuedCount({ToastPosition? position}) =>
      instance._countIn(instance._pendingToasts, position);

  static const _ticker = _ToastTickerProvider();

  final Map<ToastPosition, List<ToastItem>> _pendingToasts = {};

  final Map<ToastPosition, List<ToastItem>> _activeToasts = {};

  /// Every toast that has not closed yet, so a handle resolves in O(1).
  final Map<int, ToastItem> _byId = {};

  final Map<ToastPosition, OverlayEntry?> _overlayEntries = {};

  /// The overlay each entry was inserted into, so a replaced navigator is
  /// noticed instead of silently swallowing every later toast.
  final Map<ToastPosition, OverlayState?> _hostOverlays = {};

  /// Positions with a post-frame drain already booked, so a burst of toasts
  /// raised before the navigator mounts books only one.
  final Set<ToastPosition> _drainScheduled = <ToastPosition>{};

  int _nextId = 0;

  ToastHandle _show(ToastConfig config) {
    final position = config.position;
    final active = _activeToasts.putIfAbsent(position, () => <ToastItem>[]);
    final pending = _pendingToasts.putIfAbsent(position, () => <ToastItem>[]);

    for (final existing in active.followedBy(pending)) {
      // A toast on its way out is as good as gone; matching it would swallow
      // the new one and hand back a handle that is about to go inactive.
      if (!existing.isLeaving && existing.config == config) {
        existing.repeatCount++;
        if (config.restartOnDuplicate) _startTimer(existing);
        if (existing.config.showRepeatCount) _refresh(existing);
        return ToastHandle._(
          existing.id,
          existing.closed,
          existing.dismissReason,
        );
      }
    }

    final item = ToastItem(id: _nextId++, config: config);
    _byId[item.id] = item;
    unawaited(item.closed.whenComplete(() => _byId.remove(item.id)));
    _enqueue(item);
    return ToastHandle._(item.id, item.closed, item.dismissReason);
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
    while (pending.length > maxQueued) {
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
    final overlay = navigatorKey?.currentState?.overlay;
    if (overlay == null) return false;

    final entry = _ensureEntry(position, overlay);
    final controller = AnimationController(
      vsync: _ticker,
      duration: item.config.animationDuration,
    );
    item.controller = controller;
    if (item.config.showProgress) {
      item.progress = AnimationController(
        vsync: _ticker,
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

    _startTimer(item);
    final onShow = item.config.onShow;
    if (onShow != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!item.isClosed && !item.isLeaving) onShow();
      });
    }
    return true;
  }

  /// (Re)starts [item]'s dismissal timer and countdown, unless something is
  /// holding it, it has none or it is leaving.
  void _startTimer(ToastItem item) {
    _stopTimer(item);
    final duration = item.config.duration;
    if (duration > Duration.zero &&
        item.holds == 0 &&
        !item.paused &&
        !_isSuspended &&
        item.controller != null &&
        !item.isLeaving) {
      item.timer = Timer(
        duration,
        () => _dismiss(item, ToastDismissReason.timeout),
      );
      item.progress?.duration = duration;
      item.progress?.forward(from: 0);
    }
  }

  void _stopTimer(ToastItem item) {
    item.timer?.cancel();
    item.timer = null;
    item.progress?.stop();
  }

  bool get _isSuspended =>
      pauseInBackground &&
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

    while (pending.isNotEmpty && active.length < maxVisible) {
      if (!_addToast(pending.first)) return;
      pending.removeAt(0);
    }
  }

  /// Books a post-frame [_promote] when [position] has room but toasts are
  /// still waiting — the navigator has not mounted, or a build is in flight.
  void _drainLater(ToastPosition position) {
    final pending = _pendingToasts[position];
    final active = _activeToasts[position];
    if (pending == null || pending.isEmpty) return;
    if (active != null && active.length >= maxVisible) return;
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
    for (final each in _positions(position)) {
      final pending = _pendingToasts[each];
      if (pending != null) {
        final dropped = pending
            .where((item) => matches(item.config))
            .toList(growable: false);
        pending.removeWhere(dropped.contains);
        for (final item in dropped) {
          item.release(ToastDismissReason.dismissed);
          item.config.onDismissed?.call();
        }
      }
      // Copied, since dismissing mutates the active list.
      for (final item in _activeToasts[each]?.toList() ?? const <ToastItem>[]) {
        if (matches(item.config)) _dismiss(item, ToastDismissReason.dismissed);
      }
    }
  }

  void _reset() {
    _drainScheduled.clear();
    for (final position in ToastPosition.values) {
      _pendingToasts[position]?.forEach((item) => item.release());
      _pendingToasts[position]?.clear();
      _discard(position);
    }
  }

  /// Tears down everything on screen at [position] without animating it out.
  void _discard(ToastPosition position) {
    for (final item in _activeToasts[position] ?? const <ToastItem>[]) {
      item.release();
    }
    _activeToasts[position]?.clear();
    _detachEntry(position);
  }

  /// Whether the toast with [id] is still on screen or still queued.
  ///
  /// Prefer [ToastHandle.isActive], which reads better at the call site.
  bool isActive(int id) => !(_byId[id]?.isClosed ?? true);

  /// Dismisses the toast with [id], wherever it sits.
  ///
  /// Prefer [ToastHandle.dismiss], which reads better at the call site.
  void dismissById(int id) {
    final match = _byId[id];
    if (match != null && !match.isClosed) {
      _dismiss(match, ToastDismissReason.dismissed);
    }
  }

  /// Updates the toast with [id], wherever it sits.
  ///
  /// Prefer [ToastHandle.update], which reads better at the call site.
  void updateById(
    int id, {
    String? title,
    String? description,
    ToastStyle? style,
    Widget? icon,
    Duration? duration,
    bool clearIcon = false,
  }) {
    final match = _byId[id];
    if (match == null || match.isClosed || match.isLeaving) return;
    match.config = match.config.copyWith(
      title: title,
      description: description,
      style: style,
      icon: icon,
      duration: duration,
      clearIcon: clearIcon,
    );
    if (duration != null) _startTimer(match);
    _refresh(match);
  }

  /// Rebuilds [item]'s card, leaving its neighbours as they are.
  void _refresh(ToastItem item) {
    item.view = null;
    _overlayEntries[item.config.position]?.markNeedsBuild();
  }

  Iterable<ToastPosition> _positions(ToastPosition? position) =>
      position == null ? ToastPosition.values : [position];

  int _countIn(
    Map<ToastPosition, Iterable<ToastItem>> source,
    ToastPosition? position,
  ) => _positions(
    position,
  ).fold(0, (sum, each) => sum + (source[each]?.length ?? 0));

  Widget _buildOverlay(BuildContext context, ToastPosition position) {
    final effectiveAlignment = switch (position) {
      ToastPosition.top => Alignment.topCenter,
      ToastPosition.center => Alignment.center,
      ToastPosition.bottom => Alignment.bottomCenter,
    };

    final items = _activeToasts[position]!;
    // The oldest toast still on screen owns the stack's margin and offset, so
    // the whole stack does not jump as toasts come and go.
    // Newest goes last at the bottom and first elsewhere (see [_addToast]).
    final anchor = items.isEmpty
        ? null
        : (position == ToastPosition.bottom ? items.first : items.last).config;
    final margin = anchor?.margin ?? EdgeInsets.zero;
    final offset = anchor?.offset ?? 0.3 * MediaQuery.sizeOf(context).height;
    // The overlay sits above the Scaffold, so the keyboard is not part of the
    // safe area; without this a low bottom toast hides behind it.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    final dynamicPadding = margin.copyWith(
      top: position == ToastPosition.top ? margin.top + offset : null,
      bottom: position == ToastPosition.bottom
          ? margin.bottom + offset + keyboard
          : null,
    );

    return SafeArea(
      child: Align(
        alignment: effectiveAlignment,
        child: Padding(
          padding: dynamicPadding,
          // One backdrop capture shared by every card's blur.
          child: BackdropGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: theme.spacing,
              mainAxisAlignment: switch (position) {
                ToastPosition.top => MainAxisAlignment.start,
                ToastPosition.center => MainAxisAlignment.center,
                ToastPosition.bottom => MainAxisAlignment.end,
              },
              children: [
                for (final item in items)
                  // Keyed, isolated and cached, so a stack change rebuilds and
                  // repaints only the toast that changed.
                  RepaintBoundary(
                    key: ValueKey<int>(item.id),
                    child: _viewOf(item),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The same instance until [_refresh] or a new [theme], which is what lets
  /// Flutter skip rebuilding it.
  Widget _viewOf(ToastItem item) {
    if (!identical(item.viewTheme, theme)) item.view = null;
    item.viewTheme = theme;
    return item.view ??= _ToastView(item);
  }
}
