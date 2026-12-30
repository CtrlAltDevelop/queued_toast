import 'package:material_ui/material_ui.dart';

/// One extra button on a toast, passed in `Toast.show`'s `actions`.
@immutable
class ToastAction {
  /// Creates a button reading [label] that runs [onPressed].
  const ToastAction({
    required this.label,
    required this.onPressed,
    this.dismisses = true,
  });

  /// The button's text.
  final String label;

  /// Called when the button is pressed.
  final VoidCallback onPressed;

  /// Whether pressing it also dismisses the toast.
  final bool dismisses;
}
