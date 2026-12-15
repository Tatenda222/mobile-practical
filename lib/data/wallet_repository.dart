import '../core/debug_settings.dart';
import '../core/key_value_store.dart';
import '../domain/models.dart';

enum Eligibility { eligible, notEligible }

enum CodeCheck { accepted, rejected }

/// Mock of the issuer + wallet provisioning backend. No PassKit, no Google
/// Pay SDK: the brief asks for the flow, not the integration.
abstract interface class WalletRepository {
  WalletStatus get status;
  Future<Eligibility> checkEligibility(String cardId, WalletProvider provider);
  Future<void> sendCode(String cardId);
  Future<CodeCheck> verifyCode(String code);
  Future<void> provision(String cardId, WalletProvider provider);
  Future<void> reset();
}

class MockWalletRepository implements WalletRepository {
  MockWalletRepository({required this.store, required this.debug, this.latency = const Duration(milliseconds: 700)});

  /// The one code the brief says must fail.
  static const failingCode = '000000';

  final KeyValueStore store;
  final DebugSettings debug;
  final Duration latency;

  @override
  WalletStatus get status {
    final v = store.getString(StoreKeys.walletProvider);
    if (v == null) return const WalletStatus.notAdded();
    return WalletStatus.added(WalletProvider.values.byName(v));
  }

  @override
  Future<Eligibility> checkEligibility(String cardId, WalletProvider provider) async {
    await Future<void>.delayed(latency);
    return debug.cardNotEligible ? Eligibility.notEligible : Eligibility.eligible;
  }

  @override
  Future<void> sendCode(String cardId) => Future<void>.delayed(latency);

  /// Any 6-digit code works except 000000.
  @override
  Future<CodeCheck> verifyCode(String code) async {
    await Future<void>.delayed(latency);
    return code == failingCode ? CodeCheck.rejected : CodeCheck.accepted;
  }

  @override
  Future<void> provision(String cardId, WalletProvider provider) async {
    await store.setString(StoreKeys.walletProvider, provider.name);
  }

  @override
  Future<void> reset() => store.remove(StoreKeys.walletProvider);
}
