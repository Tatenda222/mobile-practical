import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/debug_settings.dart';
import '../core/key_value_store.dart';
import '../data/card_repository.dart';
import '../data/dashboard_repository.dart';
import '../data/identity_repository.dart';
import '../data/wallet_repository.dart';
import '../services/biometrics.dart';
import '../services/blob_storage.dart';
import '../services/camera.dart';
import '../services/document_picker.dart';
import '../services/permissions.dart';
import '../services/secure_image_store.dart';
import 'account_state.dart';
import 'app_settings.dart';
import 'wallet_platform.dart';

/// Everything the screens need, built once in main.dart (composition
/// root). Tests build their own with fakes.
class AppDependencies {
  AppDependencies({
    required this.store,
    required this.debug,
    required this.settings,
    required this.dashboard,
    required this.wallet,
    required this.account,
    required this.walletPlatform,
    required this.authenticator,
    required this.camera,
    required this.permissions,
    required this.documentPicker,
    required this.images,
    required this.random,
    required this.navigatorKey,
  });

  factory AppDependencies.production(KeyValueStore store) {
    final debug = DebugSettings();
    final navigatorKey = GlobalKey<NavigatorState>();
    final wallet = MockWalletRepository(store: store, debug: debug);
    return AppDependencies(
      store: store,
      debug: debug,
      settings: AppSettings(store),
      dashboard: AssetDashboardRepository(debug: debug),
      wallet: wallet,
      account: AccountState(
        identity: MockIdentityRepository(store: store),
        wallet: wallet,
        cards: MockCardRepository(store: store),
      ),
      walletPlatform: WalletPlatform(debug: debug),
      authenticator: kIsWeb ? WebPreviewAuthenticator(navigatorKey) : LocalAuthAuthenticator(),
      camera: PluginCameraAdapter(debug: debug),
      permissions: createPermissionService(),
      documentPicker: FilePickerDocumentPicker(),
      images: SecureImageStore(keys: SecureStorageKeyProvider(), storage: createDefaultBlobStorage()),
      random: Random(),
      navigatorKey: navigatorKey,
    );
  }

  final KeyValueStore store;
  final DebugSettings debug;
  final AppSettings settings;
  final DashboardRepository dashboard;
  final WalletRepository wallet;
  final AccountState account;
  final WalletPlatform walletPlatform;
  final Authenticator authenticator;
  final CameraAdapter camera;
  final PermissionService permissions;
  final DocumentPicker documentPicker;
  final SecureImageStore images;

  /// Liveness order. Seeded in tests.
  final Random random;
  final GlobalKey<NavigatorState> navigatorKey;
}

/// Makes [AppDependencies] available to every screen:
/// `AppScope.of(context).account`.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.deps, required super.child});

  final AppDependencies deps;

  static AppDependencies of(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.deps;

  @override
  bool updateShouldNotify(AppScope old) => old.deps != deps;
}
