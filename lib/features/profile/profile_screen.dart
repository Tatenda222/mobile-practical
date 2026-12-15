import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../common/presenters.dart';
import '../gallery/gallery_screen.dart';
import 'developer_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final c = context.wm;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Padding(
          padding: EdgeInsets.only(left: WmSpace.screen),
          child: Text('Profile'),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([deps.settings, deps.account]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, 0, WmSpace.screen, WmSpace.x32),
          children: [
            ListRow(
              leading: const WmAvatar(initials: 'RM', size: 48),
              title: 'Rudo Moyo',
              subtitle: 'Identity',
              trailing: StatusChip(
                label: Presenters.identityLabel(deps.account.identityStatus),
                tone: Presenters.identityTone(deps.account.identityStatus),
              ),
            ),
            const SizedBox(height: WmSpace.x24),
            const SectionHeader(title: 'Appearance'),
            const SizedBox(height: WmSpace.x8),
            SegmentedControl<ThemeMode>(
              semanticLabel: 'Theme',
              segments: const [
                WmSegment(value: ThemeMode.system, label: 'System'),
                WmSegment(value: ThemeMode.light, label: 'Light'),
                WmSegment(value: ThemeMode.dark, label: 'Dark'),
              ],
              selected: deps.settings.themeMode,
              onChanged: deps.settings.setThemeMode,
            ),
            const SizedBox(height: WmSpace.x8),
            Text(
              'System follows your phone’s setting. Your choice is remembered.',
              style: WmType.caption.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: WmSpace.x24),
            const SectionHeader(title: 'Privacy'),
            MergeSemantics(
              child: ListRow(
                title: 'Hide balance on Home',
                onTap: () => deps.settings.setHideBalance(!deps.settings.hideBalance),
                trailing: Switch(value: deps.settings.hideBalance, onChanged: deps.settings.setHideBalance),
              ),
            ),
            const SizedBox(height: WmSpace.x16),
            const SectionHeader(title: 'For reviewers'),
            ListRow(
              leading: WmIcon(WmIcons.grid, color: c.textSecondary),
              title: 'Component gallery',
              subtitle: 'Every component and state, light and dark',
              trailing: WmIcon(WmIcons.forward, color: c.textSecondary),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GalleryScreen())),
            ),
            ListRow(
              leading: WmIcon(WmIcons.wrench, color: c.textSecondary),
              title: 'Developer options',
              subtitle: 'Debug switches: dashboard failure, liveness failure and more',
              trailing: WmIcon(WmIcons.forward, color: c.textSecondary),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DeveloperScreen())),
            ),
          ],
        ),
      ),
    );
  }
}
