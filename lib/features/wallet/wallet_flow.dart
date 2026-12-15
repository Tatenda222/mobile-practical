import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../../core/formatters.dart';
import '../../domain/models.dart';
import '../common/result_layout.dart';
import '../identity/identity_flow.dart';
import 'wallet_flow_controller.dart';

/// Flow A: Card details > Confirm (3) > Adding > Card added | Failed.
/// One route whose body follows the controller's phase, so Back always
/// leaves the whole flow and a half-finished flow can't be resumed.
class WalletFlow extends StatefulWidget {
  const WalletFlow({super.key, required this.card, required this.customer});

  final PaymentCard card;
  final Customer customer;

  static Future<void> start(BuildContext context, PaymentCard card, Customer customer) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WalletFlow(card: card, customer: customer),
      fullscreenDialog: true,
    ),
  );

  @override
  State<WalletFlow> createState() => _WalletFlowState();
}

class _WalletFlowState extends State<WalletFlow> {
  late final WalletFlowController _c;
  WalletPhase? _announced;

  @override
  void initState() {
    super.initState();
    final deps = AppScope.of(context);
    _c = WalletFlowController(
      card: widget.card,
      provider: deps.walletPlatform.provider,
      repo: deps.wallet,
      account: deps.account,
    )..addListener(_onPhase);
    _c.start();
  }

  void _onPhase() {
    if (_c.phase == _announced) return;
    _announced = _c.phase;
    final name = Formatters.walletName(_c.provider);
    final msg = switch (_c.phase) {
      WalletPhase.adding => 'Adding your card to $name',
      WalletPhase.added => 'Card added to $name',
      WalletPhase.failed => 'Card not added',
      _ => null,
    };
    if (_c.phase == WalletPhase.added) HapticFeedback.mediumImpact();
    if (msg != null) SemanticsService.sendAnnouncement(View.of(context), msg, TextDirection.ltr);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  /// Back to the dashboard, which now shows "In Google Wallet".
  void _done() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final name = Formatters.walletName(_c.provider);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final busy = _c.phase == WalletPhase.adding;
        return PopScope(
          // Don't let a stray back gesture abandon a card mid-provisioning.
          canPop: !busy,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: busy || _c.phase == WalletPhase.added
                  ? null
                  : WmIconButton(icon: WmIcons.back, semanticLabel: 'Cancel and go back', onPressed: _close),
              title: Padding(
                // With no back button the title would touch the edge.
                padding: EdgeInsets.only(left: busy || _c.phase == WalletPhase.added ? WmSpace.screen : 0),
                child: Text('Add to $name'),
              ),
            ),
            body: SafeArea(
              child: AnimatedSwitcher(
                duration: WmMotion.of(context),
                switchInCurve: WmMotion.curve,
                child: KeyedSubtree(
                  key: ValueKey(_c.phase),
                  child: switch (_c.phase) {
                    WalletPhase.checking => const _Checking(),
                    WalletPhase.confirm => _ConfirmBody(
                      c: _c,
                      maskedPhone: widget.customer.maskedPhone,
                      onCancel: _close,
                    ),
                    WalletPhase.adding => _AddingBody(step: _c.addingStep, walletName: name),
                    WalletPhase.added => _AddedBody(card: widget.card, walletName: name, onDone: _done),
                    WalletPhase.failed => _FailedBody(failure: _c.failure!, walletName: name, onBack: _close),
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CardSummary extends StatelessWidget {
  const _CardSummary({required this.card, this.trailing});

  final PaymentCard card;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Container(
      padding: const EdgeInsets.all(WmSpace.x12),
      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: WmRadius.cardAll),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 40,
            decoration: BoxDecoration(color: c.cardFace, borderRadius: BorderRadius.circular(6)),
          ),
          const SizedBox(width: WmSpace.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${card.productName} ${Formatters.maskedLast4(card.last4)}',
                  style: WmType.body.copyWith(color: c.textPrimary),
                ),
                Text(
                  '${card.holderName} · Expires ${card.expiry}',
                  style: WmType.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _Checking extends StatelessWidget {
  const _Checking();

  @override
  Widget build(BuildContext context) {
    return const SkeletonScope(
      label: 'Checking your card',
      child: Padding(
        padding: EdgeInsets.all(WmSpace.screen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(height: 64, radius: WmRadius.card),
            SizedBox(height: WmSpace.x24),
            Skeleton(width: 170, height: 22),
            SizedBox(height: WmSpace.x8),
            Skeleton(width: 240, height: 14),
            SizedBox(height: WmSpace.x24),
            Skeleton(height: 56),
          ],
        ),
      ),
    );
  }
}

/// Screen 3.
class _ConfirmBody extends StatefulWidget {
  const _ConfirmBody({required this.c, required this.maskedPhone, required this.onCancel});

  final WalletFlowController c;
  final String maskedPhone;
  final VoidCallback onCancel;

  @override
  State<_ConfirmBody> createState() => _ConfirmBodyState();
}

class _ConfirmBodyState extends State<_ConfirmBody> {
  final TextEditingController _code = TextEditingController();

  WalletFlowController get c => widget.c;

  @override
  void initState() {
    super.initState();
    c.addListener(_sync);
  }

  /// The controller clears the code after a wrong attempt or a resend;
  /// mirror that in the field.
  void _sync() {
    if (_code.text != c.code) {
      _code.value = TextEditingValue(
        text: c.code,
        selection: TextSelection.collapsed(offset: c.code.length),
      );
    }
  }

  @override
  void dispose() {
    c.removeListener(_sync);
    _code.dispose();
    super.dispose();
  }

  void _showTerms(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x32),
          children: [
            Semantics(
              header: true,
              child: Text(
                'Card terms for digital wallets',
                style: WmType.title.copyWith(color: context.wm.textPrimary),
              ),
            ),
            const SizedBox(height: WmSpace.x16),
            for (final t in const [
              'Your card is added as a digital card. Shops receive a device-specific number, not your card number.',
              'Payments with your phone follow the same limits and fees as your physical card.',
              'If you lose your phone, freeze your card in the Wiremit app. Your physical card keeps working once unfrozen.',
              'You can remove the card from your wallet at any time.',
              'Sample terms for this practical. Not legal text.',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: WmSpace.x12),
                child: Text('• $t', style: WmType.body.copyWith(color: context.wm.textPrimary)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wm;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x8, WmSpace.screen, WmSpace.x16),
            children: [
              _CardSummary(card: c.card),
              const SizedBox(height: WmSpace.x24),
              Semantics(
                header: true,
                child: Text('Confirm it’s you', style: WmType.title.copyWith(color: colors.textPrimary)),
              ),
              const SizedBox(height: WmSpace.x4),
              Text(
                'We sent a 6-digit code to ${widget.maskedPhone}.',
                style: WmType.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: WmSpace.x16),
              CodeInput(
                onChanged: c.setCode,
                errorText: c.codeError,
                enabled: !c.verifying,
                autofocus: true,
                controller: _code,
              ),
              const SizedBox(height: WmSpace.x8),
              Center(
                child: c.resendInSeconds > 0
                    ? Semantics(
                        label: 'You can resend the code in ${c.resendInSeconds} seconds',
                        excludeSemantics: true,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: WmSpace.x12),
                          child: Text(
                            'Resend code in ${Formatters.countdown(c.resendInSeconds)}',
                            style: WmType.caption.copyWith(color: colors.textSecondary),
                          ),
                        ),
                      )
                    : WmButton.text(
                        label: 'Resend code',
                        onPressed: c.canResend
                            ? () {
                                c.resend();
                                ScaffoldMessenger.of(
                                  context,
                                ).showSnackBar(const SnackBar(content: Text('We sent you a new code')));
                              }
                            : null,
                      ),
              ),
              const SizedBox(height: WmSpace.x8),
              WmCheckboxTile(
                value: c.termsAccepted,
                onChanged: c.verifying ? null : c.setTerms,
                label: 'I agree to the card terms for digital wallets',
                labelSpan: TextSpan(
                  children: [
                    const TextSpan(text: 'I agree to the '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: GestureDetector(
                        onTap: () => _showTerms(context),
                        child: Text(
                          'card terms for digital wallets',
                          style: WmType.caption.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            decorationColor: colors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: WmButton.text(label: 'Read the terms', onPressed: () => _showTerms(context)),
              ),
              if (kDebugMode)
                Padding(
                  padding: const EdgeInsets.only(top: WmSpace.x8),
                  child: InfoNote(
                    icon: WmIcons.wrench,
                    text:
                        'Demo: any 6 digits work except 000000. '
                        '${c.attemptsLeft} of ${c.maxAttempts} attempts left.',
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x8, WmSpace.screen, WmSpace.x8),
          child: Column(
            children: [
              WmButton(label: 'Verify and add card', loading: c.verifying, onPressed: c.canSubmit ? c.verify : null),
              WmButton.text(label: 'Cancel', onPressed: c.verifying ? null : widget.onCancel),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddingBody extends StatelessWidget {
  const _AddingBody({required this.step, required this.walletName});

  final int step;
  final String walletName;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    final steps = ['Code confirmed', 'Securing your card', 'Adding to $walletName'];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WmSpace.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 72,
              child: WmMotion.reduced(context)
                  ? CircularProgressIndicator(value: (step + 1) / 3, strokeWidth: 4)
                  : const CircularProgressIndicator(strokeWidth: 4),
            ),
            const SizedBox(height: WmSpace.x24),
            Text(
              'Adding your card',
              style: WmType.title.copyWith(color: c.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: WmSpace.x8),
            Text(
              'This takes a few seconds. Please keep the app open.',
              textAlign: TextAlign.center,
              style: WmType.body.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpace.x24),
            // Steps share one left edge (Gestalt: alignment = one list).
            IntrinsicWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: WmSpace.x4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox.square(
                            dimension: 24,
                            child: i < step
                                ? WmIcon(WmIcons.check, color: c.success)
                                : i == step
                                ? Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: CircularProgressIndicator(strokeWidth: 2, color: c.textSecondary),
                                  )
                                : null,
                          ),
                          const SizedBox(width: WmSpace.x8),
                          Flexible(
                            child: Text(
                              steps[i],
                              style: WmType.body.copyWith(color: i <= step ? c.textPrimary : c.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Card added": not in the wireframes, designed to match them. Same
/// result layout as Liveness failed and Submitted, with a success badge,
/// a reminder of which card went where, and what to do next.
class _AddedBody extends StatelessWidget {
  const _AddedBody({required this.card, required this.walletName, required this.onDone});

  final PaymentCard card;
  final String walletName;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ResultLayout(
      badge: const ResultBadge(icon: WmIcons.check, tone: StatusTone.success),
      title: 'Your card is in $walletName',
      message: 'You can now pay with your phone wherever you see the contactless symbol.',
      details: [
        _CardSummary(
          card: card,
          trailing: const StatusChip(label: 'Added', tone: StatusTone.success, icon: WmIcons.check),
        ),
        const SizedBox(height: WmSpace.x16),
        const InfoNote(icon: WmIcons.phone, text: 'To pay, unlock your phone and hold it near the card reader.'),
        const SizedBox(height: WmSpace.x12),
        const InfoNote(icon: WmIcons.lock, text: 'Shops get a digital card number, never your real one.'),
      ],
      primary: WmButton(label: 'Done', onPressed: onDone),
    );
  }
}

class _FailedBody extends StatelessWidget {
  const _FailedBody({required this.failure, required this.walletName, required this.onBack});

  final WalletFailure failure;
  final String walletName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final identity = AppScope.of(context).account.identityStatus;
    return switch (failure) {
      WalletFailure.tooManyAttempts => ResultLayout(
        badge: const ResultBadge(icon: WmIcons.lock, tone: StatusTone.error),
        title: "We couldn't confirm it’s you",
        message:
            'The code was wrong 3 times, so we stopped to keep your card safe. '
            'Wait a few minutes, then try again with a new code.',
        primary: WmButton(label: 'Back to card', onPressed: onBack),
        secondary: WmButton.text(
          label: 'Contact support',
          onPressed: () => ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Support: open the Help centre from Profile'))),
        ),
      ),
      WalletFailure.notEligible => ResultLayout(
        badge: const ResultBadge(icon: WmIcons.alert, tone: StatusTone.warning),
        title: "This card can't be added yet",
        message: identity == IdentityStatus.verified
            ? 'Your Wiremit Visa isn’t eligible for $walletName right now. Nothing has changed on your card.'
            : 'Cards can be added to $walletName once your identity is verified. Nothing has changed on your card.',
        primary: identity == IdentityStatus.notStarted
            ? WmButton(
                label: 'Verify my identity',
                // Replace this flow with identity verification, so Back
                // from there returns to the card, not to a dead end.
                onPressed: () => Navigator.of(context).pushReplacement(IdentityFlow.route()),
              )
            : WmButton(label: 'Back to card', onPressed: onBack),
        secondary: identity == IdentityStatus.notStarted ? WmButton.text(label: 'Not now', onPressed: onBack) : null,
      ),
    };
  }
}
