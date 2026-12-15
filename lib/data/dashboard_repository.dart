import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/debug_settings.dart';
import '../domain/models.dart';
import 'dashboard_dto.dart';

class DashboardLoadException implements Exception {
  const DashboardLoadException(this.reason);

  final String reason;

  @override
  String toString() => 'DashboardLoadException($reason)';
}

/// What the dashboard needs. The screen depends on this interface; the
/// app wires in the asset-backed mock, and tests use a fake.
abstract interface class DashboardRepository {
  Future<DashboardData> load();
}

/// Reads the bundled JSON, waits [delay] to feel like a network call,
/// parses on a background isolate and maps DTOs to domain models.
class AssetDashboardRepository implements DashboardRepository {
  AssetDashboardRepository({
    required this.debug,
    AssetBundle? bundle,
    this.delay = const Duration(milliseconds: 1200),
    DateTime Function()? clock,
  }) : _bundle = bundle ?? rootBundle,
       _clock = clock ?? DateTime.now;

  static const assetPath = 'assets/data/dashboard.json';

  final DebugSettings debug;
  final AssetBundle _bundle;
  final Duration delay;
  final DateTime Function() _clock;

  @override
  Future<DashboardData> load() async {
    await Future<void>.delayed(delay);
    if (debug.dashboardFails) {
      throw const DashboardLoadException('Debug switch: dashboard fails');
    }
    try {
      final raw = await _bundle.loadString(assetPath, cache: false);
      // 1,000 items is ~225 KB of JSON. Decoding it on the UI isolate
      // costs a visible frame on low-end phones, so do it on another one.
      final dto = await compute(_parse, raw);
      final data = DashboardMapper.toDomain(dto, now: _clock());
      if (!debug.emptyActivity) return data;
      return DashboardData(
        customer: data.customer,
        balance: data.balance,
        card: data.card,
        activity: const [],
        loadedAt: data.loadedAt,
      );
    } on FormatException catch (e) {
      throw DashboardLoadException('Bad data: ${e.message}');
    }
  }
}

DashboardDto _parse(String raw) => DashboardDto.fromJson(jsonDecode(raw) as Map<String, dynamic>);
