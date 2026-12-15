import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../../domain/liveness.dart';
import '../../domain/models.dart';

/// The debug switches the brief asks for, in one place reviewers can find.
class DeveloperScreen extends StatelessWidget {
  const DeveloperScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final d = deps.debug;
    final c = context.wm;

    Widget toggle(String title, String subtitle, bool value, ValueChanged<bool> onChanged) => MergeSemantics(
      child: ListRow(
        title: title,
        subtitle: subtitle,
        onTap: () => onChanged(!value),
        trailing: Switch(value: value, onChanged: onChanged),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: WmIconButton(
          icon: WmIcons.back,
          semanticLabel: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Developer options'),
      ),
      body: ListenableBuilder(
        listenable: d,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x32),
          children: [
            const InfoNote(
              icon: WmIcons.info,
              text: 'Switches reset when the app restarts. Pull to refresh on Home after changing a dashboard switch.',
            ),
            const SizedBox(height: WmSpace.x16),
            const SectionHeader(title: 'Dashboard'),
            toggle(
              'Dashboard fails to load',
              'Shows the error state with retry',
              d.dashboardFails,
              (v) => d.dashboardFails = v,
            ),
            toggle('No activity', 'Shows the empty state', d.emptyActivity, (v) => d.emptyActivity = v),
            const SizedBox(height: WmSpace.x16),
            const SectionHeader(title: 'Liveness check'),
            const SizedBox(height: WmSpace.x8),
            SegmentedControl<LivenessDebugMode>(
              semanticLabel: 'Liveness result',
              segments: const [
                WmSegment(value: LivenessDebugMode.pass, label: 'Pass'),
                WmSegment(value: LivenessDebugMode.failCheck, label: 'Fail a check'),
                WmSegment(value: LivenessDebugMode.timeout, label: 'Time out'),
              ],
              selected: d.livenessMode,
              onChanged: (v) => d.livenessMode = v,
            ),
            const SizedBox(height: WmSpace.x8),
            Text(
              'Fail and Time out apply to the second check.',
              style: WmType.caption.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpace.x8),
            toggle('No camera', 'Use the simulator fallback preview', d.forceNoCamera, (v) => d.forceNoCamera = v),
            const SizedBox(height: WmSpace.x16),
            const SectionHeader(title: 'Wallet'),
            toggle(
              'Card not eligible',
              'Wallet flow ends in the not-eligible screen',
              d.cardNotEligible,
              (v) => d.cardNotEligible = v,
            ),
            const SizedBox(height: WmSpace.x8),
            SegmentedControl<WalletProvider?>(
              semanticLabel: 'Wallet platform',
              segments: const [
                WmSegment(value: null, label: 'Auto'),
                WmSegment(value: WalletProvider.apple, label: 'Apple'),
                WmSegment(value: WalletProvider.google, label: 'Google'),
              ],
              selected: d.walletOverride,
              onChanged: (v) => d.walletOverride = v,
            ),
            const SizedBox(height: WmSpace.x8),
            Text(
              'Auto: Apple Wallet on iOS, Google Wallet on Android.',
              style: WmType.caption.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpace.x24),
            const SectionHeader(title: 'Demo data'),
            const SizedBox(height: WmSpace.x8),
            WmButton.secondary(label: 'Approve identity now', onPressed: deps.account.approveIdentityNow),
            const SizedBox(height: WmSpace.x8),
            WmButton.secondary(
              label: 'Reset to a new customer',
              onPressed: () async {
                await deps.account.resetDemo();
                await deps.images.deleteAll();
                if (!context.mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Identity, wallet and freeze status reset')));
              },
            ),
          ],
        ),
      ),
    );
  }
}
