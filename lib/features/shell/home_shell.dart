import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../app/dependencies.dart';
import '../activity/activity_screen.dart';
import '../card/card_details_screen.dart';
import '../dashboard/dashboard_controller.dart';
import '../dashboard/dashboard_screen.dart';
import '../profile/profile_screen.dart';

/// Lets any screen in the shell switch tabs ("See all" -> Activity).
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.selectTab, required this.dashboard, required super.child});

  final ValueChanged<int> selectTab;
  final DashboardController dashboard;

  static ShellScope of(BuildContext context) => context.getInheritedWidgetOfExactType<ShellScope>()!;

  @override
  bool updateShouldNotify(ShellScope old) => false;
}

abstract final class ShellTab {
  static const home = 0;
  static const cards = 1;
  static const activity = 2;
  static const profile = 3;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final DashboardController _dashboard = DashboardController(AppScope.of(context).dashboard)..load();
  int _tab = ShellTab.home;

  static const _items = [
    WmNavItem(icon: WmIcons.home, label: 'Home'),
    WmNavItem(icon: WmIcons.card, label: 'Cards'),
    WmNavItem(icon: WmIcons.activity, label: 'Activity'),
    WmNavItem(icon: WmIcons.profile, label: 'Profile'),
  ];

  @override
  void dispose() {
    _dashboard.dispose();
    super.dispose();
  }

  void _select(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    return ShellScope(
      selectTab: _select,
      dashboard: _dashboard,
      child: Scaffold(
        // IndexedStack keeps each tab's scroll position when switching.
        body: IndexedStack(
          index: _tab,
          children: [
            DashboardScreen(controller: _dashboard),
            CardTab(controller: _dashboard),
            ActivityScreen(controller: _dashboard),
            const ProfileScreen(),
          ],
        ),
        bottomNavigationBar: WmNavBar(items: _items, selected: _tab, onSelected: _select),
      ),
    );
  }
}
