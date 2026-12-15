import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

enum AuthOutcome {
  success,

  /// The customer cancelled the prompt. Not an error: say nothing loud.
  cancelled,

  /// No screen lock / biometrics set up on this device.
  notAvailable,

  /// Too many attempts; the OS has locked biometrics for a while.
  lockedOut,
  failed,
}

/// "Prove it's you" before showing card details. Biometrics with the
/// device passcode as fallback (`biometricOnly: false`).
abstract interface class Authenticator {
  Future<AuthOutcome> authenticate(String reason);
}

class LocalAuthAuthenticator implements Authenticator {
  LocalAuthAuthenticator([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    try {
      if (!await _auth.isDeviceSupported()) return AuthOutcome.notAvailable;
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        // Card details are sensitive: Android asks for explicit confirmation.
        sensitiveTransaction: true,
      );
      return ok ? AuthOutcome.success : AuthOutcome.cancelled;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.userRequestedFallback => AuthOutcome.cancelled,
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware => AuthOutcome.notAvailable,
        LocalAuthExceptionCode.temporaryLockout || LocalAuthExceptionCode.biometricLockout => AuthOutcome.lockedOut,
        _ => AuthOutcome.failed,
      };
    }
  }
}

/// Browsers have no biometric API for apps like this, so the Chrome
/// preview stands in a clearly labelled confirmation dialog. Never used on
/// Android or iOS.
class WebPreviewAuthenticator implements Authenticator {
  WebPreviewAuthenticator(this.navigatorKey);

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    final context = navigatorKey.currentContext;
    if (context == null) return AuthOutcome.failed;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm it’s you'),
        content: Text(
          '$reason\n\nWeb preview only: on a phone this is '
          'your fingerprint, face or device passcode.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
        ],
      ),
    );
    return ok == true ? AuthOutcome.success : AuthOutcome.cancelled;
  }
}
