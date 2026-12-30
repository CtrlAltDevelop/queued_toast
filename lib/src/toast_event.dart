import 'package:material_ui/material_ui.dart';

import 'enums.dart';
import 'toast.dart';

/// The stage of a toast's life a [ToastEvent] reports.
enum ToastEventType {
  /// It was raised.
  added,

  /// It reached the screen.
  shown,

  /// It is gone, for the event's `reason`.
  closed,
}

/// One entry of `Toast.events`.
@immutable
class ToastEvent {
  /// Creates an event; `Toast.events` is where they normally come from.
  const ToastEvent({
    required this.type,
    required this.handle,
    required this.description,
    required this.style,
    required this.position,
    this.title,
    this.group,
    this.reason,
  });

  /// What happened.
  final ToastEventType type;

  /// The toast it happened to.
  final ToastHandle handle;

  /// The toast's title at the time of the event.
  final String? title;

  /// The toast's body text at the time of the event.
  final String description;

  /// The toast's style at the time of the event.
  final ToastStyle style;

  /// The stack it belongs to.
  final ToastPosition position;

  /// The toast's `group`.
  final Object? group;

  /// Why it went; null unless [type] is [ToastEventType.closed].
  final ToastDismissReason? reason;
}
