import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

class _PaintCounter extends CustomPainter {
  _PaintCounter(this.onPaint);
  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_PaintCounter oldDelegate) => false;
}

void main() {
  toastTest('a swipeable toast leaves taps beside the card to the screen', (
    tester,
  ) async {
    var taps = 0;
    await pumpHost(
      tester,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps++,
        child: const SizedBox.expand(),
      ),
    );
    Toast.show(description: 'hi', dismissOnSwipe: true);
    await settleIn(tester);

    await tester.tapAt(Offset(60, tester.getCenter(find.text('hi')).dy));

    expect(taps, 1);
  });

  toastTest('a repeat raised while a swiped toast collapses is shown', (
    tester,
  ) async {
    await pumpHost(tester);
    final first = Toast.show(description: 'hi', dismissOnSwipe: true);
    await settleIn(tester);

    await tester.fling(find.text('hi'), const Offset(500, 0), 2000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 50));
    final second = Toast.show(description: 'hi', dismissOnSwipe: true);

    expect(second, isNot(first));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(second.isActive, isTrue);
  });

  toastTest('large text in a full stack does not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpHost(tester);
    for (var i = 0; i < 5; i++) {
      Toast.show(title: 'Title $i', description: 'A longer message $i');
    }
    await settleIn(tester);

    expect(tester.takeException(), isNull);
  });

  toastTest('a long action label at large text does not overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpHost(tester);
    Toast.show(
      description: 'Failed',
      actionLabel: 'Retry the upload now',
      onAction: () {},
      offset: 0,
    );
    await settleIn(tester);

    expect(tester.takeException(), isNull);
  });

  toastTest('the action button follows the text direction', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    Toast.init(navigatorKey: navigatorKey);
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const SizedBox(),
      ),
    );
    Toast.show(description: 'msg', actionLabel: 'Go', onAction: () {});
    await settleIn(tester);

    final gap =
        tester.getRect(find.text('msg')).left -
        tester.getRect(find.byType(TextButton)).right;
    expect(gap, greaterThanOrEqualTo(8));
  });

  toastTest('an update from build does not throw', (tester) async {
    final navigatorKey = await pumpHost(tester);
    final handle = Toast.show(description: 'before', duration: Duration.zero);
    await settleIn(tester);

    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) {
            handle.update(description: 'after');
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('after'), findsOneWidget);
  });

  toastTest('a replaced navigator frees slots held by persistent toasts', (
    tester,
  ) async {
    final navigatorKey = await pumpHost(tester, maxVisible: 1);
    Toast.show(description: 'old', duration: Duration.zero);
    await settleIn(tester);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(hostApp(navigatorKey: navigatorKey));
    Toast.show(description: 'new');
    await settleIn(tester);

    expect(find.text('new'), findsOneWidget);
  });

  toastTest('maxQueued does not count toasts that have a free slot', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    Toast.init(navigatorKey: navigatorKey);
    Toast.maxQueued = 0;
    addTearDown(() => Toast.maxQueued = Toast.defaultMaxQueued);
    final handle = Toast.show(description: 'before runApp');

    await tester.pumpWidget(hostApp(navigatorKey: navigatorKey));
    await settleIn(tester);

    expect(handle.isActive, isTrue);
    expect(find.text('before runApp'), findsOneWidget);
  });

  toastTest('raising maxVisible through init shows waiting toasts', (
    tester,
  ) async {
    final navigatorKey = await pumpHost(tester, maxVisible: 1);
    Toast.show(description: 'a');
    Toast.show(description: 'b');

    Toast.init(navigatorKey: navigatorKey, maxVisible: 2);

    expect(Toast.visibleCount(), 2);
  });

  toastTest('turning pauseInBackground off restarts held timers', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    Toast.init(navigatorKey: navigatorKey, pauseInBackground: true);
    await tester.pumpWidget(hostApp(navigatorKey: navigatorKey));
    addTearDown(() => Toast.init(navigatorKey: navigatorKey));
    final handle = Toast.show(description: 'a');
    await settleIn(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);

    Toast.init(navigatorKey: navigatorKey);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 3));
    await settleOut(tester);

    expect(handle.isActive, isFalse);
  });

  toastTest('making a hovered toast persistent does not leak the hold', (
    tester,
  ) async {
    await pumpHost(tester);
    final handle = Toast.show(description: 'a', showCloseButton: true);
    await settleIn(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(find.text('a')));
    await mouse.moveTo(tester.getCenter(find.text('a')));
    await tester.pump();

    handle.update(duration: Duration.zero);
    await tester.pump();
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    handle.update(duration: const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    await settleOut(tester);
    await mouse.removePointer();

    expect(handle.isActive, isFalse);
  });

  toastTest('a throwing promise error message does not leave loading up', (
    tester,
  ) async {
    await pumpHost(tester);
    final failing = Completer<int>();
    final done = expectLater(
      Toast.promise(
        failing.future,
        loading: 'Loading',
        success: (_) => 'ok',
        error: (_) => throw StateError('bad message'),
      ),
      throwsStateError,
    );
    await settleIn(tester);
    failing.completeError(Exception('boom'));
    await done;
    await settleOut(tester);

    expect(Toast.visibleCount(), 0);
  });

  toastTest('a countdown restarted or progress set from build do not throw', (
    tester,
  ) async {
    final navigatorKey = await pumpHost(tester);
    final timed = Toast.show(description: 'a', showProgress: true);
    final upload = Toast.show(description: 'b', duration: Duration.zero);
    await settleIn(tester);
    await tester.pump(const Duration(milliseconds: 500));

    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) {
            timed.update(duration: const Duration(seconds: 5));
            upload.setProgress(0.5);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(
      tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .map((bar) => bar.value),
      contains(0.5),
    );
  });

  toastTest('a countdown added by update keeps builder state', (tester) async {
    await pumpHost(tester);
    final handle = Toast.show(
      description: 'a',
      duration: Duration.zero,
      showProgress: true,
      builder: (_, _) => const TextField(),
    );
    await settleIn(tester);
    final state = tester.state(find.byType(TextField));

    handle.update(duration: const Duration(seconds: 5));
    await tester.pump();

    expect(tester.state(find.byType(TextField)), same(state));
  });

  toastTest('the countdown does not repaint the card content', (tester) async {
    await pumpHost(tester);
    var paints = 0;
    Toast.show(
      description: 'x',
      showProgress: true,
      duration: const Duration(seconds: 5),
      builder: (_, _) => CustomPaint(
        size: const Size(100, 40),
        painter: _PaintCounter(() => paints++),
      ),
    );
    await settleIn(tester);
    paints = 0;

    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(paints, 0);
  });
}
