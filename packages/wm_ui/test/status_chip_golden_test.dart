@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wm_ui/wm_ui.dart';

/// Golden test: every status chip tone, in light and dark.
///
/// Font rendering differs between operating systems, so goldens are
/// generated and checked on one OS only (Windows, here and in CI). Update
/// with: flutter test --tags golden --update-goldens
Future<void> _loadPoppins() async {
  final loader = FontLoader('packages/wm_ui/Poppins');
  for (final w in ['Regular', 'Medium', 'SemiBold']) {
    final bytes = File('fonts/Poppins-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Widget _chips(Brightness b) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildWmTheme(b),
  home: Builder(
    builder: (context) => Scaffold(
      backgroundColor: context.wm.background,
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(WmSpace.x16),
          child: Wrap(
            spacing: WmSpace.x8,
            runSpacing: WmSpace.x8,
            children: [
              StatusChip(label: 'Pending', tone: StatusTone.warning),
              StatusChip(label: 'Paid', tone: StatusTone.success),
              StatusChip(label: 'Active', tone: StatusTone.success),
              StatusChip(label: 'Failed', tone: StatusTone.error),
              StatusChip(label: 'Cancelled', tone: StatusTone.cancelled),
              StatusChip(label: 'Not in wallet', tone: StatusTone.neutral),
              StatusChip(label: 'In Google Wallet', tone: StatusTone.success, icon: WmIcons.check),
            ],
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(_loadPoppins);

  for (final b in Brightness.values) {
    testWidgets('status chips, ${b.name}', (tester) async {
      tester.view.physicalSize = const Size(360, 200) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_chips(b));
      await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/status_chips_${b.name}.png'));
    });
  }
}
