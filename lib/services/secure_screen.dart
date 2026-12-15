import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android: toggles FLAG_SECURE while card details are visible, so they
/// can't be screenshotted, screen recorded or shown in the Recents
/// thumbnail. iOS has no equivalent flag; there the app-wide privacy
/// cover (see PrivacyCover) hides the app-switcher snapshot instead.
class SecureScreen {
  static const _channel = MethodChannel('com.wiremit.practical/secure_screen');

  static Future<void> set(bool secure) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('setSecure', secure);
    } on MissingPluginException {
      // Widget tests and other hosts: nothing to protect.
    }
  }
}
