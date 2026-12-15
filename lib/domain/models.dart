import 'package:flutter/foundation.dart';

/// Money in minor units (cents). Never a double: 0.1 + 0.2 is not 0.3.
@immutable
class Money {
  const Money(this.minorUnits, this.currency);

  final int minorUnits;
  final String currency;

  @override
  bool operator ==(Object other) => other is Money && other.minorUnits == minorUnits && other.currency == currency;

  @override
  int get hashCode => Object.hash(minorUnits, currency);

  @override
  String toString() => 'Money($minorUnits $currency)';
}

@immutable
class Customer {
  const Customer({required this.firstName, required this.lastName, required this.maskedPhone});

  final String firstName;
  final String lastName;

  /// Already masked at the data layer ("+263 77 *** 4567"). The full
  /// number never reaches the UI.
  final String maskedPhone;

  String get fullName => '$firstName $lastName';
}

enum CardStatus { active, frozen }

/// The card as the dashboard and card screens see it. Holds only the last
/// four digits: the full number lives in [CardSecrets], fetched after
/// biometrics and dropped again when hidden.
@immutable
class PaymentCard {
  const PaymentCard({
    required this.id,
    required this.productName,
    required this.network,
    required this.last4,
    required this.expiry,
    required this.holderName,
    required this.status,
    required this.dailyLimit,
    required this.monthlyLimit,
  });

  final String id;
  final String productName;
  final String network;
  final String last4;

  /// "08/29".
  final String expiry;
  final String holderName;
  final CardStatus status;
  final Money dailyLimit;
  final Money monthlyLimit;

  PaymentCard copyWith({CardStatus? status}) => PaymentCard(
    id: id,
    productName: productName,
    network: network,
    last4: last4,
    expiry: expiry,
    holderName: holderName,
    status: status ?? this.status,
    dailyLimit: dailyLimit,
    monthlyLimit: monthlyLimit,
  );

  /// Never print card data, even in debug logs.
  @override
  String toString() => 'PaymentCard(id: $id, last4: ****)';
}

/// Sensitive card details, only in memory while "Show details" is on.
class CardSecrets {
  CardSecrets({required this.pan, required this.cvv});

  final String pan;
  final String cvv;

  @override
  String toString() => 'CardSecrets(<redacted>)';
}

enum ActivityStatus { pending, paid, failed, cancelled }

enum ActivityDirection { sent, received }

enum ActivityKind { transfer, airtime, electricity, schoolFees, cardPayment }

@immutable
class Activity {
  const Activity({
    required this.id,
    required this.counterparty,
    required this.kind,
    required this.direction,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String counterparty;
  final ActivityKind kind;
  final ActivityDirection direction;
  final Money amount;
  final ActivityStatus status;
  final DateTime createdAt;
}

@immutable
class DashboardData {
  const DashboardData({
    required this.customer,
    required this.balance,
    required this.card,
    required this.activity,
    required this.loadedAt,
  });

  final Customer customer;
  final Money balance;
  final PaymentCard card;

  /// Newest first.
  final List<Activity> activity;
  final DateTime loadedAt;
}

enum IdentityStatus { notStarted, inReview, verified }

enum WalletProvider { apple, google }

/// Where the card is provisioned. Null provider means not in any wallet.
@immutable
class WalletStatus {
  const WalletStatus.notAdded() : provider = null;
  const WalletStatus.added(WalletProvider this.provider);

  final WalletProvider? provider;

  bool get isAdded => provider != null;
}
