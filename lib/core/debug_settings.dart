import 'package:flutter/foundation.dart';

import '../domain/liveness.dart';
import '../domain/models.dart';

/// Debug switches from the brief, plus a few that make demos easier.
/// Changed on Profile > Developer options. Kept in memory on purpose: a
/// "make it fail" switch that survives a restart would confuse a demo.
class DebugSettings extends ChangeNotifier {
  bool _dashboardFails = false;
  bool _emptyActivity = false;
  LivenessDebugMode _livenessMode = LivenessDebugMode.pass;
  bool _cardNotEligible = false;
  bool _forceNoCamera = false;
  WalletProvider? _walletOverride;

  /// The mock dashboard repository throws after its delay.
  bool get dashboardFails => _dashboardFails;
  set dashboardFails(bool v) => _set(() => _dashboardFails = v);

  /// The repository returns no activity, to show the empty state.
  bool get emptyActivity => _emptyActivity;
  set emptyActivity(bool v) => _set(() => _emptyActivity = v);

  /// Make the second liveness check fail or time out.
  LivenessDebugMode get livenessMode => _livenessMode;
  set livenessMode(LivenessDebugMode v) => _set(() => _livenessMode = v);

  /// The wallet eligibility check says no.
  bool get cardNotEligible => _cardNotEligible;
  set cardNotEligible(bool v) => _set(() => _cardNotEligible = v);

  /// Behave as if the device has no camera (simulator fallback).
  bool get forceNoCamera => _forceNoCamera;
  set forceNoCamera(bool v) => _set(() => _forceNoCamera = v);

  /// Preview the other platform's wallet (Apple on Android, and so on).
  /// Null follows the real platform.
  WalletProvider? get walletOverride => _walletOverride;
  set walletOverride(WalletProvider? v) => _set(() => _walletOverride = v);

  void _set(VoidCallback f) {
    f();
    notifyListeners();
  }
}
