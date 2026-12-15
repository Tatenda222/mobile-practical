import '../core/key_value_store.dart';
import '../domain/models.dart';

/// Mock identity backend. Submitting moves the customer to "in review";
/// the mock reviewer approves after [reviewTime] so the dashboard can show
/// all three states in one demo (pull to refresh to see "Verified").
abstract interface class IdentityRepository {
  IdentityStatus get status;
  Future<void> submit();
  Future<void> approveNow();
  Future<void> reset();
}

class MockIdentityRepository implements IdentityRepository {
  MockIdentityRepository({
    required this.store,
    this.reviewTime = const Duration(seconds: 30),
    this.latency = const Duration(milliseconds: 1500),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final KeyValueStore store;
  final Duration reviewTime;
  final Duration latency;
  final DateTime Function() _clock;

  @override
  IdentityStatus get status {
    final raw = store.getString(StoreKeys.identityStatus);
    final s = raw == null ? IdentityStatus.notStarted : IdentityStatus.values.byName(raw);
    if (s != IdentityStatus.inReview) return s;
    final at = DateTime.tryParse(store.getString(StoreKeys.identitySubmittedAt) ?? '');
    if (at != null && _clock().difference(at) >= reviewTime) return IdentityStatus.verified;
    return s;
  }

  @override
  Future<void> submit() async {
    await Future<void>.delayed(latency);
    await store.setString(StoreKeys.identityStatus, IdentityStatus.inReview.name);
    await store.setString(StoreKeys.identitySubmittedAt, _clock().toIso8601String());
  }

  @override
  Future<void> approveNow() => store.setString(StoreKeys.identityStatus, IdentityStatus.verified.name);

  @override
  Future<void> reset() async {
    await store.remove(StoreKeys.identityStatus);
    await store.remove(StoreKeys.identitySubmittedAt);
  }
}
