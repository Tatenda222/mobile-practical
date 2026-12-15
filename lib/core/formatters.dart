import '../domain/models.dart';

/// All display formatting lives here so screens stay free of it and the
/// rules are unit tested in one place (test/core/formatters_test.dart).
abstract final class Formatters {
  /// 124050 -> "1,240.50". Minor units, two decimals, comma thousands.
  static String amount(int minorUnits) {
    final negative = minorUnits < 0;
    final abs = minorUnits.abs();
    final whole = abs ~/ 100;
    final cents = (abs % 100).toString().padLeft(2, '0');
    final digits = whole.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return '${negative ? '-' : ''}$buf.$cents';
  }

  /// Money(124050, 'USD') -> "USD 1,240.50".
  static String money(Money m) => '${m.currency} ${amount(m.minorUnits)}';

  /// "•••• 4417".
  static String maskedLast4(String last4) => '•••• $last4';

  /// "•••• •••• •••• 4417".
  static String maskedPan(String last4) => '•••• •••• •••• $last4';

  /// "4000123456784417" -> "4000 1234 5678 4417".
  static String groupedPan(String pan) {
    final digits = pan.replaceAll(RegExp(r'\D'), '');
    final parts = <String>[];
    for (var i = 0; i < digits.length; i += 4) {
      parts.add(digits.substring(i, i + 4 > digits.length ? digits.length : i + 4));
    }
    return parts.join(' ');
  }

  /// "Rudo Moyo" -> "RM". "Tariro M." -> "TM". Ignores extra names.
  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '';
    final first = words.first[0];
    final last = words.length > 1 ? words.last[0] : '';
    return (first + last).toUpperCase();
  }

  /// "Good morning" before 12:00, "Good afternoon" before 17:00, then
  /// "Good evening".
  static String greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  static String _hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// "Today, 08:12", "Yesterday, 17:40", "3 Dec, 09:05", "3 Dec 2025".
  static String activityDate(DateTime t, DateTime now) {
    final day = DateTime(t.year, t.month, t.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today, ${_hm(t)}';
    if (diff == 1) return 'Yesterday, ${_hm(t)}';
    if (t.year == now.year) return '${t.day} ${_months[t.month - 1]}, ${_hm(t)}';
    return '${t.day} ${_months[t.month - 1]} ${t.year}';
  }

  /// "Updated just now", "Updated 5 min ago", "Updated at 08:12".
  static String updatedAgo(DateTime loadedAt, DateTime now) {
    final d = now.difference(loadedAt);
    if (d.inSeconds < 60) return 'Updated just now';
    if (d.inMinutes < 60) return 'Updated ${d.inMinutes} min ago';
    return 'Updated at ${_hm(loadedAt)}';
  }

  /// 42 seconds -> "0:42". 75 -> "1:15".
  static String countdown(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  /// "1.2 MB", "850 KB".
  static String fileSize(int bytes) {
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / 1024).ceil()} KB';
  }

  static String activityStatus(ActivityStatus s) => switch (s) {
    ActivityStatus.pending => 'Pending',
    ActivityStatus.paid => 'Paid',
    ActivityStatus.failed => 'Failed',
    ActivityStatus.cancelled => 'Cancelled',
  };

  static String walletName(WalletProvider p) => switch (p) {
    WalletProvider.apple => 'Apple Wallet',
    WalletProvider.google => 'Google Wallet',
  };
}
