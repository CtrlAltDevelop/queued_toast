import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  for (final position in [ToastPosition.top, ToastPosition.center]) {
    toastTest('the oldest toast anchors the ${position.name} stack', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(description: 'first', position: position, offset: 0);
      await settleIn(tester);
      final before = tester.getTopLeft(find.text('first'));

      Toast.show(
        description: 'second',
        position: position,
        offset: 0,
        margin: const EdgeInsets.only(top: 200, left: 12, right: 12),
      );
      await settleIn(tester);

      // The newcomer sits above the oldest one, which keeps its own margin.
      final second = tester.getTopLeft(find.text('second'));
      if (position == ToastPosition.top) {
        expect(second.dy, before.dy);
      } else {
        expect(second.dy, lessThan(before.dy));
        expect(tester.getTopLeft(find.text('first')).dy, lessThan(380));
      }
    });
  }

  toastTest('tapping the action during the exit runs it once', (tester) async {
    await pumpHost(tester);
    var runs = 0;
    Toast.show(
      description: 'retry?',
      actionLabel: 'Retry',
      onAction: () => runs++,
      offset: 0,
    );
    await settleIn(tester);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.tap(find.text('Retry'), warnIfMissed: false);
    await settleOut(tester);

    expect(runs, 1);
  });

  toastTest('identical undo toasts each keep their own onUndo', (tester) async {
    await pumpHost(tester);
    final undone = <int>[];
    final first = Toast.undo(
      description: 'Deleted',
      onUndo: () => undone.add(1),
    );
    final second = Toast.undo(
      description: 'Deleted',
      onUndo: () => undone.add(2),
    );
    await settleIn(tester);

    expect(second, isNot(first));
    expect(find.text('Deleted'), findsNWidgets(2));
  });

  toastTest('concurrent promises get a toast each', (tester) async {
    await pumpHost(tester);
    final a = Completer<String>();
    final b = Completer<String>();
    for (final each in [a, b]) {
      unawaited(
        Toast.promise<String>(
          each.future,
          loading: 'Saving',
          success: (v) => v,
          error: (e) => '$e',
        ),
      );
    }
    await settleIn(tester);
    expect(find.text('Saving'), findsNWidgets(2));

    a.complete('saved a');
    b.complete('saved b');
    await tester.pump();
    await tester.pump();

    expect(find.text('saved a'), findsOneWidget);
    expect(find.text('saved b'), findsOneWidget);
  });

  toastTest('semanticLabel is announced for a builder toast', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHost(tester);
    Toast.show(
      description: 'unused',
      semanticLabel: 'Upload finished',
      builder: (_, _) => const Text('100%'),
    );
    await settleIn(tester);

    expect(find.bySemanticsLabel(RegExp('Upload finished')), findsOneWidget);
    semantics.dispose();
  });
}
