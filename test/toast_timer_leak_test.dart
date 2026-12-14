import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

/// These tests deliberately skip [toastTest]'s teardown: flutter_test fails a
/// test that ends with a pending Timer, so finishing without `Toast.reset()`
/// is the "no timer leaked" assertion.
void leakTest(String description, WidgetTesterCallback body) {
  testWidgets(description, (tester) async {
    Toast.navigatorKey = null;
    Toast.maxVisible = Toast.defaultMaxVisible;
    addTearDown(Toast.reset);
    await body(tester);
  });
}

const _long = Duration(seconds: 30);

void main() {
  group('no leaked timers', () {
    leakTest('early handle.dismiss cancels the dismissal timer', (
      tester,
    ) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'a', duration: _long);
      await settleIn(tester);

      handle.dismiss();
      await settleOut(tester);

      expect(Toast.visibleCount(), 0);
    });

    leakTest('a de-duplicated restart leaves a single timer', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(
        description: 'dup',
        duration: _long,
        restartOnDuplicate: true,
      );
      await settleIn(tester);
      Toast.show(description: 'dup', duration: _long, restartOnDuplicate: true);
      Toast.show(description: 'dup', duration: _long, restartOnDuplicate: true);

      handle.dismiss();
      await settleOut(tester);

      expect(Toast.visibleCount(), 0);
    });

    leakTest('dismissAll clears active and queued toasts', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(description: 'a', duration: _long);
      Toast.show(description: 'b', duration: _long);
      await settleIn(tester);

      Toast.dismissAll();
      await settleOut(tester);

      expect(Toast.visibleCount(), 0);
      expect(Toast.queuedCount(), 0);
    });

    leakTest('a queued toast dismissed before promotion has no timer', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 1);
      final first = Toast.show(description: 'a', duration: _long);
      final queued = Toast.show(description: 'b', duration: _long);
      await settleIn(tester);

      queued.dismiss();
      first.dismiss();
      await settleOut(tester);

      expect(Toast.visibleCount() + Toast.queuedCount(), 0);
    });

    leakTest('update with a new duration replaces rather than adds', (
      tester,
    ) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'a', duration: _long);
      await settleIn(tester);
      handle.update(duration: _long);
      handle.update(duration: const Duration(seconds: 5));

      handle.dismiss();
      await settleOut(tester);

      expect(Toast.visibleCount(), 0);
    });

    leakTest('updating a leaving toast starts no timer', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'a', duration: _long);
      await settleIn(tester);

      handle.dismiss();
      handle.update(duration: _long);
      await settleOut(tester);

      expect(Toast.visibleCount(), 0);
    });

    leakTest('hover pause then dismiss leaves no timer', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'hover me', duration: _long);
      await settleIn(tester);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('hover me')));
      await tester.pump();
      await mouse.moveTo(const Offset(1, 1)); // release restarts the timer
      await tester.pump();

      handle.dismiss();
      await settleOut(tester);

      expect(Toast.visibleCount(), 0);
    });

    leakTest('dismissing while hovered leaves no timer', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'hover me', duration: _long);
      await settleIn(tester);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('hover me')));
      await tester.pump();

      handle.dismiss();
      await mouse.moveTo(const Offset(1, 1)); // release after leaving
      await settleOut(tester);

      expect(Toast.visibleCount(), 0);
    });

    leakTest('reset mid-leave leaves no timer or ticker', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'a', duration: _long);
      Toast.show(description: 'b', duration: _long);
      await settleIn(tester);

      handle.dismiss();
      await tester.pump();
      Toast.reset();
      await tester.pump();

      expect(Toast.visibleCount(), 0);
    });
  });
}
