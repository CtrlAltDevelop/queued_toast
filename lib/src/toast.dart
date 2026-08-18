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
  /// The toast fades in over [animationDuration], stays for [duration], then
  /// fades out and releases its slot to the next queued toast.
  ///
  /// Identical toasts are de-duplicated: if one with the same title and
  /// description is already visible or pending at this position, this call is
  /// a no-op.
  ///
  /// Throws if [init] has not been called.
  static void show({
    required String description,
    double iconSize = 24.0,
    double elevation = 4.0,
    double borderRadius = 8.0,
    ToastStyle style = .minimal,
    ToastPosition position = .bottom,
    Duration duration = const Duration(seconds: 2),
    Duration animationDuration = const Duration(milliseconds: 300),
    EdgeInsets padding = const EdgeInsets.all(8),
    EdgeInsets margin = const EdgeInsets.all(12),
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

    final height = MediaQuery.of(context).size.height;
    final offset = 0.3 * height;
    EdgeInsetsGeometry dynamicPadding = _activeToasts[position]!.isNotEmpty
        ? _activeToasts[position]![0].config.margin
        : EdgeInsets.zero;
    if (position == ToastPosition.top) {
      dynamicPadding = dynamicPadding.add(EdgeInsets.only(top: offset));
    } else if (position == ToastPosition.bottom) {
      dynamicPadding = dynamicPadding.add(EdgeInsets.only(bottom: offset));
    }

    return IgnorePointer(
      child: Align(
        alignment: effectiveAlignment,
        child: Padding(
          padding: dynamicPadding as EdgeInsets,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: switch (position) {
              ToastPosition.top => MainAxisAlignment.start,
              ToastPosition.center => MainAxisAlignment.center,
              ToastPosition.bottom => MainAxisAlignment.end,
            },
            children: _activeToasts[position]!.map((item) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: FadeTransition(
                  opacity: item.controller,
                  child: Center(child: _buildToastWidget(context, item.config)),
                ),
              );
            }).toList(),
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
      ToastStyle.success => Icons.check_circle,
      ToastStyle.error => Icons.error,
      ToastStyle.info => Icons.info,
      ToastStyle.warning => Icons.warning,
      ToastStyle.minimal => null,
    };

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
        if (config.title != null) const SizedBox(height: 4.0),
        Text(
          config.description,
          style: theme.getDescriptionStyle(effectiveTextColor),
        ),
      ],
    );

    final Widget toastContent = Container(
      padding: config.padding,
      decoration: BoxDecoration(
        color: effectiveBgColor,
        borderRadius: BorderRadius.circular(config.borderRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          effectiveIcon,
          if (config.icon != null || defaultIconData != null)
            const SizedBox(width: 12.0),
          Flexible(child: content),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      elevation: config.elevation,
      shadowColor: Colors.black.withAlpha(50),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(config.borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 1.0, sigmaY: 1.0),
          child: toastContent,
        ),
      ),
    );
  }
}
