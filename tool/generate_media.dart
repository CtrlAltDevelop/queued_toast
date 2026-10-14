// Renders the images used by the README and the pub.dev listing.
//
//   flutter test tool/generate_media.dart --update-goldens
//   python3 tool/assemble_gif.py
//
// Stills land in screenshots/, GIF frames in build/gif_frames/ for the Python
// script to encode. Nothing here ships with the package.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

const Size _logicalSize = Size(390, 760);

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;

  // Without these the renderer falls back to a placeholder font and every
  // glyph, icons included, comes out as an empty box.
  for (final entry in {
    'Roboto': 'Roboto-Regular.ttf',
    'MaterialIcons': 'MaterialIcons-Regular.otf',
  }.entries) {
    final file = File('${dir.path}/${entry.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key)
      ..addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
    await loader.load();
  }
}

/// A plausible host app, so the toasts sit on real content rather than a void.
class _DemoApp extends StatelessWidget {
  const _DemoApp({required this.brightness});

  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF4F46E5),
        brightness: brightness,
        fontFamily: 'Roboto',
      ),
      home: const _DemoScreen(),
    );
  }
}

class _DemoScreen extends StatelessWidget {
  const _DemoScreen();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio'),
        backgroundColor: scheme.surfaceContainerHighest,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final row in const [
            ('BTC / USDT', '64,120.40', '+2.4%'),
            ('ETH / USDT', '3,180.75', '+1.1%'),
            ('SOL / USDT', '148.20', '-0.8%'),
            ('AVAX / USDT', '36.55', '+0.3%'),
            ('DOT / USDT', '7.12', '-1.6%'),
            ('LINK / USDT', '17.84', '+0.9%'),
          ])
            Card(
              elevation: 0,
              color: scheme.surfaceContainerHigh,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(row.$1),
                subtitle: Text(row.$2),
                trailing: Text(
                  row.$3,
                  style: TextStyle(
                    color: row.$3.startsWith('-')
                        ? scheme.error
                        : const Color(0xFF15803D),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    Toast.init(navigatorKey: _navigatorKey);
  });

  Future<void> boot(WidgetTester tester, Brightness brightness) async {
    // flutter_test draws shadows as flat silhouettes unless this is off. The
    // framework asserts it is back on by the end of the test body, which is
    // what drain() restores.
    debugDisableShadows = false;
    tester.view.physicalSize = _logicalSize * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_DemoApp(brightness: brightness));
  }

  // Toasts hold a delayed timer until they expire; run it out so the test ends
  // with an empty overlay and no pending timers.
  Future<void> drain(WidgetTester tester) async {
    await tester.pump(const Duration(minutes: 6));
    await tester.pumpAndSettle();
    debugDisableShadows = true;
  }

  const forever = Duration(minutes: 5);

  testWidgets('styles', (tester) async {
    await boot(tester, Brightness.light);
    for (final (style, title, description) in const [
      (ToastStyle.success, 'Order filled', '0.5 BTC at 64,120 USDT'),
      (ToastStyle.info, 'Syncing', 'Fetching the latest candles.'),
      (ToastStyle.warning, 'Slippage', 'Price moved 0.8% while you waited.'),
      (ToastStyle.error, 'Rejected', 'Insufficient margin for this order.'),
      (ToastStyle.minimal, 'Saved', 'Watchlist updated.'),
    ]) {
      Toast.show(
        title: title,
        description: description,
        style: style,
        position: ToastPosition.center,
        duration: forever,
      );
    }
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/styles.png'),
    );
    await drain(tester);
  });

  testWidgets('positions', (tester) async {
    await boot(tester, Brightness.light);
    Toast.show(
      title: 'Top, 24px offset',
      description: 'Anchored below the status bar.',
      style: ToastStyle.info,
      position: ToastPosition.top,
      offset: 24,
      duration: forever,
    );
    Toast.show(
      title: 'Center',
      description: 'Its own queue, unaffected by the others.',
      style: ToastStyle.minimal,
      position: ToastPosition.center,
      duration: forever,
    );
    Toast.show(
      title: 'Bottom, 32px offset',
      description: 'Anchored above the home indicator.',
      style: ToastStyle.success,
      position: ToastPosition.bottom,
      offset: 32,
      duration: forever,
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/positions.png'),
    );
    await drain(tester);
  });

  testWidgets('dark', (tester) async {
    await boot(tester, Brightness.dark);
    for (final (style, title, description) in const [
      (ToastStyle.error, 'Rejected', 'Insufficient margin for this order.'),
      (ToastStyle.warning, 'Slippage', 'Price moved 0.8% while you waited.'),
      (ToastStyle.success, 'Order filled', '0.5 BTC at 64,120 USDT'),
    ]) {
      Toast.show(
        title: title,
        description: description,
        style: style,
        position: ToastPosition.bottom,
        offset: 32,
        duration: forever,
      );
    }
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/dark.png'),
    );
    await drain(tester);
  });

  testWidgets('queue frames', (tester) async {
    await boot(tester, Brightness.light);

    var frame = 0;
    Future<void> capture() async {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../build/gif_frames/${frame.toString().padLeft(3, '0')}.png',
        ),
      );
      frame++;
    }

    // Seven distinct toasts, five slots: the last two wait for a free slot.
    const messages = [
      (ToastStyle.success, 'Order filled', '0.5 BTC at 64,120 USDT'),
      (ToastStyle.info, 'Syncing', 'Fetching the latest candles.'),
      (ToastStyle.warning, 'Slippage', 'Price moved 0.8% while you waited.'),
      (ToastStyle.error, 'Rejected', 'Insufficient margin for this order.'),
      (ToastStyle.minimal, 'Saved', 'Watchlist updated.'),
      (ToastStyle.info, 'Queued #6', 'Waiting for a free slot.'),
      (ToastStyle.info, 'Queued #7', 'Waiting for a free slot.'),
    ];

    await capture();
    for (final (style, title, description) in messages) {
      Toast.show(
        title: title,
        description: description,
        style: style,
        position: ToastPosition.bottom,
        offset: 32,
        duration: const Duration(milliseconds: 2400),
      );
      // Five 80 ms frames per toast covers its 300 ms entrance plus a beat.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 80));
        await capture();
      }
    }
    // Ride out the expiries, which is where the queued toasts get their turn.
    for (var i = 0; i < 45; i++) {
      await tester.pump(const Duration(milliseconds: 80));
      await capture();
    }
    await drain(tester);
  });
}
