part of 'toast.dart';

/// A live reference to one toast raised by [Toast.show].
///
/// Keep it to dismiss the toast early, or to check whether it is still around:
///
/// ```dart
/// final saving = Toast.show(description: 'Saving…', duration: Duration.zero);
/// await repository.save();
/// saving.dismiss();
/// ```
@immutable
class ToastHandle {
  const ToastHandle._(this.id, this.closed, this.dismissReason);

  /// Identifies the toast inside its position's queue.
  final int id;

  /// Completes once the toast is gone — dismissed, timed out, swiped away,
  /// dropped from the queue or torn down by [Toast.reset].
  ///
  /// Lets a caller wait for a toast: `await Toast.show(...).closed`.
  final Future<void> closed;

  /// Completes along with [closed], saying why the toast went.
  final Future<ToastDismissReason> dismissReason;

  /// Holds the dismissal timer until [resume]. Works on a queued toast too.
  void pause() => Toast.instance._setPaused(id, true);

  /// Lets a [pause]d toast run again. As after a hover, its full duration
  /// starts over, unless it was shown with `resumeRemaining`.
  void resume() => Toast.instance._setPaused(id, false);

  /// Whether [pause] is in effect.
  bool get isPaused => Toast.instance._byId[id]?.paused ?? false;

  /// How many times this message was raised while the toast was alive; 1 when
  /// it was never repeated.
  int get repeatCount => Toast.instance._byId[id]?.repeatCount ?? 1;

  /// Whether the toast is still on screen or still waiting in its queue.
  bool get isActive => Toast.instance.isActive(id);

  /// Changes what a live toast says or looks like, in place.
  ///
  /// Only the given arguments change. Passing [duration] restarts the
  /// dismissal timer with it, which is how a toast that stayed up while work
  /// ran gets a normal lifetime once the work is done. A no-op once the toast
  /// is gone.
  void update({
    String? title,
    String? description,
    ToastStyle? style,
    Widget? icon,
    Duration? duration,
  }) => Toast.instance.updateById(
    id,
    title: title,
    description: description,
    style: style,
    icon: icon,
    duration: duration,
  );

  /// Animates the toast out, whether it is on screen or still queued.
  ///
  /// A no-op once the toast is gone, so it is safe to call more than once.
  void dismiss() => Toast.instance.dismissById(id);

  @override
  bool operator ==(Object other) => other is ToastHandle && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Drives a toast's bar from your own work.
///
/// An extension rather than a member, so classes that implement [ToastHandle]
/// (fakes in tests) keep compiling.
extension ToastHandleProgress on ToastHandle {
  /// Shows a bar filled to [value], from 0 to 1, in place of any countdown:
  /// an upload or download, say. Values outside the range are clamped, and
  /// null removes it. A no-op once the toast is gone.
  ///
  /// Only the bar rebuilds, so it is cheap to call often.
  void setProgress(double? value) {
    final item = Toast.instance._byId[id];
    if (item == null || item.isClosed) return;
    Toast.instance._outsideBuild(() {
      if (item.isClosed) return;
      item.value.value = value == null || value.isNaN
          ? null
          : value.clamp(0.0, 1.0);
    });
  }
}
