import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  group('priority', () {
    toastTest('equal priorities keep first come first served', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      final shown = <String>[];
      for (final name in ['a', 'b', 'c']) {
        Toast.show(
          description: name,
          duration: const Duration(seconds: 1),
          offset: 0,
          onDismissed: () => shown.add(name),
        );
      }
      await settleIn(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 2));
        await settleOut(tester);
      }
      expect(shown, ['a', 'b', 'c']);
    });

    toastTest('urgent jumps ahead of normal in the queue', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      final shown = <String>[];
      void raise(String name, ToastPriority priority) => Toast.show(
        description: name,
        priority: priority,
        duration: const Duration(seconds: 1),
        offset: 0,
        onDismissed: () => shown.add(name),
      );
      raise('first', ToastPriority.normal);
      raise('normal', ToastPriority.normal);
      raise('urgent', ToastPriority.urgent);
      await settleIn(tester);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 2));
        await settleOut(tester);
      }
      expect(shown, ['first', 'urgent', 'normal']);
    });
  });

  group('repeat count', () {
    toastTest('a duplicate bumps the count and shows a badge', (tester) async {
      await pumpHost(tester);
      final first = Toast.show(
        description: 'again',
        duration: Duration.zero,
        offset: 0,
        showRepeatCount: true,
      );
      Toast.show(
        description: 'again',
        duration: Duration.zero,
        offset: 0,
        showRepeatCount: true,
      );
      Toast.show(
        description: 'again',
        duration: Duration.zero,
        offset: 0,
        showRepeatCount: true,
      );
      await settleIn(tester);

      expect(first.repeatCount, 3);
      expect(find.text('×3'), findsOneWidget);
      expect(Toast.visibleCount(), 1);
    });

    toastTest('no badge without showRepeatCount', (tester) async {
      await pumpHost(tester);
      final first = Toast.show(
        description: 'quiet',
        duration: Duration.zero,
        offset: 0,
      );
      Toast.show(description: 'quiet', duration: Duration.zero, offset: 0);
      await settleIn(tester);

      expect(first.repeatCount, 2);
      expect(find.text('×2'), findsNothing);
    });
  });

  group('swipe direction', () {
    toastTest('a swipe against swipeDirection does not dismiss', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(
        description: 'right only',
        duration: Duration.zero,
        offset: 0,
        dismissOnSwipe: true,
        swipeDirection: DismissDirection.startToEnd,
      );
      await settleIn(tester);

      await tester.fling(find.text('right only'), const Offset(-500, 0), 1500);
      await tester.pumpAndSettle();
      expect(find.text('right only'), findsOneWidget);

      await tester.fling(find.text('right only'), const Offset(500, 0), 1500);
      await tester.pumpAndSettle();
      expect(find.text('right only'), findsNothing);
    });
  });

  group('undo', () {
    toastTest('Toast.undo runs onUndo and dismisses', (tester) async {
      await pumpHost(tester);
      var undone = 0;
      Toast.undo(description: 'Deleted', onUndo: () => undone++, offset: 0);
      await settleIn(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Undo'));
      await settleOut(tester);

      expect(undone, 1);
      expect(find.text('Deleted'), findsNothing);
    });

    toastTest('letting an undo toast time out does not undo', (tester) async {
      await pumpHost(tester);
      var undone = 0;
      Toast.undo(
        description: 'Deleted',
        onUndo: () => undone++,
        offset: 0,
        duration: const Duration(seconds: 1),
      );
      await settleIn(tester);
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);

      expect(undone, 0);
      expect(Toast.visibleCount(), 0);
    });
  });

  group('pause on touch', () {
    toastTest('a finger held down on a toast holds its timer', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'hold',
        duration: const Duration(seconds: 1),
        offset: 0,
        dismissOnTap: true,
      );
      await settleIn(tester);

      final finger = await tester.startGesture(
        tester.getCenter(find.text('hold')),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('hold'), findsOneWidget);

      await finger.cancel();
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);
      expect(find.text('hold'), findsNothing);
    });

    toastTest('releasing restarts the timer', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'release',
        duration: const Duration(seconds: 1),
        offset: 0,
        onTap: () {},
      );
      await settleIn(tester);

      final finger = await tester.startGesture(
        tester.getCenter(find.text('release')),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('release'), findsOneWidget);

      await finger.cancel();
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);
      expect(find.text('release'), findsNothing);
    });

    toastTest('pauseOnTouch: false lets the timer run', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'no touch hold',
        duration: const Duration(seconds: 1),
        offset: 0,
        onTap: () {},
        pauseOnTouch: false,
      );
      await settleIn(tester);

      final finger = await tester.startGesture(
        tester.getCenter(find.text('no touch hold')),
      );
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);
      expect(find.text('no touch hold'), findsNothing);
      await finger.cancel();
    });

    toastTest('a touch and a mouse both holding need both to let go', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(
        description: 'both',
        duration: const Duration(seconds: 1),
        offset: 0,
        onTap: () {},
      );
      await settleIn(tester);
      final center = tester.getCenter(find.text('both'));

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(center);
      final finger = await tester.startGesture(center);
      await finger.cancel();
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('both'), findsOneWidget);

      await mouse.moveTo(const Offset(1, 1));
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);
      expect(find.text('both'), findsNothing);
    });
  });

  group('queue cap', () {
    toastTest('maxQueued drops the lowest priority waiting toast', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.maxQueued = 2;
      addTearDown(() => Toast.maxQueued = Toast.defaultMaxQueued);
      final dropped = <String>[];
      void raise(String name, ToastPriority priority) => Toast.show(
        description: name,
        priority: priority,
        duration: Duration.zero,
        offset: 0,
        onDismissed: () => dropped.add(name),
      );
      raise('on screen', ToastPriority.normal);
      raise('keep a', ToastPriority.normal);
      raise('keep b', ToastPriority.high);
      raise('overflow', ToastPriority.low);
      await settleIn(tester);

      expect(Toast.queuedCount(), 2);
      expect(dropped, ['overflow']);
    });

    toastTest('a dropped toast closes its handle', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.maxQueued = 1;
      addTearDown(() => Toast.maxQueued = Toast.defaultMaxQueued);
      Toast.show(description: 'screen', duration: Duration.zero, offset: 0);
      Toast.show(description: 'queued', duration: Duration.zero, offset: 0);
      final dropped = Toast.show(
        description: 'dropped',
        duration: Duration.zero,
        offset: 0,
      );
      await settleIn(tester);

      expect(dropped.isActive, isFalse);
      expect(Toast.queuedCount(), 1);
    });
  });
}
