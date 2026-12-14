import 'package:flutter_test/flutter_test.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  group('ToastHandle.update', () {
    toastTest('replaces the text of a visible toast', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'before', duration: Duration.zero);
      await settleIn(tester);

      handle.update(description: 'after');
      await tester.pump();

      expect(find.text('before'), findsNothing);
      expect(find.text('after'), findsOneWidget);
      expect(Toast.visibleCount(), 1);
    });

    toastTest('restarts the timer with the new duration', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'wait', duration: Duration.zero);
      await settleIn(tester);

      handle.update(description: 'done', duration: const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      await settleOut(tester);

      expect(handle.isActive, isFalse);
    });

    toastTest('updates a queued toast before it is shown', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      Toast.show(description: 'first', duration: Duration.zero);
      final queued = Toast.show(description: 'queued', duration: Duration.zero);
      await settleIn(tester);

      queued.update(description: 'queued v2');
      expect(queued.isActive, isTrue);
      expect(Toast.queuedCount(), 1);
    });

    toastTest('is a no-op once the toast is gone', (tester) async {
      await pumpHost(tester);
      final handle = Toast.show(description: 'x');
      await settleIn(tester);
      handle.dismiss();
      await settleOut(tester);

      handle.update(description: 'late');
      await tester.pump();

      expect(find.text('late'), findsNothing);
    });
  });
}
