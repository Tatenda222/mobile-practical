import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../core/formatters.dart';
import '../../domain/models.dart';
import '../common/presenters.dart';

/// One activity item. Const-constructible and free of controllers so the
/// 1,000-row list can build rows cheaply.
class ActivityRow extends StatelessWidget {
  const ActivityRow({super.key, required this.activity, required this.now});

  final Activity activity;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final a = activity;
    final received = a.direction == ActivityDirection.received;
    final amount = Formatters.amount(a.amount.minorUnits);
    final date = Formatters.activityDate(a.createdAt, now);
    final status = Formatters.activityStatus(a.status);
    return ListRow(
      title: a.counterparty,
      subtitle: date,
      leading: WmAvatar(initials: Formatters.initials(a.counterparty), icon: Presenters.activityIcon(a.kind)),
      trailing: AmountDisplay(
        currency: a.amount.currency,
        formatted: amount,
        size: AmountSize.body,
        prefix: received ? '+' : '',
        color: received ? c.success : c.textPrimary,
      ),
      trailingBelow: a.status == ActivityStatus.paid
          ? null // "Paid" is the normal case: only call out the exceptions.
          : StatusChip(label: status, tone: Presenters.activityTone(a.status)),
      semanticLabel:
          '${received ? 'Received from' : 'Sent to'} ${a.counterparty}, '
          '${a.amount.currency} $amount, $status, $date',
    );
  }
}
