import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  group('initialisation', () {
    test('show throws before init', () {
      expect(() => Toast.show(description: 'nope'), throwsException);
    });

    toastTest('a toast raised before the navigator mounts still shows', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      Toast.init(navigatorKey: navigatorKey);

      // No navigator yet, so the first attempt has nowhere to go.
      Toast.show(description: 'early');
      await tester.pumpWidget(hostApp(navigatorKey: navigatorKey));
      await settleIn(tester);

      expect(find.text('early'), findsOneWidget);
    });

    toastTest('re-initialising with a new key clears the old stack', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(description: 'from the old navigator');
      await settleIn(tester);
      expect(find.text('from the old navigator'), findsOneWidget);

      await pumpHost(tester);
      await tester.pump();
      expect(find.text('from the old navigator'), findsNothing);

      Toast.show(description: 'from the new navigator');
      await settleIn(tester);
      expect(find.text('from the new navigator'), findsOneWidget);
    });

    toastTest('tearing the navigator down while a toast is up is safe', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(description: 'still up', duration: Duration.zero);
      await settleIn(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('rendering', () {
    toastTest('shows the title and description', (tester) async {
      await pumpHost(tester);
      Toast.show(title: 'Order filled', description: '0.5 BTC');
      await settleIn(tester);

      expect(find.text('Order filled'), findsOneWidget);
      expect(find.text('0.5 BTC'), findsOneWidget);
    });

    toastTest('a style brings its default icon, minimal brings none', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(description: 'saved', style: ToastStyle.success);
      await settleIn(tester);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      Toast.dismissAll();
      await settleOut(tester);

      Toast.show(description: 'plain', style: ToastStyle.minimal);
      await settleIn(tester);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    });

    toastTest('a per-call icon replaces the style default', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'launched',
        style: ToastStyle.success,
        icon: const Icon(Icons.rocket_launch),
      );
      await settleIn(tester);

      expect(find.byIcon(Icons.rocket_launch), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    });

    toastTest('maxLines ellipsizes a long description', (tester) async {
      await pumpHost(tester);
      Toast.show(description: 'word ' * 200, maxLines: 2);
      await settleIn(tester);

      final text = tester.widget<Text>(find.textContaining('word'));
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    toastTest('the card honours maxWidth', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'word ' * 40,
        maxWidth: 200,
        duration: Duration.zero,
      );
      await settleIn(tester);

      final card = tester.getSize(
        find
            .ancestor(
              of: find.textContaining('word'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(card.width, lessThanOrEqualTo(200));
      expect(card.height, greaterThan(40), reason: 'the text wrapped');
    });

    toastTest('the message is announced as one live region', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpHost(tester);
      Toast.show(
        title: 'Saved',
        description: 'All changes stored.',
        duration: Duration.zero,
      );
      await settleIn(tester);

      expect(
        find.bySemanticsLabel('Saved. All changes stored.'),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('theming', () {
    toastTest('background colour follows the ambient brightness', (
      tester,
    ) async {
      Color cardColor() {
        final container = tester.widget<Container>(
          find.ancestor(
            of: find.text('themed'),
            matching: find.byType(Container),
          ),
        );
        return ((container.decoration! as BoxDecoration).color)!;
      }

      await pumpHost(tester, theme: ThemeData.light());
      Toast.show(description: 'themed', style: ToastStyle.error);
      await settleIn(tester);
      final light = cardColor();

      Toast.reset();
      await pumpHost(tester, theme: ThemeData.dark());
      Toast.show(description: 'themed', style: ToastStyle.error);
      await settleIn(tester);

      expect(cardColor(), isNot(light));
    });

    toastTest('a custom theme reaches the card', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      Toast.init(
        navigatorKey: navigatorKey,
        theme: const ToastTheme(
          lightBackgroundColors: {ToastStyle.info: Color(0xFF00FF00)},
          backgroundOpacity: 1,
          borderWidth: 0,
          blurSigma: 0,
        ),
      );
      await tester.pumpWidget(
        hostApp(navigatorKey: navigatorKey, theme: ThemeData.light()),
      );

      Toast.show(description: 'custom', style: ToastStyle.info);
      await settleIn(tester);

      final container = tester.widget<Container>(
        find.ancestor(
          of: find.text('custom'),
          matching: find.byType(Container),
        ),
      );
      expect(
        (container.decoration! as BoxDecoration).color,
        const Color(0xFF00FF00),
      );
      expect((container.decoration! as BoxDecoration).border, isNull);
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });

  group('queueing', () {
    toastTest('only maxVisible show at once, the rest wait', (tester) async {
      await pumpHost(tester);
      for (var i = 1; i <= 8; i++) {
        Toast.show(description: 'queued #$i', duration: Duration.zero);
      }
      await settleIn(tester);

      expect(find.textContaining('queued #'), findsNWidgets(5));
      expect(Toast.visibleCount(), 5);
      expect(Toast.queuedCount(), 3);
    });

    toastTest('maxVisible is configurable', (tester) async {
      await pumpHost(tester, maxVisible: 2);
      for (var i = 1; i <= 4; i++) {
        Toast.show(description: 'queued #$i', duration: Duration.zero);
      }
      await settleIn(tester);

      expect(find.textContaining('queued #'), findsNWidgets(2));
      expect(Toast.queuedCount(), 2);
    });

    toastTest('a freed slot is handed to the next queued toast', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(
        description: 'first',
        duration: const Duration(milliseconds: 500),
      );
      Toast.show(
        description: 'second',
        duration: const Duration(milliseconds: 500),
      );
      await settleIn(tester);

      expect(find.text('first'), findsOneWidget);
      expect(find.text('second'), findsNothing);

      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
    });

    toastTest('each position keeps its own queue', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(
        description: 'up top',
        position: ToastPosition.top,
        duration: Duration.zero,
      );
      Toast.show(
        description: 'down below',
        position: ToastPosition.bottom,
        duration: Duration.zero,
      );
      await settleIn(tester);

      expect(find.text('up top'), findsOneWidget);
      expect(find.text('down below'), findsOneWidget);
      expect(Toast.visibleCount(position: ToastPosition.top), 1);
      expect(Toast.visibleCount(position: ToastPosition.bottom), 1);
      expect(
        tester.getCenter(find.text('up top')).dy,
        lessThan(tester.getCenter(find.text('down below')).dy),
      );
    });

    toastTest('offset moves the stack away from its edge', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'pinned',
        position: ToastPosition.bottom,
        offset: 0,
        duration: Duration.zero,
      );
      await settleIn(tester);
      final near = tester.getCenter(find.text('pinned')).dy;

      Toast.reset();
      await tester.pump();
      Toast.show(
        description: 'pinned',
        position: ToastPosition.bottom,
        offset: 200,
        duration: Duration.zero,
      );
      await settleIn(tester);

      expect(tester.getCenter(find.text('pinned')).dy, lessThan(near - 190));
    });
  });

  group('de-duplication', () {
    toastTest('an identical toast is shown once', (tester) async {
      await pumpHost(tester);
      final first = Toast.show(
        description: 'sent twice',
        duration: Duration.zero,
      );
      final second = Toast.show(
        description: 'sent twice',
        duration: Duration.zero,
      );
      await settleIn(tester);

      expect(find.text('sent twice'), findsOneWidget);
      expect(second, first);
      expect(Toast.visibleCount(), 1);
    });

    toastTest('a toast that is leaving does not swallow a fresh one', (
      tester,
    ) async {
      await pumpHost(tester);
      final first = Toast.show(description: 'again', duration: Duration.zero);
      await settleIn(tester);

      first.dismiss();
      final second = Toast.show(description: 'again', duration: Duration.zero);
      await settleOut(tester);
      await settleIn(tester);

      expect(second, isNot(first));
      expect(second.isActive, isTrue);
      expect(find.text('again'), findsOneWidget);
    });

    toastTest('a duplicate of a queued toast is dropped too', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(description: 'first', duration: Duration.zero);
      Toast.show(description: 'waiting', duration: Duration.zero);
      Toast.show(description: 'waiting', duration: Duration.zero);
      await settleIn(tester);

      expect(Toast.queuedCount(), 1);
    });

    toastTest('the same text at another position is not a duplicate', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(
        description: 'both',
        position: ToastPosition.top,
        duration: Duration.zero,
      );
      Toast.show(
        description: 'both',
        position: ToastPosition.bottom,
        duration: Duration.zero,
      );
      await settleIn(tester);

      expect(find.text('both'), findsNWidgets(2));
    });
  });

  group('dismissal', () {
    toastTest('a toast leaves once its duration elapses', (tester) async {
      await pumpHost(tester);
      Toast.show(description: 'brief', duration: const Duration(seconds: 1));
      await settleIn(tester);
      expect(find.text('brief'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('brief'), findsNothing);
      expect(Toast.visibleCount(), 0);
    });

    toastTest('Duration.zero keeps a toast up until it is dismissed', (
      tester,
    ) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'sticky', duration: Duration.zero);
      await settleIn(tester);

      await tester.pump(const Duration(seconds: 30));
      expect(find.text('sticky'), findsOneWidget);
      expect(handle.isActive, isTrue);

      handle.dismiss();
      await settleOut(tester);

      expect(find.text('sticky'), findsNothing);
      expect(handle.isActive, isFalse);
    });

    toastTest('restartOnDuplicate keeps a repeated toast up', (tester) async {
      await pumpHost(tester);
      Toast.show(description: 'again', restartOnDuplicate: true);
      await settleIn(tester);

      await tester.pump(const Duration(milliseconds: 1500));
      Toast.show(description: 'again', restartOnDuplicate: true);
      await tester.pump(const Duration(milliseconds: 1500));

      // 3s in: past the original 2s, but the timer was restarted at 1.5s.
      expect(find.text('again'), findsOneWidget);
      expect(Toast.visibleCount(), 1);
    });

    toastTest('dismissing twice is harmless', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'sticky', duration: Duration.zero);
      await settleIn(tester);

      handle.dismiss();
      handle.dismiss();
      await settleOut(tester);

      expect(find.text('sticky'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    toastTest('dismissing a queued toast drops it before it shows', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(description: 'first', duration: Duration.zero);
      final queued = Toast.show(description: 'never', duration: Duration.zero);
      await settleIn(tester);

      expect(queued.isActive, isTrue);
      queued.dismiss();
      await tester.pump();

      expect(queued.isActive, isFalse);
      expect(Toast.queuedCount(), 0);
      expect(find.text('never'), findsNothing);
    });

    toastTest('dismissAll clears the visible toasts and the queue', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 2);
      var dismissed = 0;
      for (var i = 1; i <= 5; i++) {
        Toast.show(
          description: 'toast #$i',
          duration: Duration.zero,
          onDismissed: () => dismissed++,
        );
      }
      await settleIn(tester);

      Toast.dismissAll();
      await settleOut(tester);

      expect(find.textContaining('toast #'), findsNothing);
      expect(Toast.visibleCount(), 0);
      expect(Toast.queuedCount(), 0);
      expect(dismissed, 5);
    });

    toastTest('dismissAll can spare the other positions', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'top one',
        position: ToastPosition.top,
        duration: Duration.zero,
      );
      Toast.show(
        description: 'bottom one',
        position: ToastPosition.bottom,
        duration: Duration.zero,
      );
      await settleIn(tester);

      Toast.dismissAll(position: ToastPosition.bottom);
      await settleOut(tester);

      expect(find.text('top one'), findsOneWidget);
      expect(find.text('bottom one'), findsNothing);
    });

    toastTest('reset removes everything without animating', (tester) async {
      await pumpHost(tester);
      Toast.show(description: 'gone', duration: Duration.zero);
      await settleIn(tester);

      Toast.reset();
      await tester.pump();

      expect(find.text('gone'), findsNothing);
      expect(Toast.visibleCount(), 0);
    });

    toastTest('dismissing a queued toast twice reports it once', (
      tester,
    ) async {
      await pumpHost(tester, maxVisible: 1);
      var dismissed = 0;
      Toast.show(description: 'front', duration: Duration.zero);
      final queued = Toast.show(
        description: 'queued',
        duration: Duration.zero,
        onDismissed: () => dismissed++,
      );

      queued.dismiss();
      queued.dismiss();

      expect(dismissed, 1);
    });

    toastTest('onDismissed runs once the toast has left', (tester) async {
      await pumpHost(tester);
      var dismissed = 0;
      Toast.show(
        description: 'watched',
        duration: const Duration(seconds: 1),
        onDismissed: () => dismissed++,
      );
      await settleIn(tester);
      expect(dismissed, 0);

      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 400));

      expect(dismissed, 1);
    });
  });

  group('interaction', () {
    toastTest('a plain toast lets a tap through to the screen below', (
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
      Toast.show(
        description: 'tap through me',
        offset: 0,
        duration: Duration.zero,
      );
      await settleIn(tester);

      await tester.tapAt(tester.getCenter(find.text('tap through me')));
      await tester.pump();

      expect(taps, 1);
      expect(find.text('tap through me'), findsOneWidget);
    });

    toastTest('onTap fires and dismissOnTap closes the toast', (tester) async {
      var taps = 0;
      var below = 0;
      await pumpHost(
        tester,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => below++,
          child: const SizedBox.expand(),
        ),
      );
      Toast.show(
        description: 'tap me',
        offset: 0,
        duration: Duration.zero,
        dismissOnTap: true,
        onTap: () => taps++,
      );
      await settleIn(tester);

      await tester.tapAt(tester.getCenter(find.text('tap me')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(taps, 1);
      expect(below, 0, reason: 'an interactive toast absorbs the tap');
      expect(find.text('tap me'), findsNothing);
    });

    toastTest('the action button runs its callback and dismisses', (
      tester,
    ) async {
      await pumpHost(tester);
      var undone = 0;
      Toast.show(
        description: 'Message deleted',
        duration: Duration.zero,
        offset: 0,
        actionLabel: 'Undo',
        onAction: () => undone++,
      );
      await settleIn(tester);

      await tester.tap(find.widgetWithText(TextButton, 'Undo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(undone, 1);
      expect(find.text('Message deleted'), findsNothing);
    });

    toastTest('a swipe dismisses when dismissOnSwipe is on', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'swipe me',
        duration: Duration.zero,
        offset: 0,
        dismissOnSwipe: true,
      );
      await settleIn(tester);

      await tester.fling(find.text('swipe me'), const Offset(500, 0), 1500);
      await tester.pumpAndSettle();

      expect(find.text('swipe me'), findsNothing);
      expect(Toast.visibleCount(), 0);
    });
  });

  group('raised mid-build', () {
    toastTest('a toast raised from initState shows once the frame ends', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      Toast.init(navigatorKey: navigatorKey);
      await tester.pumpWidget(
        hostApp(navigatorKey: navigatorKey, body: const _RaisesInInitState()),
      );
      await settleIn(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('from initState'), findsOneWidget);
    });
  });

  group('closed', () {
    toastTest('completes when the toast times out', (tester) async {
      await pumpHost(tester);
      var closed = false;
      Toast.show(
        description: 'timed',
        duration: const Duration(milliseconds: 500),
      ).closed.then((_) => closed = true);
      await settleIn(tester);
      expect(closed, isFalse);

      await tester.pump(const Duration(milliseconds: 600));
      await settleOut(tester);
      expect(closed, isTrue);
    });

    toastTest('completes for a queued toast that is dropped', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(description: 'first', duration: Duration.zero);
      var closed = false;
      final queued = Toast.show(description: 'second', duration: Duration.zero);
      queued.closed.then((_) => closed = true);

      queued.dismiss();
      await tester.pump();

      expect(closed, isTrue);
    });

    toastTest('completes on reset', (tester) async {
      await pumpHost(tester);
      var closed = false;
      Toast.show(
        description: 'torn down',
        duration: Duration.zero,
      ).closed.then((_) => closed = true);
      await settleIn(tester);

      Toast.reset();
      await tester.pump();

      expect(closed, isTrue);
    });
  });

  group('keyboard', () {
    toastTest('a bottom toast rides above the keyboard', (tester) async {
      await pumpHost(tester);
      Toast.show(description: 'low', offset: 0, duration: Duration.zero);
      await settleIn(tester);
      final resting = tester.getBottomLeft(find.text('low')).dy;

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();

      expect(
        tester.getBottomLeft(find.text('low')).dy,
        closeTo(resting - 300 / tester.view.devicePixelRatio, 0.01),
      );
    });
  });

  group('hover', () {
    toastTest('a mouse resting on a toast holds its timer', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'hold me',
        duration: const Duration(seconds: 1),
        offset: 0,
        dismissOnTap: true,
      );
      await settleIn(tester);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('hold me')));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('hold me'), findsOneWidget);

      await mouse.moveTo(const Offset(1, 1));
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);
      expect(find.text('hold me'), findsNothing);
    });

    toastTest('pauseOnHover: false lets the timer run', (tester) async {
      await pumpHost(tester);
      Toast.show(
        description: 'no hold',
        duration: const Duration(seconds: 1),
        offset: 0,
        dismissOnTap: true,
        pauseOnHover: false,
      );
      await settleIn(tester);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('no hold')));
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);

      expect(find.text('no hold'), findsNothing);
    });
  });

  group('reduced motion', () {
    toastTest('no slide or fade when the platform disables animations', (
      tester,
    ) async {
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await pumpHost(tester);
      Toast.show(description: 'instant', duration: Duration.zero);
      await tester.pump();

      expect(find.text('instant'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('instant'),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );
      expect(
        find.ancestor(
          of: find.text('instant'),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
    });
  });
}

class _RaisesInInitState extends StatefulWidget {
  const _RaisesInInitState();

  @override
  State<_RaisesInInitState> createState() => _RaisesInInitStateState();
}

class _RaisesInInitStateState extends State<_RaisesInInitState> {
  @override
  void initState() {
    super.initState();
    Toast.show(description: 'from initState', duration: Duration.zero);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
