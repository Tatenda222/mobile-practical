import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/card_repository.dart';
import '../../domain/models.dart';
import '../../services/biometrics.dart';
import '../../services/secure_screen.dart';

/// "Show details": ask for biometrics or passcode, show the full number
/// and CVV for [revealFor], then hide them again. Also hides immediately
/// when the app leaves the foreground ([hide] is called by the screen's
/// lifecycle listener).
class CardRevealController extends ChangeNotifier {
  CardRevealController({
    required this.authenticator,
    required this.cards,
    this.revealFor = const Duration(seconds: 30),
  });

  final Authenticator authenticator;
  final CardRepository cards;
  final Duration revealFor;

  CardSecrets? _secrets;
  int _secondsLeft = 0;
  bool _busy = false;
  String? _message;
  Timer? _timer;

  CardSecrets? get secrets => _secrets;
  bool get isRevealed => _secrets != null;
  bool get isBusy => _busy;
  int get secondsLeft => _secondsLeft;

  /// Why the last attempt didn't reveal (null after cancel: no nagging).
  String? get message => _message;

  Future<void> reveal(String cardId) async {
    if (_busy || isRevealed) return;
    _busy = true;
    _message = null;
    notifyListeners();

    final outcome = await authenticator.authenticate('Confirm it’s you to see your card details');
    if (outcome != AuthOutcome.success) {
      _busy = false;
      _message = switch (outcome) {
        AuthOutcome.notAvailable => 'Set up a screen lock on this phone to see your card details.',
        AuthOutcome.lockedOut => 'Too many attempts. Unlock your phone, then try again.',
        AuthOutcome.failed => "We couldn't confirm it’s you. Try again.",
        _ => null,
      };
      notifyListeners();
      return;
    }

    await SecureScreen.set(true);
    _secrets = await cards.fetchSecrets(cardId);
    _busy = false;
    _secondsLeft = revealFor.inSeconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _secondsLeft--;
      if (_secondsLeft <= 0) {
        hide();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void hide() {
    _timer?.cancel();
    _timer = null;
    final wasRevealed = _secrets != null;
    _secrets = null;
    _secondsLeft = 0;
    if (wasRevealed) {
      SecureScreen.set(false);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_secrets != null) SecureScreen.set(false);
    _secrets = null;
    super.dispose();
  }
}
