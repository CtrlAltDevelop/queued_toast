import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

double progressOf(WidgetTester tester) => tester
    .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
    .value!;

void main() {
  group('progress bar', () {
    toastTest('empties with the duration and freezes on pause', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(
        description: 'counting',
        showProgress: true,
        duration: const Duration(seconds: 4),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(progressOf(tester), closeTo(0.5, 0.05));

      handle.pause();
      await tester.pump(const Duration(seconds: 1));
      expect(progressOf(tester), closeTo(0.5, 0.05));
    });

    toastTest('is absent by default', (tester) async {
      await pumpHost(tester);
      Toast.show(description: 'plain');
      await settleIn(tester);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  });

  group('close button', () {
    toastTest('dismisses and reports the reason', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(
        description: 'closable',
        showCloseButton: true,
        offset: 0,
      );
      await settleIn(tester);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await settleOut(tester);

      expect(find.text('closable'), findsNothing);
      expect(await handle.dismissReason, ToastDismissReason.closeButton);
    });
  });

  group('dedupeKey', () {
    toastTest('merges by key and keeps keyed apart from unkeyed', (
      tester,
    ) async {
      await pumpHost(tester);
      final first = Toast.show(description: '10%', dedupeKey: 'upload');
      final same = Toast.show(description: '20%', dedupeKey: 'upload');
      final unkeyed = Toast.show(description: '10%');

      expect(same, first);
      expect(unkeyed, isNot(first));
    });
  });

  group('groups', () {
    toastTest('dismissGroup clears visible and queued members only', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 2);
      final visible = Toast.show(description: 'a', group: 'sync');
      final other = Toast.show(description: 'b');
      final queued = Toast.show(description: 'c', group: 'sync');
      final waiting = Toast.show(description: 'd');
      await settleIn(tester);

      Toast.dismissGroup('sync');
      await settleOut(tester);

      expect(visible.isActive, isFalse);
      expect(queued.isActive, isFalse);
      expect(other.isActive, isTrue);
      expect(waiting.isActive, isTrue);
      expect(await queued.dismissReason, ToastDismissReason.dismissed);
    });
  });

  group('dismiss reason', () {
    toastTest('timeout, overflow and reset', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.maxQueued = 1;
      addTearDown(() => Toast.maxQueued = Toast.defaultMaxQueued);

      final timed = Toast.show(description: 'a');
      final kept = Toast.show(description: 'b', duration: Duration.zero);
      final dropped = Toast.show(description: 'c');
      expect(await dropped.dismissReason, ToastDismissReason.overflow);

      await settleIn(tester);
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);
      expect(await timed.dismissReason, ToastDismissReason.timeout);

      Toast.reset();
      expect(await kept.dismissReason, ToastDismissReason.reset);
    });

    toastTest('tap, swipe and action', (tester) async {
      await pumpHost(tester);
      final tapped = Toast.show(
        description: 'tap me',
        dismissOnTap: true,
        offset: 0,
      );
      await settleIn(tester);
      await tester.tap(find.text('tap me'));
      await settleOut(tester);
      expect(await tapped.dismissReason, ToastDismissReason.tap);

      final swiped = Toast.show(
        description: 'swipe me',
        dismissOnSwipe: true,
        offset: 0,
      );
      await settleIn(tester);
      await tester.drag(find.text('swipe me'), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(await swiped.dismissReason, ToastDismissReason.swipe);

      final acted = Toast.show(
        description: 'act',
        actionLabel: 'Go',
        onAction: () {},
        offset: 0,
      );
      await settleIn(tester);
      await tester.tap(find.text('Go'));
      await settleOut(tester);
      expect(await acted.dismissReason, ToastDismissReason.action);
    });
  });

  group('pause and resume', () {
    toastTest('a paused toast waits, resume starts the duration over', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(description: 'blocker', duration: Duration.zero).dismiss();
      final handle = Toast.show(description: 'held');
      handle.pause();
      await settleOut(tester);
      await tester.pump(const Duration(seconds: 10));
      expect(handle.isPaused, isTrue);
      expect(handle.isActive, isTrue);

      handle.resume();
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);
      expect(handle.isActive, isFalse);
    });
  });

  group('background', () {
    void lifecycle(WidgetTester tester, AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);

    for (final pause in [true, false]) {
      toastTest('pauseInBackground: $pause', (tester) async {
        final navigatorKey = await pumpHost(tester);
        Toast.init(navigatorKey: navigatorKey, pauseInBackground: pause);
        addTearDown(() => Toast.init(navigatorKey: navigatorKey));
        final handle = Toast.show(description: 'bg');
        await settleIn(tester);

        lifecycle(tester, AppLifecycleState.inactive);
        lifecycle(tester, AppLifecycleState.hidden);
        await tester.pump(const Duration(seconds: 10));
        lifecycle(tester, AppLifecycleState.inactive);
        lifecycle(tester, AppLifecycleState.resumed);
        await settleOut(tester);
        expect(handle.isActive, pause);

        await tester.pump(const Duration(seconds: 2));
        await settleOut(tester);
        expect(handle.isActive, isFalse);
      });
    }
  });

  group('transitionBuilder', () {
    toastTest('replaces the slide and fade', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'spin',
        duration: Duration.zero,
        transitionBuilder: (_, animation, child) => ScaleTransition(
          key: const Key('mine'),
          scale: animation,
          child: child,
        ),
      );
      await settleIn(tester);

      expect(find.byKey(const Key('mine')), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('spin'),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
    });
  });

  group('alignment', () {
    toastTest('start and end hug the sides', (tester) async {
      await pumpHost(tester);
      Toast.show(description: 'left', alignment: ToastAlignment.start);
      Toast.show(description: 'right', alignment: ToastAlignment.end);
      await settleIn(tester);

      expect(tester.getTopLeft(find.text('left')).dx, lessThan(60));
      expect(tester.getTopRight(find.text('right')).dx, greaterThan(740));
    });
  });

  group('defaults', () {
    toastTest('fill in what a call leaves out, and the call wins', (
      tester,
    ) async {
      final navigatorKey = await pumpHost(tester);
      Toast.init(
        navigatorKey: navigatorKey,
        defaults: const ToastDefaults(
          position: ToastPosition.top,
          style: ToastStyle.info,
          showCloseButton: true,
          offset: 0,
        ),
      );
      Toast.show(description: 'by default');
      Toast.show(
        description: 'explicit',
        position: ToastPosition.bottom,
        showCloseButton: false,
      );
      await settleIn(tester);

      expect(Toast.visibleCount(position: ToastPosition.top), 1);
      expect(Toast.visibleCount(position: ToastPosition.bottom), 1);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(find.byIcon(Icons.info_rounded), findsNWidgets(2));
    });
  });
}
