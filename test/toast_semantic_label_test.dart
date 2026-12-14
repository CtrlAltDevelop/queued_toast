import 'package:flutter_test/flutter_test.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  group('semanticLabel', () {
    toastTest('replaces the default screen reader announcement', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(tester);
      Toast.show(
        title: 'Upload',
        description: '3 of 3',
        semanticLabel: 'All three files uploaded',
      );
      await settleIn(tester);

      expect(find.bySemanticsLabel('All three files uploaded'), findsOneWidget);
      expect(find.bySemanticsLabel('Upload. 3 of 3'), findsNothing);
      semantics.dispose();
    });

    toastTest('defaults to title and description', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpHost(tester);
      Toast.show(title: 'Upload', description: '3 of 3');
      await settleIn(tester);

      expect(find.bySemanticsLabel('Upload. 3 of 3'), findsOneWidget);
      semantics.dispose();
    });
  });
}
