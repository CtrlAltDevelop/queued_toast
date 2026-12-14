import 'package:flutter_test/flutter_test.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  group('onShow', () {
    toastTest('runs once when the toast reaches the screen', (tester) async {
      await pumpHost(tester);
      var calls = 0;
      Toast.show(description: 'hi', onShow: () => calls++);
      expect(calls, 0);

      await settleIn(tester);

      expect(calls, 1);
    });

    toastTest('waits while the toast is queued', (tester) async {
      await pumpHost(tester, maxVisible: 1);
      var calls = 0;
      final first = Toast.show(
        description: 'first',
        duration: const Duration(seconds: 1),
      );
      Toast.show(description: 'second', onShow: () => calls++);
      await settleIn(tester);
      expect(calls, 0);

      first.dismiss();
      await settleOut(tester);
      await tester.pump();

      expect(calls, 1);
      Toast.dismissAll();
      await settleOut(tester);
    });

    toastTest('a repeat of a visible message does not fire it again', (
      tester,
    ) async {
      await pumpHost(tester);
      var calls = 0;
      for (var i = 0; i < 3; i++) {
        Toast.show(description: 'same', onShow: () => calls++);
      }
      await settleIn(tester);

      expect(calls, 1);
    });
  });
}
