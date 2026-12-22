import 'package:material_ui/material_ui.dart';

import 'enums.dart';

/// App-wide fallbacks for the options a `Toast.show` call leaves out.
///
/// Set it once with `Toast.init(defaults: ...)`. An argument passed to a call
/// always wins over the default.
@immutable
class ToastDefaults {
  /// Creates defaults; whatever is left unset keeps the built-in behaviour.
  const ToastDefaults({
    this.style = ToastStyle.minimal,
    this.position = ToastPosition.bottom,
    this.alignment = ToastAlignment.center,
    this.duration = const Duration(seconds: 2),
    this.animationDuration = const Duration(milliseconds: 300),
    this.maxWidth = 420.0,
    this.margin = const EdgeInsets.all(12),
    this.offset,
    this.dismissOnTap = false,
    this.dismissOnSwipe = false,
    this.showProgress = false,
    this.showCloseButton = false,
  });

  /// Default `style`. `Toast.promise` results keep their own.
  final ToastStyle style;

  /// Default `position`.
  final ToastPosition position;

  /// Default `alignment`.
  final ToastAlignment alignment;

  /// Default `duration`, and `Toast.promise`'s `resultDuration`. `Toast.undo`
  /// keeps its five seconds.
  final Duration duration;

  /// Default `animationDuration`.
  final Duration animationDuration;

  /// Default `maxWidth`.
  final double maxWidth;

  /// Default `margin`.
  final EdgeInsets margin;

  /// Default `offset`.
  final double? offset;

  /// Default `dismissOnTap`.
  final bool dismissOnTap;

  /// Default `dismissOnSwipe`.
  final bool dismissOnSwipe;

  /// Default `showProgress`.
  final bool showProgress;

  /// Default `showCloseButton`.
  final bool showCloseButton;
}
