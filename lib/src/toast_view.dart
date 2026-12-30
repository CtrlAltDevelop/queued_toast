part of 'toast.dart';

/// One card of a stack. A widget of its own so it rebuilds only for its own
/// changes and those of the theme and media queries it reads.
class _ToastView extends StatelessWidget {
  // Not const on purpose: a new instance is how a card is told to rebuild.
  // ignore: prefer_const_constructors_in_immutables
  _ToastView(this.item);

  final ToastItem item;

  @override
  Widget build(BuildContext context) => _buildAnimatedToast(context, item);

  Widget _buildAnimatedToast(BuildContext context, ToastItem item) {
    final config = item.config;
    final position = config.position;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    Widget child = Align(
      alignment: AlignmentDirectional(switch (config.alignment) {
        ToastAlignment.start => -1,
        ToastAlignment.center => 0,
        ToastAlignment.end => 1,
      }, 0),
      child: _buildToastWidget(context, item),
    );

    if (config.dismissOnSwipe) {
      child = Dismissible(
        key: ValueKey<int>(item.id),
        direction: config.swipeDirection,
        // The row is as wide as the screen; only the card may take pointers.
        behavior: HitTestBehavior.deferToChild,
        // Marked as leaving here, not once the card has collapsed, so a repeat
        // raised in between is not merged into a toast that is already gone.
        confirmDismiss: (_) async {
          item
            ..reason ??= ToastDismissReason.swipe
            ..isLeaving = true;
          Toast.instance._stopTimer(item);
          return true;
        },
        onDismissed: (_) => Toast.instance._removeToast(item),
        child: child,
      );
    }

    final animation = item.animation;
    final transition = config.transitionBuilder;
    if (animation != null && !reduceMotion && transition != null) {
      child = transition(context, animation, child);
    } else if (animation != null && !reduceMotion) {
      // Toasts drift in from the edge they are anchored to.
      final slideBegin = switch (position) {
        ToastPosition.top => const Offset(0, -0.35),
        ToastPosition.center => const Offset(0, 0.12),
        ToastPosition.bottom => const Offset(0, 0.35),
      };

      child = FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: slideBegin,
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      );
    }

    // A toast with nothing to do with a pointer must never eat one.
    return config.isInteractive ? child : IgnorePointer(child: child);
  }

  Widget _buildProgressBar(ToastItem item, Color color) {
    LinearProgressIndicator bar(double value) => LinearProgressIndicator(
      value: value,
      minHeight: 3,
      color: color.withValues(alpha: 0.7),
      backgroundColor: Colors.transparent,
    );

    // Its own layer: the countdown repaints every frame, and the card's text
    // need not repaint with it.
    return RepaintBoundary(
      child: ValueListenableBuilder<double?>(
        valueListenable: item.value,
        builder: (_, value, _) {
          if (value != null) return bar(value);
          final countdown = item.progress;
          if (countdown == null || item.config.duration <= Duration.zero) {
            return const SizedBox.shrink();
          }
          return ExcludeSemantics(
            child: AnimatedBuilder(
              animation: countdown,
              builder: (_, _) => bar(1 - countdown.value),
            ),
          );
        },
      ),
    );
  }

  Widget _withActions(ToastItem item, Widget message, Color color) {
    final config = item.config;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        message,
        const SizedBox(height: 6.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children: [
            if (config.actionLabel != null)
              _buildActionButton(
                item,
                ToastAction(
                  label: config.actionLabel!,
                  onPressed: () => config.onAction?.call(),
                ),
                color,
              ),
            for (final action in config.actions)
              _buildActionButton(item, action, color),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(ToastItem item, ToastAction action, Color color) {
    return TextButton(
      onPressed: () {
        // The button stays tappable while the card animates out.
        if (item.isLeaving) return;
        action.onPressed();
        if (action.dismisses) {
          Toast.instance._dismiss(item, ToastDismissReason.action);
        }
      },
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: Toast.theme
            .getTitleStyle(color)
            .copyWith(fontWeight: FontWeight.w700),
      ),
      child: Text(action.label),
    );
  }

  Widget _buildCloseButton(BuildContext context, ToastItem item, Color color) {
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).closeButtonLabel,
      child: InkResponse(
        radius: 16,
        onTap: () =>
            Toast.instance._dismiss(item, ToastDismissReason.closeButton),
        child: SizedBox.square(
          dimension: 32,
          child: Icon(Icons.close_rounded, size: 18, color: color),
        ),
      ),
    );
  }

  Widget _buildCustomContent(
    ToastItem item,
    Widget Function(BuildContext context, ToastHandle handle) builder,
  ) {
    final Widget content = Builder(
      builder: (ctx) =>
          builder(ctx, ToastHandle._(item.id, item.closed, item.dismissReason)),
    );
    final label = item.config.semanticLabel;
    if (label == null) return content;
    // Children stay reachable, so buttons inside the content keep working.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: true,
      label: label,
      child: content,
    );
  }

  Widget _buildToastWidget(BuildContext context, ToastItem item) {
    final config = item.config;
    final brightness = Theme.of(context).brightness;
    final effectiveBgColor =
        config.bgColor ??
        Toast.theme.getBackgroundColor(config.style, brightness);
    final effectiveTextColor =
        config.textColor ?? Toast.theme.getTextColor(config.style, brightness);
    final effectiveIconColor = Toast.theme.getIconColor(brightness);

    final defaultIconData = switch (config.style) {
      ToastStyle.success => Icons.check_circle_rounded,
      ToastStyle.error => Icons.error_rounded,
      ToastStyle.info => Icons.info_rounded,
      ToastStyle.warning => Icons.warning_rounded,
      ToastStyle.minimal => null,
    };

    final hasIcon = config.icon != null || defaultIconData != null;
    final effectiveIcon =
        config.icon ??
        (defaultIconData != null
            ? Icon(
                defaultIconData,
                color: effectiveIconColor,
                size: config.iconSize,
              )
            : const SizedBox.shrink());

    final Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (config.title != null) ...[
          Text(
            config.title!,
            style: Toast.theme.getTitleStyle(effectiveTextColor),
          ),
          const SizedBox(height: 3.0),
        ],
        Text(
          config.description,
          maxLines: config.maxLines,
          overflow: config.maxLines != null ? TextOverflow.ellipsis : null,
          style: Toast.theme.getDescriptionStyle(effectiveTextColor),
        ),
      ],
    );

    // One announcement for the whole message, rather than one per line, and
    // marked live so a screen reader reads it as it appears.
    final Widget announced = Semantics(
      container: true,
      liveRegion: true,
      label:
          config.semanticLabel ??
          [config.title, config.description].nonNulls.join('. '),
      child: ExcludeSemantics(child: content),
    );

    final builder = config.builder;
    Widget card = builder != null
        ? _buildCustomContent(item, builder)
        : Container(
            padding: config.padding,
            decoration: BoxDecoration(
              // Slightly translucent, so the blur behind the card actually shows.
              color: effectiveBgColor.withValues(
                alpha: Toast.theme.backgroundOpacity,
              ),
              borderRadius: BorderRadius.circular(config.borderRadius),
              border: Toast.theme.borderWidth > 0
                  ? Border.all(
                      color: Toast.theme.getBorderColor(brightness),
                      width: Toast.theme.borderWidth,
                    )
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                effectiveIcon,
                if (hasIcon) const SizedBox(width: 12.0),
                Flexible(
                  child: config.actions.isEmpty
                      ? announced
                      : _withActions(item, announced, effectiveTextColor),
                ),
                if (config.showRepeatCount && item.repeatCount > 1)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8.0),
                    child: Text(
                      '×${item.repeatCount}',
                      style: Toast.theme
                          .getTitleStyle(effectiveTextColor)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                if (config.actionLabel != null && config.actions.isEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8.0),
                    // Bounded, so large text cannot push the card off screen.
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth:
                            math.min(
                              config.maxWidth,
                              MediaQuery.sizeOf(context).width,
                            ) *
                            0.5,
                      ),
                      child: _buildActionButton(
                        item,
                        ToastAction(
                          label: config.actionLabel!,
                          onPressed: () => config.onAction?.call(),
                        ),
                        effectiveTextColor,
                      ),
                    ),
                  ),
                if (config.showCloseButton)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4.0),
                    child: _buildCloseButton(context, item, effectiveTextColor),
                  ),
              ],
            ),
          );

    // Always stacked, so a bar appearing later does not remount the content.
    card = Stack(
      fit: StackFit.passthrough,
      children: [
        card,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _buildProgressBar(item, effectiveTextColor),
        ),
      ],
    );

    if (Toast.theme.blurSigma > 0) {
      card = BackdropFilter.grouped(
        filter: ImageFilter.blur(
          sigmaX: Toast.theme.blurSigma,
          sigmaY: Toast.theme.blurSigma,
        ),
        child: card,
      );
    }

    final tappable = config.onTap != null || config.dismissOnTap;
    if (tappable || config.copyOnLongPress) {
      card = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tappable
            ? () {
                config.onTap?.call();
                if (config.dismissOnTap) {
                  Toast.instance._dismiss(item, ToastDismissReason.tap);
                }
              }
            : null,
        onLongPress: config.copyOnLongPress
            ? () => unawaited(
                Clipboard.setData(
                  ClipboardData(
                    // Read when pressed, so an update() is what gets copied.
                    text: [
                      item.config.title,
                      item.config.description,
                    ].nonNulls.join('\n'),
                  ),
                ),
              )
            : null,
        child: card,
      );
    }

    if (config.isInteractive && config.pauseOnHover) {
      card = MouseRegion(
        onEnter: (_) => Toast.instance._hold(item),
        onExit: (_) => Toast.instance._release(item),
        child: card,
      );
    }

    if (config.isInteractive && config.pauseOnTouch) {
      card = Listener(
        onPointerDown: (e) {
          if (e.kind != PointerDeviceKind.mouse) Toast.instance._hold(item);
        },
        onPointerUp: (e) {
          if (e.kind != PointerDeviceKind.mouse) Toast.instance._release(item);
        },
        onPointerCancel: (e) {
          if (e.kind != PointerDeviceKind.mouse) Toast.instance._release(item);
        },
        child: card,
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: config.maxWidth),
      child: Material(
        color: Colors.transparent,
        elevation: config.elevation,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(config.borderRadius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(config.borderRadius),
          child: card,
        ),
      ),
    );
  }
}
