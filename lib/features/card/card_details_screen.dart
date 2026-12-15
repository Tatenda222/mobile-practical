import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/account_state.dart';
import '../../app/dependencies.dart';
import '../../core/formatters.dart';
import '../../domain/models.dart';
import '../dashboard/dashboard_controller.dart';
import '../wallet/wallet_flow.dart';
import 'card_reveal_controller.dart';

/// Cards tab: the same screen without a back button, fed by the dashboard.
class CardTab extends StatelessWidget {
  const CardTab({super.key, required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => switch (controller.state) {
        DashboardLoaded(:final data) => CardDetailsScreen(card: data.card, customer: data.customer, showBack: false),
        DashboardFailed() => Center(
          child: StateView.error(
            title: "We couldn't load your card",
            message: 'Check your connection and try again.',
            onAction: controller.load,
          ),
        ),
        DashboardLoading() => const SafeArea(
          child: SkeletonScope(
            label: 'Loading your card',
            child: Padding(
              padding: EdgeInsets.all(WmSpace.screen),
              child: Column(
                children: [
                  Skeleton(height: 200, radius: WmRadius.card),
                  SizedBox(height: WmSpace.x24),
                  Skeleton(height: 52, radius: WmRadius.pill),
                ],
              ),
            ),
          ),
        ),
      },
    );
  }
}

/// Screen 2.
class CardDetailsScreen extends StatefulWidget {
  const CardDetailsScreen({super.key, required this.card, required this.customer, this.showBack = true});

  final PaymentCard card;
  final Customer customer;
  final bool showBack;

  static Future<void> push(BuildContext context, PaymentCard card, Customer customer) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CardDetailsScreen(card: card, customer: customer),
    ),
  );

  @override
  State<CardDetailsScreen> createState() => _CardDetailsScreenState();
}

class _CardDetailsScreenState extends State<CardDetailsScreen> {
  late final CardRevealController _reveal;
  late final AppLifecycleListener _lifecycle;
  bool _contactless = true;
  bool _online = true;

  @override
  void initState() {
    super.initState();
    final deps = AppScope.of(context);
    _reveal = CardRevealController(authenticator: deps.authenticator, cards: deps.account.cards);
    // Leaving the app (app switcher, home, lock) hides details at once.
    _lifecycle = AppLifecycleListener(onInactive: _reveal.hide, onHide: _reveal.hide);
  }

  @override
  void deactivate() {
    // Switching tab or navigating away also hides them.
    _reveal.hide();
    super.deactivate();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _reveal.dispose();
    super.dispose();
  }

  Future<void> _toggleFreeze(AccountState account) async {
    final freeze = !account.cardFrozen;
    await account.setFrozen(freeze);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(freeze ? 'Card frozen. Payments will be declined.' : 'Card unfrozen'),
          action: SnackBarAction(label: 'Undo', onPressed: () => account.setFrozen(!freeze)),
        ),
      );
  }

  void _showLimits() {
    final card = widget.card;
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Card limits', style: WmType.title.copyWith(color: context.wm.textPrimary)),
              ),
              const SizedBox(height: WmSpace.x16),
              ListRow(
                title: 'Daily spending',
                trailing: AmountDisplay(
                  currency: card.dailyLimit.currency,
                  formatted: Formatters.amount(card.dailyLimit.minorUnits),
                  size: AmountSize.body,
                ),
              ),
              ListRow(
                title: 'Monthly spending',
                trailing: AmountDisplay(
                  currency: card.monthlyLimit.currency,
                  formatted: Formatters.amount(card.monthlyLimit.minorUnits),
                  size: AmountSize.body,
                ),
              ),
              const SizedBox(height: WmSpace.x8),
              const InfoNote(icon: WmIcons.info, text: 'To change your limits, contact Wiremit support.'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final account = deps.account;
    final card = widget.card;
    final c = context.wm;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: widget.showBack
            ? WmIconButton(icon: WmIcons.back, semanticLabel: 'Back', onPressed: () => Navigator.of(context).maybePop())
            : null,
        title: Padding(
          padding: EdgeInsets.only(left: widget.showBack ? 0 : WmSpace.screen),
          child: const Text('Your card'),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([_reveal, account, deps.debug]),
        builder: (context, _) {
          final frozen = account.cardFrozen;
          final wallet = account.walletStatus;
          final secrets = _reveal.secrets;
          return ListView(
            padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x8, WmSpace.screen, WmSpace.x32),
            children: [
              CardArt(
                numberText: secrets != null ? Formatters.groupedPan(secrets.pan) : Formatters.maskedPan(card.last4),
                holderName: card.holderName,
                expiry: card.expiry,
                network: card.network,
                frozen: frozen,
                footer: secrets == null
                    ? null
                    : Text('CVV ${secrets.cvv}', style: WmType.caption.copyWith(color: c.onCardFace)),
              ),
              if (_reveal.isRevealed) ...[
                const SizedBox(height: WmSpace.x12),
                _RevealCountdown(
                  secondsLeft: _reveal.secondsLeft,
                  total: _reveal.revealFor.inSeconds,
                  onHide: _reveal.hide,
                ),
              ],
              if (_reveal.message != null) ...[
                const SizedBox(height: WmSpace.x12),
                Semantics(
                  liveRegion: true,
                  child: Text(_reveal.message!, style: WmType.caption.copyWith(color: c.error)),
                ),
              ],
              const SizedBox(height: WmSpace.x16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CardAction(
                    icon: WmIcons.snowflake,
                    label: frozen ? 'Unfreeze' : 'Freeze',
                    onTap: () => _toggleFreeze(account),
                  ),
                  _CardAction(
                    icon: _reveal.isRevealed ? WmIcons.eyeOff : WmIcons.eye,
                    label: _reveal.isRevealed ? 'Hide details' : 'Show details',
                    busy: _reveal.isBusy,
                    onTap: _reveal.isRevealed ? _reveal.hide : () => _reveal.reveal(card.id),
                  ),
                  _CardAction(icon: WmIcons.sliders, label: 'Limits', onTap: _showLimits),
                ],
              ),
              const SizedBox(height: WmSpace.x24),
              _WalletSection(card: card, customer: widget.customer, wallet: wallet, frozen: frozen),
              const SizedBox(height: WmSpace.x24),
              Text('CARD', style: WmType.caption.copyWith(color: c.textSecondary, letterSpacing: 1.2)),
              ListRow(
                title: 'Status',
                trailing: StatusChip(
                  label: frozen ? 'Frozen' : 'Active',
                  tone: frozen ? StatusTone.warning : StatusTone.success,
                ),
              ),
              _SwitchRow(
                label: 'Contactless payments',
                value: _contactless && !frozen,
                onChanged: frozen ? null : (v) => setState(() => _contactless = v),
              ),
              _SwitchRow(
                label: 'Online payments',
                value: _online && !frozen,
                onChanged: frozen ? null : (v) => setState(() => _online = v),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WalletSection extends StatelessWidget {
  const _WalletSection({required this.card, required this.customer, required this.wallet, required this.frozen});

  final PaymentCard card;
  final Customer customer;
  final WalletStatus wallet;
  final bool frozen;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final platform = deps.walletPlatform;
    final c = context.wm;

    // Already added: confirm it, and don't offer to add it again.
    if (wallet.isAdded) {
      return Container(
        padding: const EdgeInsets.all(WmSpace.x12),
        decoration: BoxDecoration(color: c.tint(c.success), borderRadius: WmRadius.cardAll),
        child: Row(
          children: [
            WmIcon(WmIcons.check, color: c.success),
            const SizedBox(width: WmSpace.x12),
            Expanded(
              child: Text(
                'In ${Formatters.walletName(wallet.provider!)}. Pay with your phone wherever you see the contactless symbol.',
                style: WmType.caption.copyWith(color: c.textPrimary),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        WalletButton(brand: platform.brand, onPressed: frozen ? null : () => WalletFlow.start(context, card, customer)),
        const SizedBox(height: WmSpace.x8),
        Text(
          frozen ? 'Unfreeze your card to add it to ${platform.walletName}.' : platform.otherPlatformHint,
          textAlign: TextAlign.center,
          style: WmType.caption.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({required this.icon, required this.label, required this.onTap, this.busy = false});

  final WmIcons icon;
  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: busy ? null : onTap,
          borderRadius: WmRadius.cardAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: WmSpace.x4),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: c.surfaceMuted, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: busy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: c.textPrimary),
                        )
                      : WmIcon(icon),
                ),
                const SizedBox(height: WmSpace.x8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: WmType.caption.copyWith(color: c.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RevealCountdown extends StatefulWidget {
  const _RevealCountdown({required this.secondsLeft, required this.total, required this.onHide});

  final int secondsLeft;
  final int total;
  final VoidCallback onHide;

  @override
  State<_RevealCountdown> createState() => _RevealCountdownState();
}

class _RevealCountdownState extends State<_RevealCountdown> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Card details shown. They will hide in ${widget.total} seconds.',
        TextDirection.ltr,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hiding in ${Formatters.countdown(widget.secondsLeft)}',
                style: WmType.caption.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: WmSpace.x4),
              ClipRRect(
                borderRadius: WmRadius.pillAll,
                child: LinearProgressIndicator(value: widget.secondsLeft / widget.total, minHeight: 4),
              ),
            ],
          ),
        ),
        const SizedBox(width: WmSpace.x8),
        WmButton.text(label: 'Hide now', onPressed: widget.onHide),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: ListRow(
        title: label,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        trailing: Switch(value: value, onChanged: onChanged),
      ),
    );
  }
}
