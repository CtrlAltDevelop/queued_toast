import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  group('Toast.promise', () {
    toastTest('shows loading, then the success message', (tester) async {
      await pumpHost(tester);
      final completer = Completer<int>();

      final result = Toast.promise<int>(
        completer.future,
        loading: 'Saving',
        success: (n) => 'Saved $n',
        error: (e) => 'Failed',
      );
      await settleIn(tester);
      expect(find.text('Saving'), findsOneWidget);

      completer.complete(7);
      expect(await result, 7);
      await tester.pump();

      expect(find.text('Saving'), findsNothing);
      expect(find.text('Saved 7'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await settleOut(tester);
      expect(Toast.visibleCount(), 0);
    });

    toastTest('shows the error message and rethrows', (tester) async {
      await pumpHost(tester);
      final completer = Completer<int>();

      final result = Toast.promise<int>(
        completer.future,
        loading: 'Saving',
        success: (n) => 'Saved',
        error: (e) => 'Failed: $e',
      );
      final caught = expectLater(result, throwsA('boom'));
      await settleIn(tester);

      completer.completeError('boom');
      await caught;
      await tester.pump();

      expect(find.text('Failed: boom'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await settleOut(tester);
    });

    toastTest('loading toast stays until the future settles', (tester) async {
      await pumpHost(tester);
      final completer = Completer<void>();
      final result = Toast.promise<void>(
        completer.future,
        loading: 'Working',
        success: (_) => 'Done',
        error: (e) => 'Failed',
      );
      await settleIn(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Working'), findsOneWidget);

      completer.complete();
      await result;
      await tester.pump(const Duration(seconds: 3));
      await settleOut(tester);
    });
  });
}
