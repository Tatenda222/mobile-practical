// Generates assets/data/dashboard.json: the sample customer from the brief
// plus 1,000 activity items from a fixed seed, so every run (and every
// reviewer's clone) gets the same data.
//
// Run: dart run tool/generate_dashboard_json.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';

const seed = 4417;
const count = 1000;

void main() {
  final rng = Random(seed);
  final newest = DateTime.utc(2026, 12, 14, 8, 12);

  const people = [
    'Tariro M.',
    'Tendai K.',
    'Chipo N.',
    'Farai D.',
    'Nyasha G.',
    'Kudzai P.',
    'Rumbi S.',
    'Tatenda C.',
    'Simba R.',
    'Vimbai H.',
    'Tafadzwa B.',
    'Ruvimbo Z.',
  ];

  // kind, counterparty, direction, min, max (USD cents)
  final templates = <(String, String?, String, int, int)>[
    ('transfer', null, 'sent', 2000, 30000),
    ('transfer', null, 'sent', 2000, 30000),
    ('transfer', null, 'received', 5000, 50000),
    ('airtime', 'Airtime top-up', 'sent', 100, 2000),
    ('electricity', 'Electricity tokens', 'sent', 1000, 6000),
    ('schoolFees', 'School fees', 'sent', 15000, 60000),
    ('cardPayment', 'Grocery store', 'sent', 500, 12000),
  ];

  final items = <Map<String, Object?>>[];
  var t = newest;
  for (var i = 0; i < count; i++) {
    final Map<String, Object?> item;
    if (i == 0) {
      // Matches wireframe 1: "Tariro M. · Today, 08:12 · USD 100.00 · Pending".
      item = _item(i, 'Tariro M.', 'transfer', 'sent', 10000, 'pending', t);
    } else {
      final tpl = templates[rng.nextInt(templates.length)];
      final name = tpl.$2 ?? people[rng.nextInt(people.length)];
      // Round to whole dollars most of the time, like real remittances.
      var amount = tpl.$4 + rng.nextInt(tpl.$5 - tpl.$4);
      if (tpl.$1 == 'transfer') amount = (amount ~/ 500) * 500;
      final roll = rng.nextDouble();
      final status = i < 3 && roll < 0.5
          ? 'pending'
          : roll < 0.86
          ? 'paid'
          : roll < 0.93
          ? 'failed'
          : roll < 0.97
          ? 'cancelled'
          : 'pending';
      item = _item(i, name, tpl.$1, tpl.$3, amount, status, t);
    }
    items.add(item);
    // Next (older) item: between 20 minutes and 30 hours earlier.
    t = t.subtract(Duration(minutes: 20 + rng.nextInt(30 * 60)));
  }

  final json = {
    'schemaVersion': 1,
    'generatedWithSeed': seed,
    'customer': {
      'firstName': 'Rudo',
      'lastName': 'Moyo',
      // Masked at source: the app never holds the full phone number.
      'maskedPhone': '+263 77 *** 4567',
    },
    'balance': {'amountMinor': 124050, 'currency': 'USD'},
    'card': {
      'id': 'card_001',
      'productName': 'Wiremit Visa',
      'network': 'VISA',
      'last4': '4417',
      'expiry': '08/29',
      'holderName': 'Rudo Moyo',
      'status': 'active',
      'limits': {'dailyMinor': 100000, 'monthlyMinor': 500000, 'currency': 'USD'},
    },
    'activity': items,
  };

  final out = File('assets/data/dashboard.json');
  out.parent.createSync(recursive: true);
  out.writeAsStringSync(const JsonEncoder.withIndent(' ').convert(json));
  stdout.writeln('Wrote ${items.length} activity items to ${out.path}');
}

Map<String, Object?> _item(
  int i,
  String counterparty,
  String kind,
  String direction,
  int amountMinor,
  String status,
  DateTime createdAt,
) => {
  'id': 'act_${(i + 1).toString().padLeft(4, '0')}',
  'counterparty': counterparty,
  'kind': kind,
  'direction': direction,
  'amountMinor': amountMinor,
  'currency': 'USD',
  'status': status,
  'createdAt': createdAt.toIso8601String(),
};
