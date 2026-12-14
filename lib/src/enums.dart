/// Where on the screen a toast is shown.
///
/// Each position owns an independent queue, so a `top` toast and a `bottom`
/// toast never compete for the same slot.
enum ToastPosition {
  /// Anchored below the top edge, offset by `Toast.show`'s `offset`, or by
  /// 30% of the screen height when that is left null.
  top,

  /// Centred vertically.
  center,

  /// Anchored above the bottom edge, offset by `Toast.show`'s `offset`, or by
  /// 30% of the screen height when that is left null.
  bottom,
}

/// The visual variant of a toast, selecting its default colour and icon.
enum ToastStyle {
  /// Red background with an error icon.
  error,

  /// Green background with a check icon.
  success,

  /// Blue background with an info icon.
  info,

  /// Orange background with a warning icon.
  warning,

  /// Grey background and no icon.
  minimal,
}

/// How urgently a toast should leave the queue.
///
/// Only decides the order of toasts that are *waiting* for a slot: a higher
/// priority one is promoted first, and equal priorities stay first come first
/// served. A toast already on screen is never bumped.
enum ToastPriority {
  /// Waits behind everything else.
  low,

  /// The default.
  normal,

  /// Jumps ahead of normal and low toasts.
  high,

  /// Jumps ahead of everything.
  urgent,
}
