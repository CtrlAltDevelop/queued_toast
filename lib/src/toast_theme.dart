import 'package:flutter/material.dart';

import 'enums.dart';

/// Colours and text styles shared by every toast.
///
/// Pass an instance to [Toast.init] to restyle the whole app's toasts. Every
/// field has a sensible default, so override only what you care about.
class ToastTheme {
  /// Creates a theme, falling back to the built-in defaults for anything
  /// left unset.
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

  /// Background colour per style, used when the ambient theme is light.
  final Map<ToastStyle, Color> lightBackgroundColors;

  /// Background colour per style, used when the ambient theme is dark.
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

  /// Resolves the background colour for [style] at [brightness].
  Color getBackgroundColor(ToastStyle style, Brightness brightness) {
    return brightness == Brightness.dark
        ? darkBackgroundColors[style]!
        : lightBackgroundColors[style]!;
  }

  /// Resolves the title and description colour for [brightness].
  Color getTextColor(ToastStyle style, Brightness brightness) {
    return brightness == Brightness.dark ? darkTextColor : lightTextColor;
  }

  /// Resolves the icon colour for [brightness].
  Color getIconColor(Brightness brightness) {
    return brightness == Brightness.dark ? darkIconColor : lightIconColor;
  }

  /// Builds the title text style in [textColor].
  TextStyle getTitleStyle(Color textColor) {
    return TextStyle(
      color: textColor,
      fontWeight: titleFontWeight,
      fontSize: titleFontSize,
    );
  }

  /// Builds the description text style in [textColor].
  TextStyle getDescriptionStyle(Color textColor) {
    return TextStyle(color: textColor, fontSize: descriptionFontSize);
  }

  /// Returns a copy with the given overrides applied.
  ///
  /// Background-colour maps are merged into the existing ones rather than
  /// replacing them, so overriding one [ToastStyle] leaves the rest intact.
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
