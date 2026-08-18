import 'dart:collection';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'enums.dart';
import 'models.dart';
import 'toast_theme.dart';

/// Shows overlay toasts that queue per screen position.
///
/// Call [init] once with your root navigator key, then [show] from anywhere —
/// no `BuildContext` is needed at the call site, so toasts can be raised from
/// blocs, repositories and other non-widget code.
///
/// Each [ToastPosition] keeps its own queue. At most five toasts per position
/// are visible at a time; the rest wait. A toast whose title and description
/// match one already visible or already queued is dropped rather than shown
/// twice.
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
  static ToastTheme theme = ToastTheme();

  /// Wires up the toast overlay. Call once, before [show].
  ///
  /// [navigatorKey] must be the same key passed to your `MaterialApp`, since
  /// toasts are inserted into that navigator's overlay. Pass [theme] to restyle
  /// every toast at once.
  static void init({
    required GlobalKey<NavigatorState> navigatorKey,
    ToastTheme? theme,
  }) {
    Toast.navigatorKey = navigatorKey;
    if (theme != null) {
      Toast.theme = theme;
    }
  }

  final Map<ToastPosition, Queue<ToastConfig>> _pendingToasts = {};

  /// Shows a toast, or queues it if [position] already has five on screen.
  ///
  /// Only [description] is required. [style] picks the default background
  /// colour and icon, both of which [bgColor], [textColor] and [icon] override
  /// for this call alone.
  ///
  /// The toast slides and fades in over [animationDuration], stays for
  /// [duration], then animates out and releases its slot to the next queued
  /// toast.
  ///
  /// [offset] moves a `top` or `bottom` toast away from that edge by a fixed
  /// number of logical pixels, measured on top of [margin] and the safe area.
  /// Left null it falls back to 30% of the screen height, and it is ignored at
  /// [ToastPosition.center]. Only the offset of the oldest toast still on
  /// screen at a position is applied, since one position is one stack.
  ///
  /// Identical toasts are de-duplicated: if one with the same title and
  /// description is already visible or pending at this position, this call is
  /// a no-op.
  ///
  /// Throws if [init] has not been called.
  static void show({
    required String description,
    double iconSize = 20.0,
    double elevation = 6.0,
    double borderRadius = 14.0,
    double maxWidth = 420.0,
    ToastStyle style = .minimal,
    ToastPosition position = .bottom,
    Duration duration = const Duration(seconds: 2),
    Duration animationDuration = const Duration(milliseconds: 300),
    EdgeInsets padding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 12,
    ),
    EdgeInsets margin = const EdgeInsets.all(12),
    double? offset,
    String? title,
    Widget? icon,
    Color? bgColor,
    Color? textColor,
  }) {
    if (navigatorKey == null) {
      throw Exception(
        'Toast not initialized. Please call Toast.init() with the root navigator key.',
      );
    }
    instance._show(
      description: description,
      style: style,
      position: position,
      title: title,
      icon: icon,
      duration: duration,
      animationDuration: animationDuration,
      bgColor: bgColor,
      textColor: textColor,
      iconSize: iconSize,
      borderRadius: borderRadius,
      elevation: elevation,
      padding: padding,
      margin: margin,
      maxWidth: maxWidth,
      offset: offset,
    );
  }

  final Map<ToastPosition, List<ToastItem>> _activeToasts = {};

  final Map<ToastPosition, OverlayEntry?> _overlayEntries = {};

  void _show({
    required String description,
    required ToastStyle style,
    required ToastPosition position,
    required Duration duration,
    required Duration animationDuration,
    required double iconSize,
    required double borderRadius,
    required double elevation,
    required EdgeInsets padding,
    required EdgeInsets margin,
    required double maxWidth,
    double? offset,
    String? title,
    Widget? icon,
    Color? bgColor,
    Color? textColor,
  }) {
    final config = ToastConfig(
      position: position,
      title: title,
      description: description,
      icon: icon,
      style: style,
      duration: duration,
      animationDuration: animationDuration,
      bgColor: bgColor,
      textColor: textColor,
      iconSize: iconSize,
      borderRadius: borderRadius,
      elevation: elevation,
      padding: padding,
      margin: margin,
      maxWidth: maxWidth,
      offset: offset,
    );

    _pendingToasts.putIfAbsent(position, Queue<ToastConfig>.new);
    _activeToasts.putIfAbsent(position, () => <ToastItem>[]);

    if (_activeToasts[position]!.any((item) => item.config == config)) {
      return;
    }

    if (_pendingToasts[position]!.any((pending) => pending == config)) {
      return;
    }

    const maxShown = 5;
    if (_activeToasts[position]!.length < maxShown) {
      _addToast(config);
    } else {
      _pendingToasts[position]!.add(config);
    }
  }

  void _addToast(ToastConfig config) {
    final position = config.position;
    final overlay = navigatorKey?.currentState?.overlay;
    if (overlay == null) return;

    if (_overlayEntries[position] == null) {
      _overlayEntries[position] = OverlayEntry(
        builder: (ctx) => _buildOverlay(ctx, position),
      );
      overlay.insert(_overlayEntries[position]!);
    }

    final item = ToastItem(
      config,
      AnimationController(vsync: overlay, duration: config.animationDuration),
    );
    final insertIndex = position == ToastPosition.bottom
        ? _activeToasts[position]!.length
        : 0;
    _activeToasts[position]!.insert(insertIndex, item);
    item.controller.forward();
    _overlayEntries[position]?.markNeedsBuild();

    Future.delayed(config.duration, () {
      if (item.controller.status == AnimationStatus.dismissed) return;
      item.controller.reverse().whenComplete(
        () => _removeToast(position, item),
      );
    });
  }

  void _removeToast(ToastPosition position, ToastItem item) {
    _activeToasts[position]!.remove(item);
    item.controller.dispose();

    if (_activeToasts[position]!.isEmpty) {
      _overlayEntries[position]?.remove();
      _overlayEntries[position] = null;
    } else {
      _overlayEntries[position]?.markNeedsBuild();
    }

    if (_pendingToasts[position]?.isNotEmpty ?? false) {
      _addToast(_pendingToasts[position]!.removeFirst());
    }
  }

  Widget _buildOverlay(BuildContext context, ToastPosition position) {
    final effectiveAlignment = switch (position) {
      ToastPosition.top => Alignment.topCenter,
      ToastPosition.center => Alignment.center,
      ToastPosition.bottom => Alignment.bottomCenter,
    };

    final items = _activeToasts[position]!;
    final mediaQuery = MediaQuery.of(context);
    // The oldest toast still on screen owns the stack's margin and offset, so
    // the whole stack does not jump as toasts come and go.
    final anchor = items.isNotEmpty ? items.first.config : null;
    final margin = anchor?.margin ?? EdgeInsets.zero;
    final offset = anchor?.offset ?? 0.3 * mediaQuery.size.height;

    final dynamicPadding = margin.copyWith(
      top: position == ToastPosition.top ? margin.top + offset : null,
      bottom: position == ToastPosition.bottom ? margin.bottom + offset : null,
    );

    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: effectiveAlignment,
          child: Padding(
            padding: dynamicPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: switch (position) {
                ToastPosition.top => MainAxisAlignment.start,
                ToastPosition.center => MainAxisAlignment.center,
                ToastPosition.bottom => MainAxisAlignment.end,
              },
              children: items.map((item) {
                final animation = CurvedAnimation(
                  parent: item.controller,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                );

                // Toasts drift in from the edge they are anchored to.
                final slideBegin = switch (position) {
                  ToastPosition.top => const Offset(0, -0.35),
                  ToastPosition.center => const Offset(0, 0.12),
                  ToastPosition.bottom => const Offset(0, 0.35),
                };

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5.0),
                  child: FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: slideBegin,
                        end: Offset.zero,
                      ).animate(animation),
                      child: Center(
                        child: _buildToastWidget(context, item.config),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToastWidget(BuildContext context, ToastConfig config) {
    final brightness = Theme.of(context).brightness;
    final effectiveBgColor =
        config.bgColor ?? theme.getBackgroundColor(config.style, brightness);
    final effectiveTextColor =
        config.textColor ?? theme.getTextColor(config.style, brightness);
    final effectiveIconColor = theme.getIconColor(brightness);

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
        if (config.title != null)
          Text(config.title!, style: theme.getTitleStyle(effectiveTextColor)),
        if (config.title != null) const SizedBox(height: 3.0),
        Text(
          config.description,
          style: theme.getDescriptionStyle(effectiveTextColor),
        ),
      ],
    );

    final Widget toastContent = Container(
      padding: config.padding,
      decoration: BoxDecoration(
        // Slightly translucent, so the blur behind the card actually shows.
        color: effectiveBgColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(config.borderRadius),
        border: Border.all(color: theme.getBorderColor(brightness), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          effectiveIcon,
          if (hasIcon) const SizedBox(width: 12.0),
          Flexible(child: content),
        ],
      ),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: config.maxWidth),
      child: Material(
        color: Colors.transparent,
        elevation: config.elevation,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(config.borderRadius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(config.borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
            child: toastContent,
          ),
        ),
      ),
    );
  }
}
