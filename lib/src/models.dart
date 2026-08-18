import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'enums.dart';
import 'toast.dart';

/// An immutable description of one toast.
///
/// Equality is based on title and description only, which is what lets
/// [Toast.show] drop duplicates of a message that is already on screen.
class ToastConfig extends Equatable {
  /// Creates a toast configuration.
  const ToastConfig({
    required this.position,
    required this.description,
    required this.style,
    required this.duration,
    required this.animationDuration,
    required this.iconSize,
    required this.borderRadius,
    required this.elevation,
    required this.padding,
    required this.margin,
    required this.maxWidth,
    this.offset,
    this.title,
    this.icon,
    this.bgColor,
    this.textColor,
  });

  final ToastPosition position;
  final String? title;
  final String description;
  final Widget? icon;
  final ToastStyle style;
  final Duration duration;
  final Duration animationDuration;
  final Color? bgColor;
  final Color? textColor;
  final double iconSize;
  final double borderRadius;
  final double elevation;
  final EdgeInsets padding;
  final EdgeInsets margin;

  /// Widest the card is allowed to grow before its text wraps.
  final double maxWidth;

  /// Distance in logical pixels between the card and the top or bottom edge,
  /// on top of [margin] and the safe area. Null means 30% of the screen
  /// height. Ignored by [ToastPosition.center].
  final double? offset;

  @override
  List<Object?> get props => [title, description];
}

/// A toast that is currently on screen, pairing its [config] with the
/// [controller] driving its fade in and out.
class ToastItem {
  /// Binds a configuration to the animation controller animating it.
  ToastItem(this.config, this.controller);

  final ToastConfig config;
  final AnimationController controller;
}
