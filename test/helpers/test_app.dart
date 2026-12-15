import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/app/account_state.dart';
import 'package:wiremit_app/app/app.dart';
import 'package:wiremit_app/app/app_settings.dart';
import 'package:wiremit_app/app/dependencies.dart';
import 'package:wiremit_app/app/wallet_platform.dart';
import 'package:wiremit_app/core/debug_settings.dart';
import 'package:wiremit_app/core/key_value_store.dart';
import 'package:wiremit_app/data/card_repository.dart';
import 'package:wiremit_app/data/dashboard_repository.dart';
import 'package:wiremit_app/data/identity_repository.dart';
import 'package:wiremit_app/data/wallet_repository.dart';
import 'package:wiremit_app/domain/models.dart';
import 'package:wiremit_app/services/biometrics.dart';
import 'package:wiremit_app/services/blob_storage.dart';
import 'package:wiremit_app/services/camera.dart';
import 'package:wiremit_app/services/document_picker.dart';
import 'package:wiremit_app/services/permissions.dart';
import 'package:wiremit_app/services/secure_image_store.dart';

const sampleCard = PaymentCard(
  id: 'card_001',
  productName: 'Wiremit Visa',
  network: 'VISA',
  last4: '4417',
  expiry: '08/29',
  holderName: 'Rudo Moyo',
  status: CardStatus.active,
  dailyLimit: Money(100000, 'USD'),
  monthlyLimit: Money(500000, 'USD'),
);

const sampleCustomer = Customer(firstName: 'Rudo', lastName: 'Moyo', maskedPhone: '+263 77 *** 4567');

DashboardData sampleDashboard({int items = 5}) => DashboardData(
  customer: sampleCustomer,
  balance: const Money(124050, 'USD'),
  card: sampleCard,
  activity: [
    for (var i = 0; i < items; i++)
      Activity(
        id: 'a$i',
        counterparty: i == 0 ? 'Tariro M.' : 'Person $i',
        kind: ActivityKind.transfer,
        direction: ActivityDirection.sent,
        amount: const Money(10000, 'USD'),
        status: i == 0 ? ActivityStatus.pending : ActivityStatus.paid,
        createdAt: DateTime(2026, 12, 14, 8, 12).subtract(Duration(hours: i)),
      ),
  ],
  loadedAt: DateTime.now(),
);

/// Fails the first [failTimes] loads, then succeeds.
class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository({this.failTimes = 0, this.delay = const Duration(milliseconds: 300)});

  int failTimes;
  final Duration delay;
  int calls = 0;

  @override
  Future<DashboardData> load() async {
    calls++;
    await Future<void>.delayed(delay);
    if (failTimes > 0) {
      failTimes--;
      throw const DashboardLoadException('test');
    }
    return sampleDashboard();
  }
}

class FakeAuthenticator implements Authenticator {
  FakeAuthenticator([this.outcome = AuthOutcome.success]);

  AuthOutcome outcome;

  @override
  Future<AuthOutcome> authenticate(String reason) async => outcome;
}

class FakeCameraAdapter implements CameraAdapter {
  @override
  Future<CameraSession> open(CameraLens lens) async => _FakeSession();
}

class _FakeSession implements CameraSession {
  @override
  bool get isPlaceholder => true;

  @override
  Widget buildPreview() => const ColoredBox(color: Colors.black12);

  @override
  Future<Uint8List> capture() async => Uint8List.fromList(List.filled(64, 7));

  @override
  Future<void> dispose() async {}
}

class FakePermissions implements PermissionService {
  FakePermissions([this.status = CameraPermission.granted]);

  CameraPermission status;

  @override
  Future<CameraPermission> cameraStatus() async => status;

  @override
  Future<CameraPermission> requestCamera() async => status;

  @override
  Future<bool> openSettings() async => true;
}

class FakePicker implements DocumentPicker {
  @override
  Future<PickResult> pick() async => const PickCancelled();
}

AppDependencies testDependencies({DashboardRepository? dashboard, KeyValueStore? store, Authenticator? authenticator}) {
  final s = store ?? MemoryKeyValueStore();
  final debug = DebugSettings();
  final wallet = MockWalletRepository(store: s, debug: debug, latency: const Duration(milliseconds: 10));
  return AppDependencies(
    store: s,
    debug: debug,
    settings: AppSettings(s),
    dashboard: dashboard ?? FakeDashboardRepository(),
    wallet: wallet,
    account: AccountState(
      identity: MockIdentityRepository(store: s, latency: const Duration(milliseconds: 10)),
      wallet: wallet,
      cards: MockCardRepository(store: s),
    ),
    walletPlatform: WalletPlatform(debug: debug, platform: () => TargetPlatform.android),
    authenticator: authenticator ?? FakeAuthenticator(),
    camera: FakeCameraAdapter(),
    permissions: FakePermissions(),
    documentPicker: FakePicker(),
    images: SecureImageStore(keys: FixedKeyProvider(List.filled(32, 1)), storage: MemoryBlobStorage()),
    random: Random(1),
    navigatorKey: GlobalKey<NavigatorState>(),
  );
}

/// Pumps the app on a phone-sized surface.
Future<void> pumpApp(
  WidgetTester tester,
  AppDependencies deps, {
  Widget? home,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // Haptics have no platform in tests.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
  await tester.pumpWidget(WiremitApp(deps: deps, home: home));
}
