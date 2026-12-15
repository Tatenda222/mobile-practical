import '../domain/models.dart';

/// DTOs mirror the JSON exactly, so a change in the payload is a change
/// here and in the mapper, never in the screens. Parsing throws
/// [FormatException] on anything malformed; the repository turns that into
/// a [DashboardLoadException].

class DashboardDto {
  DashboardDto({required this.customer, required this.balance, required this.card, required this.activity});

  factory DashboardDto.fromJson(Map<String, dynamic> json) => DashboardDto(
    customer: CustomerDto.fromJson(_map(json, 'customer')),
    balance: MoneyDto.fromJson(_map(json, 'balance')),
    card: CardDto.fromJson(_map(json, 'card')),
    activity: (_req<List<dynamic>>(
      json,
      'activity',
    )).map((e) => ActivityDto.fromJson(e as Map<String, dynamic>)).toList(growable: false),
  );

  final CustomerDto customer;
  final MoneyDto balance;
  final CardDto card;
  final List<ActivityDto> activity;
}

class CustomerDto {
  CustomerDto(this.firstName, this.lastName, this.maskedPhone);

  factory CustomerDto.fromJson(Map<String, dynamic> j) =>
      CustomerDto(_req<String>(j, 'firstName'), _req<String>(j, 'lastName'), _req<String>(j, 'maskedPhone'));

  final String firstName;
  final String lastName;
  final String maskedPhone;
}

class MoneyDto {
  MoneyDto(this.amountMinor, this.currency);

  factory MoneyDto.fromJson(Map<String, dynamic> j) =>
      MoneyDto(_req<int>(j, 'amountMinor'), _req<String>(j, 'currency'));

  final int amountMinor;
  final String currency;
}

class CardDto {
  CardDto({
    required this.id,
    required this.productName,
    required this.network,
    required this.last4,
    required this.expiry,
    required this.holderName,
    required this.status,
    required this.dailyMinor,
    required this.monthlyMinor,
    required this.limitCurrency,
  });

  factory CardDto.fromJson(Map<String, dynamic> j) {
    final limits = _map(j, 'limits');
    return CardDto(
      id: _req(j, 'id'),
      productName: _req(j, 'productName'),
      network: _req(j, 'network'),
      last4: _req(j, 'last4'),
      expiry: _req(j, 'expiry'),
      holderName: _req(j, 'holderName'),
      status: _req(j, 'status'),
      dailyMinor: _req(limits, 'dailyMinor'),
      monthlyMinor: _req(limits, 'monthlyMinor'),
      limitCurrency: _req(limits, 'currency'),
    );
  }

  final String id;
  final String productName;
  final String network;
  final String last4;
  final String expiry;
  final String holderName;
  final String status;
  final int dailyMinor;
  final int monthlyMinor;
  final String limitCurrency;
}

class ActivityDto {
  ActivityDto({
    required this.id,
    required this.counterparty,
    required this.kind,
    required this.direction,
    required this.amountMinor,
    required this.currency,
    required this.status,
    required this.createdAt,
  });

  factory ActivityDto.fromJson(Map<String, dynamic> j) => ActivityDto(
    id: _req(j, 'id'),
    counterparty: _req(j, 'counterparty'),
    kind: _req(j, 'kind'),
    direction: _req(j, 'direction'),
    amountMinor: _req(j, 'amountMinor'),
    currency: _req(j, 'currency'),
    status: _req(j, 'status'),
    createdAt: _req(j, 'createdAt'),
  );

  final String id;
  final String counterparty;
  final String kind;
  final String direction;
  final int amountMinor;
  final String currency;
  final String status;
  final String createdAt;
}

T _req<T>(Map<String, dynamic> j, String key) {
  final v = j[key];
  if (v is T) return v;
  throw FormatException('Expected $T at "$key", got ${v.runtimeType}');
}

Map<String, dynamic> _map(Map<String, dynamic> j, String key) => _req<Map<String, dynamic>>(j, key);

/// DTO -> domain. Unknown enum values fail loudly rather than guessing.
abstract final class DashboardMapper {
  /// The seeded data is fixed in time. [now] rebases it by whole days so
  /// the newest item always lands on today ("Today, 08:12" as in the
  /// wireframe) while keeping each item's time of day.
  static DashboardData toDomain(DashboardDto dto, {required DateTime now}) {
    final activity = dto.activity.map(_activity).toList(growable: false);
    final shifted = _rebase(activity, now);
    return DashboardData(
      customer: Customer(
        firstName: dto.customer.firstName,
        lastName: dto.customer.lastName,
        maskedPhone: dto.customer.maskedPhone,
      ),
      balance: Money(dto.balance.amountMinor, dto.balance.currency),
      card: PaymentCard(
        id: dto.card.id,
        productName: dto.card.productName,
        network: dto.card.network,
        last4: dto.card.last4,
        expiry: dto.card.expiry,
        holderName: dto.card.holderName,
        status: switch (dto.card.status) {
          'active' => CardStatus.active,
          'frozen' => CardStatus.frozen,
          final s => throw FormatException('Unknown card status $s'),
        },
        dailyLimit: Money(dto.card.dailyMinor, dto.card.limitCurrency),
        monthlyLimit: Money(dto.card.monthlyMinor, dto.card.limitCurrency),
      ),
      activity: shifted,
      loadedAt: now,
    );
  }

  static Activity _activity(ActivityDto d) => Activity(
    id: d.id,
    counterparty: d.counterparty,
    kind: ActivityKind.values.byName(d.kind),
    direction: ActivityDirection.values.byName(d.direction),
    amount: Money(d.amountMinor, d.currency),
    status: ActivityStatus.values.byName(d.status),
    // Treat the seed's times as wall-clock times (drop the Z) so 08:12
    // shows as 08:12 in any time zone.
    createdAt: _wallClock(DateTime.parse(d.createdAt)),
  );

  static DateTime _wallClock(DateTime t) => DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);

  static List<Activity> _rebase(List<Activity> items, DateTime now) {
    if (items.isEmpty) return items;
    final newest = items.first.createdAt;
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(newest.year, newest.month, newest.day)).inDays;
    if (days == 0) return items;
    return [
      for (final a in items)
        Activity(
          id: a.id,
          counterparty: a.counterparty,
          kind: a.kind,
          direction: a.direction,
          amount: a.amount,
          status: a.status,
          createdAt: DateTime(
            a.createdAt.year,
            a.createdAt.month,
            a.createdAt.day + days,
            a.createdAt.hour,
            a.createdAt.minute,
          ),
        ),
    ];
  }
}
