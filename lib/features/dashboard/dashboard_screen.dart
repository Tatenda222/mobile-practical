import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../../core/formatters.dart';
import '../../domain/models.dart';
import '../activity/activity_row.dart';
import '../card/card_details_screen.dart';
import '../common/presenters.dart';
import '../identity/identity_flow.dart';
import '../shell/home_shell.dart';
import 'dashboard_controller.dart';

/// Screen 1. Everything comes from [DashboardController] and AccountState;
/// this widget only lays it out.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.controller});

  final DashboardController controller;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    super.dispose();
  }

  /// A failed pull-to-refresh keeps the old data and says so quietly.
  void _onChange() {
    if (!widget.controller.refreshFailed) return;
    widget.controller.dismissRefreshError();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Couldn't refresh. Showing your last update.")));
  }

  Future<void> _refresh() async {
    AppScope.of(context).account.refresh();
    await widget.controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.controller, deps.account, deps.settings]),
        builder: (context, _) {
          final state = widget.controller.state;
          return RefreshIndicator(
            onRefresh: _refresh,
            color: context.wm.primary,
            child: switch (state) {
              DashboardLoading() => const _DashboardSkeleton(),
              DashboardFailed() => _DashboardError(onRetry: widget.controller.load),
              DashboardLoaded(:final data) => _DashboardBody(data: data),
            },
          );
        },
      ),
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final account = deps.account;
    final settings = deps.settings;
    final c = context.wm;
    final now = DateTime.now();
    final recent = data.activity.take(4).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x16, WmSpace.screen, WmSpace.x32),
      children: [
        _Header(customer: data.customer, now: now),
        const SizedBox(height: WmSpace.x24),
        _BalanceCard(
          balance: data.balance,
          hidden: settings.hideBalance,
          updated: Formatters.updatedAgo(data.loadedAt, now),
          onToggle: () => settings.setHideBalance(!settings.hideBalance),
        ),
        const SizedBox(height: WmSpace.x16),
        _IdentityBanner(status: account.identityStatus),
        const SizedBox(height: WmSpace.x24),
        SectionHeader(
          title: 'Your card',
          actionLabel: 'Manage',
          onAction: () => CardDetailsScreen.push(context, data.card, data.customer),
        ),
        const SizedBox(height: WmSpace.x8),
        CardTile(
          title: data.card.productName,
          subtitle: Formatters.maskedLast4(data.card.last4),
          trailing: Presenters.cardChip(wallet: account.walletStatus, frozen: account.cardFrozen),
          onTap: () => CardDetailsScreen.push(context, data.card, data.customer),
          semanticLabel:
              '${data.card.productName} ending ${data.card.last4}. '
              '${Presenters.cardChip(wallet: account.walletStatus, frozen: account.cardFrozen).label}. '
              'Opens card details',
        ),
        const SizedBox(height: WmSpace.x24),
        SectionHeader(
          title: 'Recent activity',
          actionLabel: recent.isEmpty ? null : 'See all',
          onAction: () => ShellScope.of(context).selectTab(ShellTab.activity),
        ),
        if (recent.isEmpty)
          const StateView(
            icon: WmIcons.activity,
            title: 'No activity yet',
            message: 'When you send money or pay with your card, it shows up here.',
          )
        else
          for (final a in recent) ActivityRow(activity: a, now: now),
        Padding(
          padding: const EdgeInsets.only(top: WmSpace.x8),
          child: Text(
            'Pull down to refresh',
            textAlign: TextAlign.center,
            style: WmType.caption.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.customer, required this.now});

  final Customer customer;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Row(
      children: [
        WmAvatar(initials: Formatters.initials(customer.fullName)),
        const SizedBox(width: WmSpace.x12),
        Expanded(
          child: Semantics(
            header: true,
            label: '${Formatters.greeting(now)}, ${customer.firstName}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Formatters.greeting(now), style: WmType.caption.copyWith(color: c.textSecondary)),
                Text(customer.firstName, style: WmType.heading.copyWith(color: c.textPrimary)),
              ],
            ),
          ),
        ),
        WmIconButton(
          icon: WmIcons.bell,
          semanticLabel: 'Notifications',
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            builder: (_) => const SafeArea(
              child: StateView(
                icon: WmIcons.bell,
                title: "You're all caught up",
                message: 'Weâ€™ll let you know when money arrives or a payment needs you.',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.hidden, required this.updated, required this.onToggle});

  final Money balance;
  final bool hidden;
  final String updated;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Container(
      padding: const EdgeInsets.fromLTRB(WmSpace.x16, WmSpace.x8, WmSpace.x4, WmSpace.x16),
      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: WmRadius.cardAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Available balance', style: WmType.caption.copyWith(color: c.textSecondary)),
              ),
              WmIconButton(
                icon: hidden ? WmIcons.eye : WmIcons.eyeOff,
                semanticLabel: hidden ? 'Show balance' : 'Hide balance',
                onPressed: onToggle,
              ),
            ],
          ),
          AmountDisplay(
            currency: balance.currency,
            formatted: Formatters.amount(balance.minorUnits),
            hidden: hidden,
            semanticPrefix: 'Available balance',
          ),
          const SizedBox(height: WmSpace.x4),
          Text(updated, style: WmType.caption.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

class _IdentityBanner extends StatelessWidget {
  const _IdentityBanner({required this.status});

  final IdentityStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final (String text, WmIcons icon, Color accent) = switch (status) {
      IdentityStatus.notStarted => ('Verify your identity to unlock your card', WmIcons.shield, c.textPrimary),
      IdentityStatus.inReview => (
        "We're checking your documents. This usually takes a few minutes.",
        WmIcons.info,
        c.warning,
      ),
      IdentityStatus.verified => ('Your identity is verified', WmIcons.shield, c.success),
    };

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: WmSpace.x12, vertical: WmSpace.x8),
      decoration: BoxDecoration(
        color: status == IdentityStatus.notStarted ? c.surface : c.tint(accent),
        borderRadius: WmRadius.cardAll,
        border: Border.all(color: status == IdentityStatus.notStarted ? c.border : Colors.transparent),
      ),
      constraints: const BoxConstraints(minHeight: WmSize.touchTarget + 8),
      child: Row(
        children: [
          WmIcon(icon, color: accent),
          const SizedBox(width: WmSpace.x12),
          Expanded(
            child: Text(text, style: WmType.caption.copyWith(color: c.textPrimary)),
          ),
          const SizedBox(width: WmSpace.x8),
          if (status == IdentityStatus.notStarted)
            Text(
              'Start',
              style: WmType.button.copyWith(
                color: c.primary,
                decoration: TextDecoration.underline,
                decorationColor: c.primary,
              ),
            )
          else
            StatusChip(label: Presenters.identityLabel(status), tone: Presenters.identityTone(status)),
        ],
      ),
    );

    if (status != IdentityStatus.notStarted) {
      return Semantics(
        label: 'Identity: ${Presenters.identityLabel(status)}. $text',
        excludeSemantics: true,
        child: content,
      );
    }
    // The whole banner is the button, not just the small "Start" word.
    return Semantics(
      button: true,
      label: '$text. Start verification',
      excludeSemantics: true,
      child: InkWell(borderRadius: WmRadius.cardAll, onTap: () => IdentityFlow.start(context), child: content),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return SkeletonScope(
      label: 'Loading your account',
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x16, WmSpace.screen, WmSpace.x32),
        children: [
          const Row(
            children: [
              Skeleton(width: 40, height: 40, radius: 20),
              SizedBox(width: WmSpace.x12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Skeleton(width: 90, height: 12),
                  SizedBox(height: WmSpace.x8),
                  Skeleton(width: 60, height: 16),
                ],
              ),
            ],
          ),
          const SizedBox(height: WmSpace.x24),
          Container(
            padding: const EdgeInsets.all(WmSpace.x16),
            decoration: BoxDecoration(
              border: Border.all(color: c.divider),
              borderRadius: WmRadius.cardAll,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: 110, height: 12),
                SizedBox(height: WmSpace.x12),
                Skeleton(width: 200, height: 32),
                SizedBox(height: WmSpace.x12),
                Skeleton(width: 90, height: 12),
              ],
            ),
          ),
          const SizedBox(height: WmSpace.x16),
          const Skeleton(height: 56, radius: WmRadius.card),
          const SizedBox(height: WmSpace.x24),
          const Skeleton(width: 100, height: 16),
          const SizedBox(height: WmSpace.x12),
          const Skeleton(height: 62, radius: WmRadius.card),
          const SizedBox(height: WmSpace.x24),
          const Skeleton(width: 130, height: 16),
          for (var i = 0; i < 4; i++)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: WmSpace.x12),
              child: Row(
                children: [
                  Skeleton(width: 40, height: 40, radius: 20),
                  SizedBox(width: WmSpace.x12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Skeleton(width: 120, height: 14),
                        SizedBox(height: WmSpace.x8),
                        Skeleton(width: 80, height: 12),
                      ],
                    ),
                  ),
                  Skeleton(width: 70, height: 14),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // Scrollable so pull to refresh works from the error state too.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: StateView.error(
              title: "We couldn't load your account",
              message: 'Your money is safe. Check your connection and try again.',
              onAction: onRetry,
            ),
          ),
        ),
      ),
    );
  }
}
