import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/core/debug_settings.dart';
import 'package:wiremit_app/data/dashboard_dto.dart';
import 'package:wiremit_app/data/dashboard_repository.dart';
import 'package:wiremit_app/domain/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 12, 20, 9);

  AssetDashboardRepository repo(DebugSettings debug) =>
      AssetDashboardRepository(debug: debug, delay: Duration.zero, clock: () => now);

  test('loads the bundled JSON and maps it to the brief’s sample data', () async {
    final data = await repo(DebugSettings()).load();
    expect(data.customer.fullName, 'Rudo Moyo');
    expect(data.balance, const Money(124050, 'USD'));
    expect(data.card.productName, 'Wiremit Visa');
    expect(data.card.last4, '4417');
    expect(data.card.expiry, '08/29');
    expect(data.activity, hasLength(1000));
  });

  test('rebases seeded dates so the newest item is today, keeping the time', () async {
    final data = await repo(DebugSettings()).load();
    final first = data.activity.first;
    expect(first.counterparty, 'Tariro M.');
    expect(first.status, ActivityStatus.pending);
    expect(first.createdAt, DateTime(2026, 12, 20, 8, 12));
    // Newest first throughout.
    for (var i = 1; i < data.activity.length; i++) {
      expect(data.activity[i].createdAt.isAfter(data.activity[i - 1].createdAt), isFalse);
    }
  });

  test('the debug switch makes it fail', () async {
    final debug = DebugSettings()..dashboardFails = true;
    expect(repo(debug).load(), throwsA(isA<DashboardLoadException>()));
  });

  test('the debug switch can empty the activity list', () async {
    final debug = DebugSettings()..emptyActivity = true;
    expect((await repo(debug).load()).activity, isEmpty);
  });

  test('malformed JSON is a FormatException, not a crash later in the UI', () {
    expect(
      () => DashboardDto.fromJson({
        'customer': {'firstName': 1},
      }),
      throwsA(isA<FormatException>()),
    );
  });

  test('card toString never contains card data', () {
    final data = DashboardMapper.toDomain(
      DashboardDto.fromJson({
        'customer': {'firstName': 'A', 'lastName': 'B', 'maskedPhone': '***'},
        'balance': {'amountMinor': 1, 'currency': 'USD'},
        'card': {
          'id': 'c',
          'productName': 'Wiremit Visa',
          'network': 'VISA',
          'last4': '4417',
          'expiry': '08/29',
          'holderName': 'Rudo Moyo',
          'status': 'active',
          'limits': {'dailyMinor': 1, 'monthlyMinor': 1, 'currency': 'USD'},
        },
        'activity': <Object>[],
      }),
      now: now,
    );
    expect(data.card.toString(), isNot(contains('4417')));
    expect(CardSecrets(pan: '4000000000004417', cvv: '381').toString(), isNot(contains('4417')));
    expect(CardSecrets(pan: '4000000000004417', cvv: '381').toString(), isNot(contains('381')));
  });
}
