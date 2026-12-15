import 'package:wm_ui/wm_ui.dart';

import '../../core/formatters.dart';
import '../../domain/models.dart';

/// Domain -> design-language mappings, shared by every screen so a status
/// always looks the same wherever it appears.
abstract final class Presenters {
  static StatusTone activityTone(ActivityStatus s) => switch (s) {
    ActivityStatus.pending => StatusTone.warning,
    ActivityStatus.paid => StatusTone.success,
    ActivityStatus.failed => StatusTone.error,
    ActivityStatus.cancelled => StatusTone.cancelled,
  };

  static WmIcons? activityIcon(ActivityKind k) => switch (k) {
    ActivityKind.transfer => null, // initials avatar instead
    ActivityKind.airtime => WmIcons.phone,
    ActivityKind.electricity => WmIcons.sun,
    ActivityKind.schoolFees => WmIcons.document,
    ActivityKind.cardPayment => WmIcons.card,
  };

  /// Chip for the card's wallet / frozen state on dashboard and card tile.
  static StatusChip cardChip({required WalletStatus wallet, required bool frozen}) {
    if (frozen) return const StatusChip(label: 'Frozen', tone: StatusTone.warning, icon: WmIcons.snowflake);
    if (wallet.isAdded) {
      return StatusChip(
        label: 'In ${Formatters.walletName(wallet.provider!)}',
        tone: StatusTone.success,
        icon: WmIcons.check,
      );
    }
    return const StatusChip(label: 'Not in wallet', tone: StatusTone.neutral);
  }

  static String identityLabel(IdentityStatus s) => switch (s) {
    IdentityStatus.notStarted => 'Not started',
    IdentityStatus.inReview => 'In review',
    IdentityStatus.verified => 'Verified',
  };

  static StatusTone identityTone(IdentityStatus s) => switch (s) {
    IdentityStatus.notStarted => StatusTone.neutral,
    IdentityStatus.inReview => StatusTone.warning,
    IdentityStatus.verified => StatusTone.success,
  };
}
