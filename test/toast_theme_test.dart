import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

void main() {
  test('equal themes hash alike whatever order their maps were built in', () {
    final a = const ToastTheme().copyWith(
      lightBackgroundColors: {
        ToastStyle.info: const Color(0xFF111111),
        ToastStyle.error: const Color(0xFF222222),
      },
    );
    final b = const ToastTheme().copyWith(
      lightBackgroundColors: {
        ToastStyle.error: const Color(0xFF222222),
        ToastStyle.info: const Color(0xFF111111),
      },
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });

  group('defaults', () {
    test(
      'the constructor is const, so a theme can be a compile-time value',
      () {
        const theme = ToastTheme();
        expect(theme.titleFontSize, 15.0);
        expect(theme.descriptionOpacity, 0.88);
        expect(theme.blurSigma, 12.0);
        expect(theme.spacing, 10.0);
      },
    );

    test('background colours differ per brightness', () {
      const theme = ToastTheme();
      for (final style in ToastStyle.values) {
        expect(
          theme.getBackgroundColor(style, Brightness.light),
          isNot(theme.getBackgroundColor(style, Brightness.dark)),
          reason: '$style should read differently in dark mode',
        );
      }
    });

    test('a partial colour map still resolves every style', () {
      const theme = ToastTheme(
        lightBackgroundColors: {ToastStyle.info: Color(0xFF123456)},
      );
      expect(
        theme.getBackgroundColor(ToastStyle.info, Brightness.light),
        const Color(0xFF123456),
      );
      // The styles the map leaves out fall back instead of throwing.
      for (final style in ToastStyle.values) {
        expect(
          () => theme.getBackgroundColor(style, Brightness.light),
          returnsNormally,
        );
      }
    });

    test('descriptionOpacity is folded into the description colour', () {
      const theme = ToastTheme(descriptionOpacity: 0.5);
      const white = Color(0xFFFFFFFF);
      expect(theme.getTitleStyle(white).color, white);
      expect(theme.getDescriptionStyle(white).color!.a, closeTo(0.5, 0.01));
    });

    test('fontFamily reaches both lines', () {
      const theme = ToastTheme(fontFamily: 'Inter');
      expect(theme.getTitleStyle(const Color(0xFF000000)).fontFamily, 'Inter');
      expect(
        theme.getDescriptionStyle(const Color(0xFF000000)).fontFamily,
        'Inter',
      );
    });
  });

  group('copyWith', () {
    test('merges background colours instead of replacing the map', () {
      const base = ToastTheme();
      final tweaked = base.copyWith(
        lightBackgroundColors: {ToastStyle.success: const Color(0xFF00FF00)},
      );

      expect(
        tweaked.getBackgroundColor(ToastStyle.success, Brightness.light),
        const Color(0xFF00FF00),
      );
      expect(
        tweaked.getBackgroundColor(ToastStyle.error, Brightness.light),
        base.getBackgroundColor(ToastStyle.error, Brightness.light),
      );
    });

    test('leaves untouched fields alone', () {
      const base = ToastTheme(titleFontSize: 20, fontFamily: 'Inter');
      final tweaked = base.copyWith(descriptionFontSize: 11);

      expect(tweaked.titleFontSize, 20);
      expect(tweaked.fontFamily, 'Inter');
      expect(tweaked.descriptionFontSize, 11);
    });

    test('an empty copyWith is equal to its source', () {
      const base = ToastTheme(titleFontSize: 17, blurSigma: 4);
      expect(base.copyWith(), base);
      expect(base.copyWith().hashCode, base.hashCode);
    });
  });

  group('equality', () {
    test('two default themes are equal', () {
      expect(const ToastTheme(), const ToastTheme());
      expect(const ToastTheme().hashCode, const ToastTheme().hashCode);
    });

    test('a changed field breaks equality', () {
      expect(const ToastTheme(titleFontSize: 16), isNot(const ToastTheme()));
      expect(const ToastTheme(spacing: 2), isNot(const ToastTheme()));
      expect(
        const ToastTheme(lightBackgroundColors: {ToastStyle.info: Colors.red}),
        isNot(const ToastTheme()),
      );
    });
  });
}
