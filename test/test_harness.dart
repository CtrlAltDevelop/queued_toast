import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:queued_toast/queued_toast.dart';

/// Builds a host app whose navigator hosts the toasts.
Widget hostApp({
  required GlobalKey<NavigatorState> navigatorKey,
  Widget? body,
  ThemeData? theme,
}) {
  return MaterialApp(
    navigatorKey: navigatorKey,
    theme: theme,
    home: Scaffold(body: body ?? const SizedBox.expand()),
  );
}

/// A [testWidgets] that always leaves the queues empty.
///
/// The teardown has to run inside the test body: `addTearDown` fires after
/// flutter_test has already asserted that no timer is still pending, so a
/// toast left mid-flight would fail the test it belongs to.
void toastTest(String description, WidgetTesterCallback body) {
  testWidgets(description, (tester) async {
    Toast.navigatorKey = null;
    Toast.theme = const ToastTheme();
    Toast.maxVisible = Toast.defaultMaxVisible;
    Toast.defaults = const ToastDefaults();
    try {
      await body(tester);
    } finally {
      Toast.reset();
      await tester.pump();
    }
  });
}

/// Pumps a host app and initialises [Toast] against it.
Future<GlobalKey<NavigatorState>> pumpHost(
  WidgetTester tester, {
  Widget? body,
  ThemeData? theme,
  int maxVisible = Toast.defaultMaxVisible,
}) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  Toast.init(navigatorKey: navigatorKey, maxVisible: maxVisible);
  await tester.pumpWidget(
    hostApp(navigatorKey: navigatorKey, body: body, theme: theme),
  );
  return navigatorKey;
}

/// Pumps past the enter animation so a freshly raised toast is laid out.
Future<void> settleIn(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Pumps past the leave animation of a toast that was just dismissed.
///
/// The bare pump matters: a reverse animation only starts ticking on the frame
/// after it is asked to, so advancing the clock in one go would step over it.
Future<void> settleOut(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}
