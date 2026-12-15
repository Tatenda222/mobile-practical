import '../core/key_value_store.dart';
import '../domain/models.dart';

/// Mock card service. Only [fetchSecrets] returns the full number, and the
/// app only calls it after a successful biometric / passcode check.
abstract interface class CardRepository {
  bool get isFrozen;
  Future<void> setFrozen(bool frozen);
  Future<CardSecrets> fetchSecrets(String cardId);
  Future<void> reset();
}

class MockCardRepository implements CardRepository {
  MockCardRepository({required this.store});

  final KeyValueStore store;

  @override
  bool get isFrozen => store.getBool(StoreKeys.cardFrozen) ?? false;

  @override
  Future<void> setFrozen(bool frozen) => store.setBool(StoreKeys.cardFrozen, frozen);

  /// Not a real card number: Visa's 4000 test range, padded to end in the
  /// sample "4417". It never leaves memory and is never logged.
  @override
  Future<CardSecrets> fetchSecrets(String cardId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return CardSecrets(pan: '4000000000004417', cvv: '381');
  }

  @override
  Future<void> reset() => store.remove(StoreKeys.cardFrozen);
}
