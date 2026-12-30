import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'defaults.dart';
import 'enums.dart';
import 'models.dart';
import 'toast_action.dart';
import 'toast_event.dart';
import 'toast_theme.dart';

part 'toast_engine.dart';
part 'toast_handle.dart';
part 'toast_overlay.dart';
part 'toast_timers.dart';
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
  /// one starts over in full when the app returns (`resumeRemaining` toasts
  /// continue instead).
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
    // A raised [maxVisible] or a dropped [pauseInBackground] applies to what
    // is already there.
    instance._syncTimers();
    for (final position in instance._pendingToasts.keys.toList()) {
      instance
        .._promote(position)
        .._drainLater(position);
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
  /// [actions] adds further buttons; with any, all buttons move to a row of
  /// their own under the message. Like [actionLabel], they are not drawn when
  /// there is a [builder]. [copyOnLongPress] copies the title and
  /// description to the clipboard on a long press.
  ///
  /// [delay] waits that long before the toast joins its queue, so dismissing
  /// it in the meantime means it is never seen: the way to show a "Loading"
  /// toast only when something is slow. [replaceGroup] dismisses the other
  /// toasts of [group] when this one is raised. [dedupeWindow] keeps dropping
  /// repeats for that long after this toast has closed; a dropped call returns
  /// an already closed handle and runs no callbacks. [resumeRemaining] makes a
  /// held or paused timer continue where it stopped instead of starting over,
  /// to within 100 ms.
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
    List<ToastAction>? actions,
    bool copyOnLongPress = false,
    Duration delay = Duration.zero,
    bool replaceGroup = false,
    Duration dedupeWindow = Duration.zero,
    bool resumeRemaining = false,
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
    assert(!replaceGroup || group != null, 'replaceGroup needs a group.');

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
        actions: List.unmodifiable(actions ?? const <ToastAction>[]),
        copyOnLongPress: copyOnLongPress,
        dedupeWindow: dedupeWindow,
        resumeRemaining: resumeRemaining,
      ),
      delay: delay,
      replaceGroup: replaceGroup,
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
    void settle(String message, ToastStyle style) => instance.updateById(
      handle.id,
      description: message,
      style: style,
      duration: resultDuration ?? defaults.duration,
      clearIcon: true,
    );

    try {
      final value = await future;
      settle(success(value), ToastStyle.success);
      return value;
    } catch (e) {
      // An [error] builder that throws must not leave the loading toast up.
      var settled = false;
      try {
        settle(error(e), ToastStyle.error);
        settled = true;
      } finally {
        if (!settled) instance.dismissById(handle.id);
      }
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

  /// What happens to toasts, for logging and analytics.
  ///
  /// A broadcast stream: each toast raises [ToastEventType.added] once,
  /// [ToastEventType.shown] if it reaches the screen, and
  /// [ToastEventType.closed] with its reason. Repeats merged into a live toast
  /// raise nothing. Events are delivered asynchronously.
  static Stream<ToastEvent> get events => _events.stream;

  /// Holds every dismissal timer, including those of toasts raised later,
  /// until [resumeAll], after which each starts over in full, or continues if
  /// shown with `resumeRemaining`. [reset] clears it too.
  static void pauseAll() {
    instance._pausedAll = true;
    for (final item in instance._activeToasts.values.expand((list) => list)) {
      instance._stopTimer(item);
    }
  }

  /// Ends [pauseAll]. Toasts paused one by one stay paused.
  static void resumeAll() {
    instance
      .._pausedAll = false
      .._syncTimers();
  }

  /// Whether [pauseAll] is in effect.
  static bool get isPaused => instance._pausedAll;

  /// Stops new toasts from reaching the screen until [releaseQueue]: a "do not
  /// disturb" for full screen video, a payment step and the like. They queue,
  /// up to [maxQueued] per position; toasts already on screen are unaffected.
  /// [reset] clears it too.
  static void holdQueue() => instance._queueHeld = true;

  /// Ends [holdQueue] and shows what is waiting.
  static void releaseQueue() {
    instance._queueHeld = false;
    for (final position in ToastPosition.values) {
      instance
        .._promote(position)
        .._drainLater(position);
    }
  }

  /// Whether [holdQueue] is in effect.
  static bool get isQueueHeld => instance._queueHeld;

  /// Overrides [maxVisible] for one [position]; null goes back to it.
  ///
  /// Raising it shows waiting toasts at once. Lowering it removes nothing: the
  /// stack shrinks as its toasts leave.
  static void setMaxVisible(ToastPosition position, int? max) {
    assert(max == null || max >= 1, 'max must be at least 1.');
    if (max == null) {
      instance._maxByPosition.remove(position);
    } else {
      instance._maxByPosition[position] = max;
    }
    instance
      .._promote(position)
      .._drainLater(position);
  }

  /// How many toasts [position] shows at once.
  static int maxVisibleAt(ToastPosition position) =>
      instance._maxByPosition[position] ?? maxVisible;

  /// The live toast raised with this `dedupeKey`, or null: a way to update or
  /// dismiss it from code that never saw its handle.
  static ToastHandle? find(Object dedupeKey) {
    for (final item in instance._byId.values) {
      if (!item.isClosed &&
          !item.isLeaving &&
          item.config.dedupeKey == dedupeKey) {
        return instance._handleOf(item);
      }
    }
    return null;
  }

  /// Animates out the most recently raised toast on screen, at [position] or
  /// anywhere: what an Escape key or a back button wants. Returns false when
  /// there is none.
  static bool dismissNewest({ToastPosition? position}) {
    ToastItem? newest;
    for (final each in instance._positions(position)) {
      for (final item in instance._activeToasts[each] ?? const <ToastItem>[]) {
        if (!item.isLeaving && item.id > (newest?.id ?? -1)) newest = item;
      }
    }
    if (newest == null) return false;
    instance._dismiss(newest, ToastDismissReason.dismissed);
    return true;
  }

  /// A `duration` long enough to read [description] and [title]: 1.5 seconds
  /// plus 300 ms a word or 60 ms a character, whichever adds up to more (the
  /// latter covers scripts written without spaces), between 2 and 10 seconds.
  static Duration readingDuration(String description, {String? title}) {
    final text = '${title ?? ''} $description'.trim();
    final words = text.split(RegExp(r'\s+')).length;
    final ms = 1500 + math.max(words * 300, text.length * 60);
    return Duration(milliseconds: ms.clamp(2000, 10000).toInt());
  }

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

  /// Identities closed within their `dedupeWindow`, until it runs out.
  final Map<(ToastPosition, ToastConfig), Timer> _recent = {};

  final Map<ToastPosition, int> _maxByPosition = {};

  bool _queueHeld = false;

  bool _pausedAll = false;

  static const _elapsedStep = Duration(milliseconds: 100);

  static final StreamController<ToastEvent> _events =
      StreamController<ToastEvent>.broadcast();

  int _nextId = 0;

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
    if (duration != null) {
      match.elapsed = Duration.zero;
      _startTimer(match);
    }
    _refresh(match);
  }
}
