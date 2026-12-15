import 'package:flutter/foundation.dart';

import '../data/card_repository.dart';
import '../data/identity_repository.dart';
import '../data/wallet_repository.dart';
import '../domain/models.dart';

/// The bits of account state that flows A and B change and the dashboard
/// and card screens show: identity status, wallet status, frozen card.
/// One notifier so a finished flow updates every screen at once.
class AccountState extends ChangeNotifier {
  AccountState({required this.identity, required this.wallet, required this.cards});

  final IdentityRepository identity;
  final WalletRepository wallet;
  final CardRepository cards;

  IdentityStatus get identityStatus => identity.status;
  WalletStatus get walletStatus => wallet.status;
  bool get cardFrozen => cards.isFrozen;

  /// Call after something outside changed state (time passed for the mock
  /// review, pull to refresh).
  void refresh() => notifyListeners();

  Future<void> submitIdentity() async {
    await identity.submit();
    notifyListeners();
  }

  Future<void> provision(String cardId, WalletProvider provider) async {
    await wallet.provision(cardId, provider);
    notifyListeners();
  }

  Future<void> setFrozen(bool frozen) async {
    await cards.setFrozen(frozen);
    notifyListeners();
  }

  Future<void> approveIdentityNow() async {
    await identity.approveNow();
    notifyListeners();
  }

  /// Developer option: back to a fresh customer.
  Future<void> resetDemo() async {
    await identity.reset();
    await wallet.reset();
    await cards.reset();
    notifyListeners();
  }
}
