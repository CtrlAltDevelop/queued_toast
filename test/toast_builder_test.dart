import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  group('builder', () {
    toastTest('renders custom content in place of the default card', (
      tester,
    ) async {
      await pumpHost(tester);
      Toast.show(
        description: 'plain text',
        builder: (context, handle) => const Text('custom body'),
      );
      await settleIn(tester);

      expect(find.text('custom body'), findsOneWidget);
      expect(find.text('plain text'), findsNothing);
    });

    toastTest('hands the builder a handle that dismisses the toast', (
      tester,
    ) async {
      await pumpHost(tester);
      final handle = Toast.show(
        description: 'x',
        duration: Duration.zero,
        builder: (context, h) =>
            TextButton(onPressed: h.dismiss, child: const Text('close me')),
      );
      await settleIn(tester);

      await tester.tap(find.text('close me'));
      await settleOut(tester);

      expect(handle.isActive, isFalse);
      expect(find.text('close me'), findsNothing);
    });

    toastTest('still times out like any other toast', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(
        description: 'x',
        duration: const Duration(seconds: 1),
        builder: (context, h) => const Text('custom body'),
      );
      await settleIn(tester);
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);

      expect(handle.isActive, isFalse);
    });
  });
}
