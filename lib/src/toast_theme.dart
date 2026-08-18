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
    Color? lightBorderColor,
    Color? darkBorderColor,
    this.fontFamily,
    double? titleFontSize,
    FontWeight? titleFontWeight,
    double? titleLetterSpacing,
    double? titleHeight,
    double? descriptionFontSize,
    FontWeight? descriptionFontWeight,
    double? descriptionLetterSpacing,
    double? descriptionHeight,
    double? descriptionOpacity,
  }) : lightBackgroundColors =
           lightBackgroundColors ?? _defaultLightBackgroundColors,
       darkBackgroundColors =
           darkBackgroundColors ?? _defaultDarkBackgroundColors,
       lightTextColor = lightTextColor ?? _defaultLightTextColor,
       darkTextColor = darkTextColor ?? _defaultDarkTextColor,
       lightIconColor = lightIconColor ?? _defaultLightIconColor,
       darkIconColor = darkIconColor ?? _defaultDarkIconColor,
       lightBorderColor = lightBorderColor ?? _defaultLightBorderColor,
       darkBorderColor = darkBorderColor ?? _defaultDarkBorderColor,
       titleFontSize = titleFontSize ?? _defaultTitleFontSize,
       titleFontWeight = titleFontWeight ?? _defaultTitleFontWeight,
       titleLetterSpacing = titleLetterSpacing ?? _defaultTitleLetterSpacing,
       titleHeight = titleHeight ?? _defaultTitleHeight,
       descriptionFontSize = descriptionFontSize ?? _defaultDescriptionFontSize,
       descriptionFontWeight =
           descriptionFontWeight ?? _defaultDescriptionFontWeight,
       descriptionLetterSpacing =
           descriptionLetterSpacing ?? _defaultDescriptionLetterSpacing,
       descriptionHeight = descriptionHeight ?? _defaultDescriptionHeight,
       descriptionOpacity = descriptionOpacity ?? _defaultDescriptionOpacity;

  /// Background colour per style, used when the ambient theme is light.
  final Map<ToastStyle, Color> lightBackgroundColors;

  /// Background colour per style, used when the ambient theme is dark.
  final Map<ToastStyle, Color> darkBackgroundColors;
  final Color lightTextColor;
  final Color darkTextColor;
  final Color lightIconColor;
  final Color darkIconColor;

  /// Hairline drawn around the card, which separates it from the backdrop.
  final Color lightBorderColor;

  /// Hairline drawn around the card, which separates it from the backdrop.
  final Color darkBorderColor;

  /// Font family for both lines. Falls back to the ambient font when null.
  final String? fontFamily;

  final double titleFontSize;
  final FontWeight titleFontWeight;
  final double titleLetterSpacing;
  final double titleHeight;
  final double descriptionFontSize;
  final FontWeight descriptionFontWeight;
  final double descriptionLetterSpacing;
  final double descriptionHeight;

  /// Opacity applied to the description, so it reads as secondary to the title.
  final double descriptionOpacity;

  static final Map<ToastStyle, Color> _defaultLightBackgroundColors = {
    ToastStyle.success: const Color(0xFF15803D),
    ToastStyle.error: const Color(0xFFDC2626),
    ToastStyle.info: const Color(0xFF2563EB),
    ToastStyle.warning: const Color(0xFFC2620C),
    ToastStyle.minimal: const Color(0xFF1F2937),
  };

  static final Map<ToastStyle, Color> _defaultDarkBackgroundColors = {
    ToastStyle.success: const Color(0xFF14532D),
    ToastStyle.error: const Color(0xFF7F1D1D),
    ToastStyle.info: const Color(0xFF1E3A8A),
    ToastStyle.warning: const Color(0xFF7C3E06),
    ToastStyle.minimal: const Color(0xFF111827),
  };

  static const Color _defaultLightTextColor = Color(0xFFFFFFFF);
  static const Color _defaultDarkTextColor = Color(0xFFF3F4F6);
  static const Color _defaultLightIconColor = Color(0xFFFFFFFF);
  static const Color _defaultDarkIconColor = Color(0xFFF3F4F6);
  static const Color _defaultLightBorderColor = Color(0x1FFFFFFF);
  static const Color _defaultDarkBorderColor = Color(0x1AFFFFFF);

  static const double _defaultTitleFontSize = 15.0;
  static const FontWeight _defaultTitleFontWeight = FontWeight.w600;
  static const double _defaultTitleLetterSpacing = -0.1;
  static const double _defaultTitleHeight = 1.25;
  static const double _defaultDescriptionFontSize = 13.5;
  static const FontWeight _defaultDescriptionFontWeight = FontWeight.w400;
  static const double _defaultDescriptionLetterSpacing = 0.05;
  static const double _defaultDescriptionHeight = 1.35;
  static const double _defaultDescriptionOpacity = 0.88;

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

  /// Resolves the hairline border colour for [brightness].
  Color getBorderColor(Brightness brightness) {
    return brightness == Brightness.dark ? darkBorderColor : lightBorderColor;
  }

  /// Builds the title text style in [textColor].
  TextStyle getTitleStyle(Color textColor) {
    return TextStyle(
      color: textColor,
      fontFamily: fontFamily,
      fontWeight: titleFontWeight,
      fontSize: titleFontSize,
      letterSpacing: titleLetterSpacing,
      height: titleHeight,
    );
  }

  /// Builds the description text style in [textColor].
  ///
  /// [descriptionOpacity] is folded into the colour, so a description sits
  /// one step back from its title without needing a second colour field.
  TextStyle getDescriptionStyle(Color textColor) {
    return TextStyle(
      color: textColor.withValues(alpha: descriptionOpacity),
      fontFamily: fontFamily,
      fontWeight: descriptionFontWeight,
      fontSize: descriptionFontSize,
      letterSpacing: descriptionLetterSpacing,
      height: descriptionHeight,
    );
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
    Color? lightBorderColor,
    Color? darkBorderColor,
    String? fontFamily,
    double? titleFontSize,
    FontWeight? titleFontWeight,
    double? titleLetterSpacing,
    double? titleHeight,
    double? descriptionFontSize,
    FontWeight? descriptionFontWeight,
    double? descriptionLetterSpacing,
    double? descriptionHeight,
    double? descriptionOpacity,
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
      lightBorderColor: lightBorderColor ?? this.lightBorderColor,
      darkBorderColor: darkBorderColor ?? this.darkBorderColor,
      fontFamily: fontFamily ?? this.fontFamily,
      titleFontSize: titleFontSize ?? this.titleFontSize,
      titleFontWeight: titleFontWeight ?? this.titleFontWeight,
      titleLetterSpacing: titleLetterSpacing ?? this.titleLetterSpacing,
      titleHeight: titleHeight ?? this.titleHeight,
      descriptionFontSize: descriptionFontSize ?? this.descriptionFontSize,
      descriptionFontWeight:
          descriptionFontWeight ?? this.descriptionFontWeight,
      descriptionLetterSpacing:
          descriptionLetterSpacing ?? this.descriptionLetterSpacing,
      descriptionHeight: descriptionHeight ?? this.descriptionHeight,
      descriptionOpacity: descriptionOpacity ?? this.descriptionOpacity,
    );
  }
}
