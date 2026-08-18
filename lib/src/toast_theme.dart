import 'package:flutter/material.dart';

import 'enums.dart';

class ToastTheme {
  ToastTheme({
    Map<ToastStyle, Color>? lightBackgroundColors,
    Map<ToastStyle, Color>? darkBackgroundColors,
    Color? lightTextColor,
    Color? darkTextColor,
    Color? lightIconColor,
    Color? darkIconColor,
    double? titleFontSize,
    FontWeight? titleFontWeight,
    double? descriptionFontSize,
  }) : lightBackgroundColors =
           lightBackgroundColors ?? _defaultLightBackgroundColors,
       darkBackgroundColors =
           darkBackgroundColors ?? _defaultDarkBackgroundColors,
       lightTextColor = lightTextColor ?? _defaultLightTextColor,
       darkTextColor = darkTextColor ?? _defaultDarkTextColor,
       lightIconColor = lightIconColor ?? _defaultLightIconColor,
       darkIconColor = darkIconColor ?? _defaultDarkIconColor,
       titleFontSize = titleFontSize ?? _defaultTitleFontSize,
       titleFontWeight = titleFontWeight ?? _defaultTitleFontWeight,
       descriptionFontSize = descriptionFontSize ?? _defaultDescriptionFontSize;
  final Map<ToastStyle, Color> lightBackgroundColors;
  final Map<ToastStyle, Color> darkBackgroundColors;
  final Color lightTextColor;
  final Color darkTextColor;
  final Color lightIconColor;
  final Color darkIconColor;
  final double titleFontSize;
  final FontWeight titleFontWeight;
  final double descriptionFontSize;

  static final Map<ToastStyle, Color> _defaultLightBackgroundColors = {
    ToastStyle.success: Colors.green[400]!,
    ToastStyle.error: Colors.red[400]!,
    ToastStyle.info: Colors.blue[400]!,
    ToastStyle.warning: Colors.orange[400]!,
    ToastStyle.minimal: Colors.grey[400]!,
  };

  static final Map<ToastStyle, Color> _defaultDarkBackgroundColors = {
    ToastStyle.success: Colors.green[800]!,
    ToastStyle.error: Colors.red[800]!,
    ToastStyle.info: Colors.blue[800]!,
    ToastStyle.warning: Colors.orange[800]!,
    ToastStyle.minimal: Colors.grey[800]!,
  };

  static const Color _defaultLightTextColor = Colors.black87;
  static const Color _defaultDarkTextColor = Colors.white;
  static const Color _defaultLightIconColor = Colors.black87;
  static const Color _defaultDarkIconColor = Colors.white;

  static const double _defaultTitleFontSize = 16.0;
  static const FontWeight _defaultTitleFontWeight = FontWeight.bold;
  static const double _defaultDescriptionFontSize = 14.0;

  Color getBackgroundColor(ToastStyle style, Brightness brightness) {
    return brightness == Brightness.dark
        ? darkBackgroundColors[style]!
        : lightBackgroundColors[style]!;
  }

  Color getTextColor(ToastStyle style, Brightness brightness) {
    return brightness == Brightness.dark ? darkTextColor : lightTextColor;
  }

  Color getIconColor(Brightness brightness) {
    return brightness == Brightness.dark ? darkIconColor : lightIconColor;
  }

  TextStyle getTitleStyle(Color textColor) {
    return TextStyle(
      color: textColor,
      fontWeight: titleFontWeight,
      fontSize: titleFontSize,
    );
  }

  TextStyle getDescriptionStyle(Color textColor) {
    return TextStyle(color: textColor, fontSize: descriptionFontSize);
  }

  ToastTheme copyWith({
    Map<ToastStyle, Color>? backgroundColorOverridesLight,
    Map<ToastStyle, Color>? backgroundColorOverridesDark,
    Color? lightTextColor,
    Color? darkTextColor,
    Color? lightIconColor,
    Color? darkIconColor,
    double? titleFontSize,
    FontWeight? titleFontWeight,
    double? descriptionFontSize,
  }) {
    final newLightBg = Map<ToastStyle, Color>.from(lightBackgroundColors);
    if (backgroundColorOverridesLight != null) {
      newLightBg.addAll(backgroundColorOverridesLight);
    }

    final newDarkBg = Map<ToastStyle, Color>.from(darkBackgroundColors);
    if (backgroundColorOverridesDark != null) {
      newDarkBg.addAll(backgroundColorOverridesDark);
    }

    return ToastTheme(
      lightBackgroundColors: newLightBg,
      darkBackgroundColors: newDarkBg,
      lightTextColor: lightTextColor ?? this.lightTextColor,
      darkTextColor: darkTextColor ?? this.darkTextColor,
      lightIconColor: lightIconColor ?? this.lightIconColor,
      darkIconColor: darkIconColor ?? this.darkIconColor,
      titleFontSize: titleFontSize ?? this.titleFontSize,
      titleFontWeight: titleFontWeight ?? this.titleFontWeight,
      descriptionFontSize: descriptionFontSize ?? this.descriptionFontSize,
    );
  }
}
