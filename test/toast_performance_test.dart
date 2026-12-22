import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

import 'test_harness.dart';

void main() {
  toastTest('a stack change does not rebuild the other toasts', (tester) async {
    await pumpHost(tester);
    var builds = 0;
    Toast.show(
      description: 'counted',
      duration: Duration.zero,
      builder: (_, _) {
        builds++;
        return const Text('counted');
      },
    );
    await settleIn(tester);
    final before = builds;

    final other = Toast.show(description: 'other');
    await settleIn(tester);
    other.update(description: 'changed');
    await tester.pump();
    other.dismiss();
    await settleOut(tester);

    expect(builds, before);
    expect(find.text('counted'), findsOneWidget);
  });

  toastTest('a new theme still reaches toasts already on screen', (
    tester,
  ) async {
    await pumpHost(tester);
    Toast.show(description: 'themed', duration: Duration.zero);
    await settleIn(tester);

    Toast.theme = const ToastTheme(descriptionFontSize: 30);
    Toast.show(description: 'another');
    await settleIn(tester);

    expect(tester.widget<Text>(find.text('themed')).style?.fontSize, 30);
  });

  toastTest('stacked blurs share one backdrop group', (tester) async {
    await pumpHost(tester);
    Toast.show(description: 'one');
    Toast.show(description: 'two');
    await settleIn(tester);

    expect(find.byType(BackdropGroup), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNWidgets(2));
  });
}
