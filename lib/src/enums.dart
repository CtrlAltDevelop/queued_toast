/// Where on the screen a toast is shown.
///
/// Each position owns an independent queue, so a `top` toast and a `bottom`
/// toast never compete for the same slot.
enum ToastPosition {
  /// Anchored below the top edge, offset by 30% of the screen height.
  top,

  /// Centred vertically.
  center,

  /// Anchored above the bottom edge, offset by 30% of the screen height.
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
