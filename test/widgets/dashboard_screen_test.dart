import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/core/key_value_store.dart';
import 'package:wm_ui/wm_ui.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('shows skeletons while loading, then the dashboard', (tester) async {
    await pumpApp(tester, testDependencies());

    expect(find.byType(SkeletonScope), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing, reason: 'skeletons, not spinners');

    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SkeletonScope), findsNothing);
    expect(find.text('Rudo'), findsOneWidget);
    expect(find.text('Available balance'), findsOneWidget);
    expect(find.text('Verify your identity to unlock your card'), findsOneWidget);
    expect(find.text('Wiremit Visa'), findsOneWidget);
    expect(find.text('Not in wallet'), findsOneWidget);
    expect(find.text('Tariro M.'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });

  // Regression: the nav bar once took the full height and left the tab
  // body 0 px tall. Finders still "found" every widget, so check sizes.
  testWidgets('the tab body fills the screen above the nav bar', (tester) async {
    await pumpApp(tester, testDependencies());
    await tester.pump(const Duration(milliseconds: 400));

    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final body = tester.getSize(find.byType(IndexedStack));
    final nav = tester.getSize(find.byType(WmNavBar));

    expect(nav.height, lessThan(120));
    expect(body.height, greaterThan(screen.height * 0.6));
  });

  testWidgets('error state: retry recovers', (tester) async {
    final repo = FakeDashboardRepository(failTimes: 1);
    await pumpApp(tester, testDependencies(dashboard: repo));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("We couldn't load your account"), findsOneWidget);
    expect(find.text('Rudo'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.byType(SkeletonScope), findsOneWidget, reason: 'retry shows skeletons again');

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("We couldn't load your account"), findsNothing);
    expect(find.text('Rudo'), findsOneWidget);
    expect(repo.calls, 2);
  });

  testWidgets('hiding the balance is remembered', (tester) async {
    final store = MemoryKeyValueStore();
    await pumpApp(tester, testDependencies(store: store));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byTooltip('Hide balance'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('USD ••••••'), findsOneWidget);
    expect(store.getBool(StoreKeys.hideBalance), isTrue);
  });

  testWidgets('works at 200% text on a 360 wide phone without overflow', (tester) async {
    await pumpApp(tester, testDependencies(), size: const Size(360, 740), textScale: 2);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Rudo'), findsOneWidget);
    // Scroll the whole dashboard so every section gets laid out.
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'no RenderFlex overflow');
  });

  testWidgets('dark theme renders the dashboard too', (tester) async {
    final deps = testDependencies();
    await deps.settings.setThemeMode(ThemeMode.dark);
    await pumpApp(tester, deps);
    await tester.pump(const Duration(milliseconds: 400));

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    final context = tester.element(find.byWidget(scaffold));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(find.text('Rudo'), findsOneWidget);
  });
}
