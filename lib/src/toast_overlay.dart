part of 'toast.dart';

/// Lays out one position's stack.
extension _ToastOverlay on Toast {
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
          // A stack taller than the room left runs off the far edge instead
          // of raising an overflow error.
          child: OverflowBox(
            alignment: effectiveAlignment,
            maxHeight: double.infinity,
            fit: OverflowBoxFit.deferToChild,
            child: BackdropGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: Toast.theme.spacing,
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
      ),
    );
  }

  /// The same instance until [_refresh] or a new [theme], which is what lets
  /// Flutter skip rebuilding it.
  Widget _viewOf(ToastItem item) {
    if (!identical(item.viewTheme, Toast.theme)) item.view = null;
    item.viewTheme = Toast.theme;
    return item.view ??= _ToastView(item);
  }
}
