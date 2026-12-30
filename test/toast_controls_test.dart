import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

const _second = Duration(seconds: 1);

void main() {
  toastTest('events report added, shown and closed with the reason', (
    tester,
  ) async {
    await pumpHost(tester);
    final events = <ToastEvent>[];
    final subscription = Toast.events.listen(events.add);
    addTearDown(subscription.cancel);

    final handle = Toast.show(title: 'T', description: 'd', group: 'g');
    await settleIn(tester);
    handle.dismiss();
    await settleOut(tester);

    expect(events.map((e) => e.type), ToastEventType.values);
    expect(events.last.reason, ToastDismissReason.dismissed);
    expect(events.last.handle, handle);
    expect((events.last.title, events.last.group), ('T', 'g'));
  });

  toastTest('pauseAll holds old and new timers until resumeAll', (
    tester,
  ) async {
    await pumpHost(tester);
    final before = Toast.show(description: 'a', duration: _second);
    await settleIn(tester);
    Toast.pauseAll();
    final after = Toast.show(description: 'b', duration: _second);
    await tester.pump(const Duration(seconds: 5));

    expect(Toast.isPaused, isTrue);
    expect(before.isActive && after.isActive, isTrue);

    Toast.resumeAll();
    await tester.pump(_second);
    await settleOut(tester);
    expect(before.isActive || after.isActive, isFalse);
  });

  toastTest('holdQueue keeps toasts off screen until releaseQueue', (
    tester,
  ) async {
    await pumpHost(tester);
    Toast.holdQueue();
    Toast.show(description: 'later');
    await settleIn(tester);

    expect(Toast.isQueueHeld, isTrue);
    expect((Toast.visibleCount(), Toast.queuedCount()), (0, 1));

    Toast.releaseQueue();
    await settleIn(tester);
    expect(find.text('later'), findsOneWidget);
  });

  toastTest('setMaxVisible overrides one position only', (tester) async {
    addTearDown(() => Toast.setMaxVisible(ToastPosition.top, null));
    await pumpHost(tester);
    Toast.setMaxVisible(ToastPosition.top, 1);
    for (final description in ['a', 'b']) {
      Toast.show(description: description, position: ToastPosition.top);
      Toast.show(description: description);
    }

    expect(Toast.visibleCount(position: ToastPosition.top), 1);
    expect(Toast.visibleCount(position: ToastPosition.bottom), 2);

    Toast.setMaxVisible(ToastPosition.top, 2);
    expect(Toast.visibleCount(position: ToastPosition.top), 2);
    expect(Toast.maxVisibleAt(ToastPosition.bottom), Toast.maxVisible);
  });

  toastTest('find returns the live toast with that key', (tester) async {
    await pumpHost(tester);
    expect(Toast.find('upload'), isNull);
    final handle = Toast.show(description: 'a', dedupeKey: 'upload');

    expect(Toast.find('upload'), handle);
    handle.dismiss();
    expect(Toast.find('upload'), isNull);
    await settleOut(tester);
  });

  toastTest('dismissNewest takes toasts from the latest back', (tester) async {
    await pumpHost(tester);
    final first = Toast.show(description: 'a');
    final second = Toast.show(description: 'b', position: ToastPosition.top);
    await settleIn(tester);

    expect(Toast.dismissNewest(), isTrue);
    await settleOut(tester);
    expect((first.isActive, second.isActive), (true, false));
    expect(Toast.dismissNewest(position: ToastPosition.top), isFalse);
  });

  test('readingDuration grows with the text, within bounds', () {
    expect(Toast.readingDuration('Saved'), const Duration(seconds: 2));
    expect(
      Toast.readingDuration('one two three four five six seven eight'),
      const Duration(milliseconds: 3900),
    );
    expect(Toast.readingDuration('word ' * 200), const Duration(seconds: 10));
    expect(Toast.readingDuration('字' * 50), const Duration(milliseconds: 4500));
  });

  toastTest('actions add buttons that dismiss unless told not to', (
    tester,
  ) async {
    await pumpHost(tester);
    final pressed = <String>[];
    final handle = Toast.show(
      description: 'Call',
      duration: Duration.zero,
      actionLabel: 'Answer',
      onAction: () => pressed.add('answer'),
      actions: [
        ToastAction(
          label: 'Mute',
          onPressed: () => pressed.add('mute'),
          dismisses: false,
        ),
        ToastAction(label: 'Decline', onPressed: () => pressed.add('decline')),
      ],
    );
    await settleIn(tester);

    await tester.tap(find.text('Mute'));
    await tester.pump();
    expect(handle.isActive, isTrue);
    await tester.tap(find.text('Decline'));
    await settleOut(tester);

    expect(pressed, ['mute', 'decline']);
    expect(await handle.dismissReason, ToastDismissReason.action);
  });

  toastTest('copyOnLongPress copies the current text', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpHost(tester);
    final handle = Toast.show(
      title: 'Error',
      description: 'old',
      copyOnLongPress: true,
      duration: Duration.zero,
    );
    await settleIn(tester);
    handle.update(description: 'code 42');
    await tester.pump();

    await tester.longPress(find.text('code 42'));

    expect(copied, 'Error\ncode 42');
  });

  toastTest('delay keeps a toast back, and dismissing cancels it', (
    tester,
  ) async {
    await pumpHost(tester);
    var dismissed = 0;
    final fast = Toast.show(
      description: 'fast',
      delay: _second,
      onDismissed: () => dismissed++,
    );
    final slow = Toast.show(description: 'slow', delay: _second);
    expect((fast.isActive, Toast.visibleCount()), (true, 0));
    expect(Toast.show(description: 'slow'), slow);

    fast.dismiss();
    await tester.pump(_second);
    await settleIn(tester);

    expect(dismissed, 1);
    expect(find.text('fast'), findsNothing);
    expect(find.text('slow'), findsOneWidget);
  });

  toastTest('dismissAll and reset drop delayed toasts', (tester) async {
    await pumpHost(tester);
    final a = Toast.show(description: 'a', delay: _second);
    Toast.dismissAll();
    final b = Toast.show(description: 'b', delay: _second);
    Toast.reset();

    await tester.pump(const Duration(seconds: 2));
    expect((a.isActive, b.isActive, Toast.visibleCount()), (false, false, 0));
  });

  toastTest('replaceGroup dismisses the rest of the group', (tester) async {
    await pumpHost(tester);
    final old = Toast.show(description: 'Offline', group: 'net');
    final other = Toast.show(description: 'Saved');
    await settleIn(tester);

    final fresh = Toast.show(
      description: 'Online',
      group: 'net',
      replaceGroup: true,
    );
    await settleOut(tester);

    expect((old.isActive, other.isActive, fresh.isActive), (false, true, true));
  });

  toastTest('dedupeWindow drops repeats until it has passed', (tester) async {
    await pumpHost(tester);
    ToastHandle raise() => Toast.show(
      description: 'No connection',
      dedupeWindow: const Duration(seconds: 10),
    );
    final first = raise();
    await settleIn(tester);
    first.dismiss();
    await settleOut(tester);

    final repeat = raise();
    expect(repeat.isActive, isFalse);
    expect(await repeat.dismissReason, ToastDismissReason.dismissed);

    await tester.pump(const Duration(seconds: 11));
    expect(raise().isActive, isTrue);
  });

  toastTest('replaceGroup applies to a merged or dropped repeat too', (
    tester,
  ) async {
    await pumpHost(tester);
    ToastHandle online() => Toast.show(
      description: 'Online',
      group: 'net',
      replaceGroup: true,
      dedupeWindow: const Duration(seconds: 10),
    );
    final first = online();
    final stale = Toast.show(description: 'Offline', group: 'net');
    await settleIn(tester);

    expect(online(), first);
    await settleOut(tester);
    expect((first.isActive, stale.isActive), (true, false));

    first.dismiss();
    final staleAgain = Toast.show(description: 'Offline', group: 'net');
    await settleOut(tester);
    expect(online().isActive, isFalse);
    await settleOut(tester);
    expect(staleAgain.isActive, isFalse);
  });

  toastTest('dedupeWindow ignores a toast nobody saw', (tester) async {
    await pumpHost(tester);
    ToastHandle raise() => Toast.show(
      description: 'Loading',
      delay: _second,
      dedupeWindow: const Duration(seconds: 10),
    );
    raise().dismiss();

    final again = raise();
    expect(again.isActive, isTrue);
    again.dismiss();
  });

  toastTest('resumeRemaining continues the timer after a pause', (
    tester,
  ) async {
    await pumpHost(tester);
    final handle = Toast.show(
      description: 'a',
      duration: const Duration(seconds: 3),
      resumeRemaining: true,
      showProgress: true,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    handle.pause();
    await tester.pump(const Duration(seconds: 10));
    handle.resume();

    await tester.pump(const Duration(milliseconds: 900));
    expect(handle.isActive, isTrue);
    await tester.pump(const Duration(milliseconds: 200));
    await settleOut(tester);
    expect(handle.isActive, isFalse);
  });

  toastTest('setProgress drives the bar, clamped, without rebuilding', (
    tester,
  ) async {
    await pumpHost(tester);
    var builds = 0;
    final handle = Toast.show(
      description: 'Uploading',
      duration: Duration.zero,
      builder: (_, _) {
        builds++;
        return const Text('Uploading');
      },
    );
    await settleIn(tester);
    final before = builds;
    final bar = find.byType(LinearProgressIndicator);
    expect(bar, findsNothing);

    handle.setProgress(0.4);
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(bar).value, 0.4);
    handle.setProgress(7);
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(bar).value, 1);
    handle.setProgress(null);
    await tester.pump();
    expect(bar, findsNothing);
    expect(builds, before);

    handle.dismiss();
    await settleOut(tester);
    handle.setProgress(0.5);
  });
}
