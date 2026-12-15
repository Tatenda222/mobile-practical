import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../app/account_state.dart';
import '../../core/validators.dart';
import '../../data/wallet_repository.dart';
import '../../domain/models.dart';

enum WalletPhase { checking, confirm, adding, added, failed }

enum WalletFailure { notEligible, tooManyAttempts }

/// The add-to-wallet flow as a state machine, so the screen only renders
/// [phase]. Rules:
/// * eligibility is checked first (don't make someone type a code for a
///   card that can't be added)
/// * any 6 digits are accepted except 000000 (mock)
/// * 3 wrong codes end the flow
/// * "Resend" unlocks after [resendAfter]
class WalletFlowController extends ChangeNotifier {
  WalletFlowController({
    required this.card,
    required this.provider,
    required this.repo,
    required this.account,
    this.maxAttempts = 3,
    this.resendAfter = const Duration(seconds: 30),
    this.addingStepDelay = const Duration(milliseconds: 800),
  });

  final PaymentCard card;
  final WalletProvider provider;
  final WalletRepository repo;
  final AccountState account;
  final int maxAttempts;
  final Duration resendAfter;
  final Duration addingStepDelay;

  WalletPhase _phase = WalletPhase.checking;
  WalletFailure? _failure;
  String _code = '';
  bool _terms = false;
  bool _verifying = false;
  late int _attemptsLeft = maxAttempts;
  String? _codeError;
  int _resendIn = 0;
  int _addingStep = 0;
  Timer? _resendTimer;
  bool _disposed = false;

  WalletPhase get phase => _phase;
  WalletFailure? get failure => _failure;
  String get code => _code;
  bool get termsAccepted => _terms;
  bool get verifying => _verifying;
  int get attemptsLeft => _attemptsLeft;
  String? get codeError => _codeError;
  int get resendInSeconds => _resendIn;
  bool get canResend => _resendIn == 0 && !_verifying;

  /// 0..2 while adding: checking code, securing card, adding to wallet.
  int get addingStep => _addingStep;

  bool get canSubmit => Validators.isCompleteOtp(_code) && _terms && !_verifying;

  Future<void> start() async {
    final eligibility = await repo.checkEligibility(card.id, provider);
    if (_disposed) return;
    if (eligibility == Eligibility.notEligible) {
      return _fail(WalletFailure.notEligible);
    }
    await repo.sendCode(card.id);
    if (_disposed) return;
    _phase = WalletPhase.confirm;
    _startResendTimer();
    _notify();
  }

  void setCode(String v) {
    _code = v;
    // Clear the error as soon as they start correcting it.
    if (_codeError != null && v.length < Validators.otpLength) _codeError = null;
    _notify();
  }

  void setTerms(bool v) {
    _terms = v;
    _notify();
  }

  Future<void> resend() async {
    if (!canResend) return;
    _code = '';
    _codeError = null;
    _resendIn = resendAfter.inSeconds;
    _notify();
    await repo.sendCode(card.id);
    _startResendTimer();
  }

  Future<void> verify() async {
    if (!canSubmit) return;
    _verifying = true;
    _codeError = null;
    _notify();

    final result = await repo.verifyCode(_code);
    if (_disposed) return;
    _verifying = false;

    if (result == CodeCheck.rejected) {
      _attemptsLeft--;
      _code = '';
      if (_attemptsLeft <= 0) return _fail(WalletFailure.tooManyAttempts);
      _codeError = _attemptsLeft == 1
          ? "That code didn't match. 1 attempt left."
          : "That code didn't match. $_attemptsLeft attempts left.";
      _notify();
      return;
    }

    _resendTimer?.cancel();
    _phase = WalletPhase.adding;
    _addingStep = 0;
    _notify();
    for (var step = 1; step <= 2; step++) {
      await Future<void>.delayed(addingStepDelay);
      if (_disposed) return;
      _addingStep = step;
      _notify();
    }
    await Future<void>.delayed(addingStepDelay);
    if (_disposed) return;
    await account.provision(card.id, provider);
    _phase = WalletPhase.added;
    _notify();
  }

  void _fail(WalletFailure f) {
    _resendTimer?.cancel();
    _failure = f;
    _phase = WalletPhase.failed;
    _notify();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _resendIn = resendAfter.inSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      _resendIn--;
      if (_resendIn <= 0) {
        _resendIn = 0;
        t.cancel();
      }
      _notify();
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _resendTimer?.cancel();
    super.dispose();
  }
}
