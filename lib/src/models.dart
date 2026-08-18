import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'enums.dart';

class ToastConfig extends Equatable {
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

  @override
  List<Object?> get props => [title, description];
}

class ToastItem {
  ToastItem(this.config, this.controller);

  final ToastConfig config;
  final AnimationController controller;
}
