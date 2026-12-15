import 'package:flutter/foundation.dart';
import 'package:wm_ui/wm_ui.dart';

import '../core/debug_settings.dart';
import '../domain/models.dart';

/// Strategy for "which wallet does this phone have": Apple Wallet on iOS,
/// Google Wallet everywhere else. Screens ask the strategy for names and
/// copy instead of branching on the platform themselves, and the debug
/// override lets one device preview both.
class WalletPlatform {
  WalletPlatform({required this.debug, TargetPlatform Function()? platform})
    : _platform = platform ?? (() => defaultTargetPlatform);

  final DebugSettings debug;
  final TargetPlatform Function() _platform;

  WalletProvider get provider {
    final override = debug.walletOverride;
    if (override != null) return override;
    return switch (_platform()) {
      TargetPlatform.iOS || TargetPlatform.macOS => WalletProvider.apple,
      _ => WalletProvider.google,
    };
  }

  WalletBrand get brand => switch (provider) {
    WalletProvider.apple => WalletBrand.apple,
    WalletProvider.google => WalletBrand.google,
  };

  String get walletName => brand.walletName;

  /// What the other platform would show, for the small caption under the
  /// button ("On Android: Add to Google Wallet").
  String get otherPlatformHint => switch (provider) {
    WalletProvider.apple => 'On Android: Add to Google Wallet',
    WalletProvider.google => 'On iPhone: Add to Apple Wallet',
  };
}
