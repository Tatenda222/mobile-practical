import 'package:flutter/foundation.dart';

import '../../data/dashboard_repository.dart';
import '../../domain/models.dart';

sealed class DashboardViewState {
  const DashboardViewState();
}

class DashboardLoading extends DashboardViewState {
  const DashboardLoading();
}

class DashboardLoaded extends DashboardViewState {
  const DashboardLoaded(this.data);

  final DashboardData data;
}

class DashboardFailed extends DashboardViewState {
  const DashboardFailed();
}

/// Loads the dashboard and holds its state. Shared by the Home and
/// Activity tabs so the 1,000 items are parsed once.
///
/// Pull to refresh keeps the current data on screen while reloading; if
/// the refresh fails, the old data stays and [refreshFailed] is set so the
/// screen can say so without wiping what the customer was reading.
class DashboardController extends ChangeNotifier {
  DashboardController(this._repo);

  final DashboardRepository _repo;

  DashboardViewState _state = const DashboardLoading();
  bool _refreshFailed = false;
  int _generation = 0;

  DashboardViewState get state => _state;
  bool get refreshFailed => _refreshFailed;

  DashboardData? get data => switch (_state) {
    DashboardLoaded(:final data) => data,
    _ => null,
  };

  /// First load, or "Try again" from the error state: shows skeletons.
  Future<void> load() async {
    final gen = ++_generation;
    _state = const DashboardLoading();
    _refreshFailed = false;
    notifyListeners();
    await _fetch(gen, keepOnError: false);
  }

  /// Pull to refresh: keeps showing current data.
  Future<void> refresh() async {
    if (_state is! DashboardLoaded) return load();
    final gen = ++_generation;
    await _fetch(gen, keepOnError: true);
  }

  Future<void> _fetch(int gen, {required bool keepOnError}) async {
    try {
      final data = await _repo.load();
      if (gen != _generation) return; // a newer request won
      _state = DashboardLoaded(data);
      _refreshFailed = false;
    } on Exception {
      if (gen != _generation) return;
      if (keepOnError) {
        _refreshFailed = true;
      } else {
        _state = const DashboardFailed();
      }
    }
    notifyListeners();
  }

  void dismissRefreshError() {
    if (!_refreshFailed) return;
    _refreshFailed = false;
    notifyListeners();
  }
}
