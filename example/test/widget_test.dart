import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';
import 'package:queued_toast_example/main.dart';

/// Runs the toast timers out so no timer is left pending at the end of a test.
Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUp(() => Toast.init(navigatorKey: navigatorKey));

  testWidgets('tapping a style button shows that toast', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'success'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('success'), findsNWidgets(2)); // the button and the toast
    expect(find.textContaining('A ToastStyle.success toast'), findsOneWidget);

    await drain(tester);
  });

  testWidgets('only five of eight queued toasts are on screen', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();

    await tester.tap(find.text('Queue eight toasts'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('Queued #'), findsNWidgets(5));

    await drain(tester);
  });

  testWidgets('an identical toast is not shown twice', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();

    await tester.tap(find.text('Show a duplicate'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Sent twice, shown once.'), findsOneWidget);

    await drain(tester);
  });
}
