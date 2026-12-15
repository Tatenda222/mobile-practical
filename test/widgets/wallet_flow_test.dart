import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/domain/models.dart';
import 'package:wm_ui/wm_ui.dart';

import '../helpers/test_app.dart';

/// Flow A end to end, from the dashboard.
void main() {
  Future<void> openConfirm(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 400)); // dashboard loads
    await tester.tap(find.text('Manage'));
    await tester.pumpAndSettle();
    expect(find.text('Your card'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Card number ending 4417')), findsOneWidget, reason: 'masked by default');

    expect(
      find.text('Add to Google Wallet', findRichText: true),
      findsOneWidget,
      reason: 'Android shows Google Wallet',
    );
    await tester.tap(find.byType(WalletButton));
    await tester.pump(); // route push
    await tester.pump(const Duration(milliseconds: 400)); // transition
    await tester.pump(const Duration(milliseconds: 50)); // eligibility + send code
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Confirm it’s you'), findsOneWidget);
    expect(find.text('We sent a 6-digit code to +263 77 *** 4567.'), findsOneWidget);
  }

  Future<void> enterCode(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(TextField), code);
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.text('Verify and add card'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('verify is disabled until 6 digits and terms are both done', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, testDependencies());
    await openConfirm(tester);

    await enterCode(tester, '123');
    await tester.tap(find.text('Verify and add card'));
    await tester.pump();
    expect(find.text('Adding your card'), findsNothing);

    await enterCode(tester, '123456');
    await tester.tap(find.text('Verify and add card'));
    await tester.pump();
    expect(find.text('Adding your card'), findsNothing, reason: 'terms not accepted yet');
    semantics.dispose();
  });

  testWidgets('wrong code three times ends in the failure screen', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, testDependencies());
    await openConfirm(tester);
    // Tap the box itself: the middle of the label is the terms link.
    await tester.tapAt(tester.getTopLeft(find.byType(WmCheckboxTile)) + const Offset(12, 20));
    await tester.pump();

    await enterCode(tester, '000000');
    await submit(tester);
    expect(find.text("That code didn't match. 2 attempts left."), findsOneWidget);

    await enterCode(tester, '000000');
    await submit(tester);
    expect(find.text("That code didn't match. 1 attempt left."), findsOneWidget);

    await enterCode(tester, '000000');
    await submit(tester);
    expect(find.text("We couldn't confirm it’s you"), findsOneWidget);
    expect(find.text('Back to card'), findsOneWidget);
    expect(find.text('Verify and add card'), findsNothing, reason: 'no fourth attempt');
    semantics.dispose();
  });

  testWidgets('right code adds the card and the dashboard shows it', (tester) async {
    final semantics = tester.ensureSemantics();
    final deps = testDependencies();
    await pumpApp(tester, deps);
    await openConfirm(tester);
    // Tap the box itself: the middle of the label is the terms link.
    await tester.tapAt(tester.getTopLeft(find.byType(WmCheckboxTile)) + const Offset(12, 20));
    await tester.pump();

    await enterCode(tester, '481203');
    await submit(tester);
    expect(find.text('Adding your card'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3)); // three provisioning steps
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Your card is in Google Wallet'), findsOneWidget);
    expect(deps.account.walletStatus.provider, WalletProvider.google);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('In Google Wallet'), findsOneWidget, reason: 'dashboard card tile updated');

    // And the card screen no longer offers to add it.
    await tester.tap(find.text('Manage'));
    await tester.pumpAndSettle();
    expect(find.byType(WalletButton), findsNothing);
    expect(find.textContaining('In Google Wallet.'), findsOneWidget);
    semantics.dispose();
  });
}
