import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'enums.dart';
import 'toast.dart';
import 'toast_action.dart';

/// An immutable description of one toast.
///
/// Equality is based on [dedupeKey] when either side has one, and on title and
/// description otherwise, which is what lets [Toast.show] drop duplicates of a
/// message that is already on screen.
@immutable
class ToastConfig {
  /// Creates a toast configuration.
  const ToastConfig({
    required this.position,
    required this.description,
    required this.style,
    required this.duration,
    required this.animationDuration,
    required this.iconSize,
    required this.borderRadius,
    required this.elevation,
    required this.padding,
    required this.margin,
    required this.maxWidth,
    this.offset,
    this.title,
    this.icon,
    this.bgColor,
    this.textColor,
    this.maxLines,
    this.onTap,
    this.onDismissed,
    this.builder,
    this.onShow,
    this.semanticLabel,
    this.dedupeKey,
    this.group,
    this.alignment = ToastAlignment.center,
    this.showProgress = false,
    this.showCloseButton = false,
    this.transitionBuilder,
    this.actionLabel,
    this.onAction,
    this.dismissOnTap = false,
    this.dismissOnSwipe = false,
    this.pauseOnHover = true,
    this.pauseOnTouch = true,
    this.restartOnDuplicate = false,
    this.showRepeatCount = false,
    this.priority = ToastPriority.normal,
    this.swipeDirection = DismissDirection.horizontal,
    this.actions = const [],
    this.copyOnLongPress = false,
    this.dedupeWindow = Duration.zero,
    this.resumeRemaining = false,
  });

  final ToastPosition position;
  final String? title;
  final String description;
  final Widget? icon;
  final ToastStyle style;

  /// How long the card stays before it animates out.
  ///
  /// [Duration.zero] keeps it up until something dismisses it.
  final Duration duration;

  final Duration animationDuration;
  final Color? bgColor;
  final Color? textColor;
  final double iconSize;
  final double borderRadius;
  final double elevation;
  final EdgeInsets padding;
  final EdgeInsets margin;

  /// Widest the card is allowed to grow before its text wraps.
  final double maxWidth;

  /// Lines the description may wrap onto before it is ellipsized. Null lets it
  /// grow as tall as it needs.
  final int? maxLines;

  /// Called when the card is tapped.
  final VoidCallback? onTap;

  /// Called once the card has left the screen, however it was dismissed.
  final VoidCallback? onDismissed;

  /// Builds the card's content in place of the default icon and text. Null
  /// keeps the default card.
  final Widget Function(BuildContext context, ToastHandle handle)? builder;

  /// Called once the card is on screen, after the frame that first draws it.
  /// A natural place for haptic feedback or a sound.
  final VoidCallback? onShow;

  /// What a screen reader announces instead of the title and description.
  final String? semanticLabel;

  /// Replaces title and description as what marks a duplicate.
  final Object? dedupeKey;

  /// Tag that `Toast.dismissGroup` matches.
  final Object? group;

  /// Where the card sits across the stack.
  final ToastAlignment alignment;

  /// Whether a bar counts down [duration].
  final bool showProgress;

  /// Whether the default card has a close button.
  final bool showCloseButton;

  /// Replaces the slide and fade.
  final ToastTransitionBuilder? transitionBuilder;

  /// Label of the trailing action button. Null hides the button.
  final String? actionLabel;

  /// Called when the action button is pressed.
  final VoidCallback? onAction;

  /// Whether a tap dismisses the card, on top of running [onTap].
  final bool dismissOnTap;

  /// Whether a horizontal drag dismisses the card.
  final bool dismissOnSwipe;

  /// Whether the dismissal timer stops while a mouse pointer rests on the card.
  ///
  /// Only matters for an interactive toast, which is the only kind that
  /// receives pointers.
  final bool pauseOnHover;

  /// Whether the dismissal timer stops while a finger or stylus is down on the
  /// card. Same scope as [pauseOnHover].
  final bool pauseOnTouch;

  /// Whether a badge counts how many times this message was raised.
  final bool showRepeatCount;

  /// Order in the queue while waiting for a slot.
  final ToastPriority priority;

  /// Which drags dismiss the card when [dismissOnSwipe] is on.
  final DismissDirection swipeDirection;

  /// Whether showing a duplicate of this toast restarts its dismissal timer.
  final bool restartOnDuplicate;

  /// Buttons on top of the [actionLabel] one.
  final List<ToastAction> actions;

  /// Whether a long press copies the message.
  final bool copyOnLongPress;

  /// How long after closing repeats are still dropped.
  final Duration dedupeWindow;

  /// Whether a stopped timer continues rather than starting over.
  final bool resumeRemaining;

  /// Distance in logical pixels between the card and the top or bottom edge,
  /// on top of [margin] and the safe area. Null means 30% of the screen
  /// height. Ignored by [ToastPosition.center].
  final double? offset;

  /// A copy with the given fields replaced; everything else is kept.
  ToastConfig copyWith({
    String? title,
    String? description,
    ToastStyle? style,
    Widget? icon,
    Duration? duration,
    bool clearIcon = false,
  }) => ToastConfig(
    position: position,
    title: title ?? this.title,
    description: description ?? this.description,
    icon: clearIcon ? null : icon ?? this.icon,
    style: style ?? this.style,
    duration: duration ?? this.duration,
    animationDuration: animationDuration,
    iconSize: iconSize,
    borderRadius: borderRadius,
    elevation: elevation,
    padding: padding,
    margin: margin,
    maxWidth: maxWidth,
    offset: offset,
    bgColor: bgColor,
    textColor: textColor,
    maxLines: maxLines,
    onTap: onTap,
    onDismissed: onDismissed,
    builder: builder,
    onShow: onShow,
    semanticLabel: semanticLabel,
    dedupeKey: dedupeKey,
    group: group,
    alignment: alignment,
    showProgress: showProgress,
    showCloseButton: showCloseButton,
    transitionBuilder: transitionBuilder,
    actionLabel: actionLabel,
    onAction: onAction,
    dismissOnTap: dismissOnTap,
    dismissOnSwipe: dismissOnSwipe,
    pauseOnHover: pauseOnHover,
    pauseOnTouch: pauseOnTouch,
    restartOnDuplicate: restartOnDuplicate,
    showRepeatCount: showRepeatCount,
    priority: priority,
    swipeDirection: swipeDirection,
    actions: actions,
    copyOnLongPress: copyOnLongPress,
    dedupeWindow: dedupeWindow,
    resumeRemaining: resumeRemaining,
  );

  /// Whether the card reacts to pointers at all.
  ///
  /// Toasts that do not are wrapped in an `IgnorePointer`, so they never steal
  /// a tap from the screen underneath.
  bool get isInteractive =>
      onTap != null ||
      dismissOnTap ||
      dismissOnSwipe ||
      onAction != null ||
      showCloseButton ||
      actions.isNotEmpty ||
      copyOnLongPress ||
      builder != null;

  @override
  bool operator ==(Object other) =>
      other is ToastConfig &&
      other.dedupeKey == dedupeKey &&
      (dedupeKey != null ||
          (other.title == title && other.description == description));

  @override
  int get hashCode => dedupeKey?.hashCode ?? Object.hash(title, description);
}

/// One toast tracked by [Toast], either on screen or waiting in a queue.
class ToastItem {
  /// Binds a configuration to the controller animating it.
  ToastItem({required this.id, required this.config, this.controller});

  /// Identifies this toast for the lifetime of the queue it sits in.
  final int id;

  /// Replaced by [ToastHandle.update].
  ToastConfig config;

  /// Drives the slide and fade. Null while the toast is still queued.
  AnimationController? controller;

  /// The eased view of [controller], created once so it is not rebuilt (and
  /// its status listener leaked) on every frame the stack rebuilds.
  CurvedAnimation? animation;

  /// The card widget last built for this toast; null when it is out of date.
  Widget? view;

  /// The theme [view] was made with, typed loosely to keep this file free of
  /// the theme.
  Object? viewTheme;

  /// Whether it ever reached the screen.
  bool shown = false;

  /// How many times this message was raised while it was on screen or queued.
  int repeatCount = 1;

  /// Pointers (mouse, fingers) currently holding the timer. It runs at zero.
  int holds = 0;

  /// Fires when [ToastConfig.duration] elapses. Null for a toast that has no
  /// timed dismissal, or whose timer has already been cancelled.
  Timer? timer;

  /// Drives the countdown bar. Null unless the toast shows one.
  AnimationController? progress;

  /// Time already counted, for [ToastConfig.resumeRemaining].
  Duration elapsed = Duration.zero;

  /// Advances [elapsed] while [timer] runs.
  Timer? elapsedTimer;

  /// Runs while the toast waits out its `delay`, before it joins a queue.
  Timer? delayTimer;

  /// What `setProgress` set; null shows the countdown, if any.
  final ValueNotifier<double?> value = ValueNotifier<double?>(null);

  /// Called once by [release], with why the toast went.
  void Function(ToastDismissReason reason)? onClose;

  /// Set by `ToastHandle.pause`.
  bool paused = false;

  /// Why the toast is leaving, once something decided.
  ToastDismissReason? reason;

  /// Set once the toast starts animating out, so it is only dismissed once.
  bool isLeaving = false;

  final Completer<void> _closed = Completer<void>();

  /// Whether [release] has already run.
  bool get isClosed => _closed.isCompleted;

  /// Completes once the toast is gone, however it went.
  Future<void> get closed => _closed.future;

  final Completer<ToastDismissReason> _reason = Completer<ToastDismissReason>();

  /// Completes with why the toast went.
  Future<ToastDismissReason> get dismissReason => _reason.future;

  /// Stops the timer, disposes the animations and settles [closed] and
  /// [dismissReason]. [fallback] applies when no [reason] was set.
  ///
  /// Safe to call more than once, and on a toast that never left the queue.
  void release([ToastDismissReason fallback = ToastDismissReason.reset]) {
    isLeaving = true;
    timer?.cancel();
    timer = null;
    elapsedTimer?.cancel();
    elapsedTimer = null;
    delayTimer?.cancel();
    delayTimer = null;
    animation?.dispose();
    animation = null;
    controller?.dispose();
    controller = null;
    progress?.dispose();
    progress = null;
    if (_closed.isCompleted) return;
    _closed.complete();
    _reason.complete(reason ?? fallback);
    value.dispose();
    onClose?.call(reason ?? fallback);
  }
}
