import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit_app/core/formatters.dart';
import 'package:wiremit_app/domain/models.dart';

void main() {
  group('amount', () {
    test('formats minor units with thousands separators', () {
      expect(Formatters.amount(124050), '1,240.50');
      expect(Formatters.amount(10000), '100.00');
      expect(Formatters.amount(5), '0.05');
      expect(Formatters.amount(0), '0.00');
      expect(Formatters.amount(123456789), '1,234,567.89');
      expect(Formatters.amount(100000000), '1,000,000.00');
    });

    test('keeps the sign for negatives', () {
      expect(Formatters.amount(-124050), '-1,240.50');
    });

    test('money adds the currency code', () {
      expect(Formatters.money(const Money(124050, 'USD')), 'USD 1,240.50');
    });
  });

  group('card numbers', () {
    test('masks to the last four', () {
      expect(Formatters.maskedLast4('4417'), '•••• 4417');
      expect(Formatters.maskedPan('4417'), '•••• •••• •••• 4417');
    });

    test('groups a PAN in fours and ignores spaces', () {
      expect(Formatters.groupedPan('4000000000004417'), '4000 0000 0000 4417');
      expect(Formatters.groupedPan('4000 0000 0000 4417'), '4000 0000 0000 4417');
    });
  });

  test('initials', () {
    expect(Formatters.initials('Rudo Moyo'), 'RM');
    expect(Formatters.initials('Tariro M.'), 'TM');
    expect(Formatters.initials('  airtime  '), 'A');
    expect(Formatters.initials('Ruvimbo Tanaka Zhou'), 'RZ');
    expect(Formatters.initials(''), '');
  });

  test('greeting by hour', () {
    expect(Formatters.greeting(DateTime(2026, 1, 1, 6)), 'Good morning');
    expect(Formatters.greeting(DateTime(2026, 1, 1, 11, 59)), 'Good morning');
    expect(Formatters.greeting(DateTime(2026, 1, 1, 12)), 'Good afternoon');
    expect(Formatters.greeting(DateTime(2026, 1, 1, 17)), 'Good evening');
  });

  group('activityDate', () {
    final now = DateTime(2026, 12, 14, 15);
    test('today and yesterday are relative', () {
      expect(Formatters.activityDate(DateTime(2026, 12, 14, 8, 12), now), 'Today, 08:12');
      expect(Formatters.activityDate(DateTime(2026, 12, 13, 23, 5), now), 'Yesterday, 23:05');
    });
    test('this year shows day and month, older shows the year', () {
      expect(Formatters.activityDate(DateTime(2026, 3, 3, 9, 5), now), '3 Mar, 09:05');
      expect(Formatters.activityDate(DateTime(2025, 12, 3, 9, 5), now), '3 Dec 2025');
    });
  });

  test('updatedAgo', () {
    final t = DateTime(2026, 12, 14, 8, 12);
    expect(Formatters.updatedAgo(t, t.add(const Duration(seconds: 20))), 'Updated just now');
    expect(Formatters.updatedAgo(t, t.add(const Duration(minutes: 5))), 'Updated 5 min ago');
    expect(Formatters.updatedAgo(t, t.add(const Duration(hours: 2))), 'Updated at 08:12');
  });

  test('countdown', () {
    expect(Formatters.countdown(42), '0:42');
    expect(Formatters.countdown(75), '1:15');
    expect(Formatters.countdown(0), '0:00');
    expect(Formatters.countdown(-3), '0:00');
  });

  test('fileSize', () {
    expect(Formatters.fileSize(5 * 1024 * 1024), '5.0 MB');
    expect(Formatters.fileSize(850 * 1024), '850 KB');
  });
}
