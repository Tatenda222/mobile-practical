import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wm_ui/wm_ui.dart';

Widget _host(Widget child, {double textScale = 1}) => MaterialApp(
  theme: buildWmTheme(Brightness.light),
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(
      body: Center(child: SizedBox(width: 320, child: child)),
    ),
  ),
);

void main() {
  testWidgets('primary button is at least 52 high and calls back', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(WmButton(label: 'Go', onPressed: () => taps++)));
    expect(tester.getSize(find.byType(WmButton)).height, greaterThanOrEqualTo(WmSize.button));
    await tester.tap(find.text('Go'));
    expect(taps, 1);
  });

  testWidgets('disabled button ignores taps', (tester) async {
    await tester.pumpWidget(_host(const WmButton(label: 'Go', onPressed: null)));
    await tester.tap(find.text('Go'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('text button still has a 48 high target', (tester) async {
    await tester.pumpWidget(_host(WmButton.text(label: 'Cancel', onPressed: () {})));
    expect(tester.getSize(find.byType(WmButton)).height, greaterThanOrEqualTo(WmSize.touchTarget));
  });

  testWidgets('amount display: digits share one width (tabular)', (tester) async {
    await tester.pumpWidget(
      _host(
        const Column(
          children: [
            AmountDisplay(key: Key('a'), currency: 'USD', formatted: '1,111.11'),
            AmountDisplay(key: Key('b'), currency: 'USD', formatted: '8,888.88'),
          ],
        ),
      ),
    );
    final a = tester.getSize(find.byKey(const Key('a')));
    final b = tester.getSize(find.byKey(const Key('b')));
    expect(a.width, closeTo(b.width, 0.01));
  });

  testWidgets('amount display hidden says so to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const AmountDisplay(currency: 'USD', formatted: '1,240.50', hidden: true, semanticPrefix: 'Balance')),
    );
    expect(find.bySemanticsLabel('Balance hidden'), findsOneWidget);
    expect(find.textContaining('1,240.50'), findsNothing);
    handle.dispose();
  });

  testWidgets('code input keeps digits only and reports completion', (tester) async {
    String? done;
    await tester.pumpWidget(_host(CodeInput(onChanged: (_) {}, onCompleted: (v) => done = v)));
    await tester.enterText(find.byType(TextField), '12a3456789');
    await tester.pump();
    expect(done, '123456');
  });

  testWidgets('segmented control wraps at 200% text instead of clipping', (tester) async {
    await tester.pumpWidget(
      _host(
        SegmentedControl<int>(
          segments: const [
            WmSegment(value: 0, label: 'Passport'),
            WmSegment(value: 1, label: 'National ID'),
            WmSegment(value: 2, label: 'Licence'),
          ],
          selected: 0,
          onChanged: (_) {},
        ),
        textScale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('step indicator announces the step', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const StepIndicator(steps: ['Document', 'Liveness', 'Review'], current: 1)));
    expect(find.bySemanticsLabel('Step 2 of 3: Liveness'), findsOneWidget);
    handle.dispose();
  });
}
