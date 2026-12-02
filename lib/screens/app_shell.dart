import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/mindora_theme.dart';
import '../widgets/mindora_widgets.dart';
import 'dashboard_page.dart';
import 'focus_page.dart';
import 'stats_page.dart';
import 'tasks_page.dart';

/// Main screen after login: the five tabs from the prototype with the bottom nav.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  static const _tabs = [
    (icon: Icons.home_outlined, label: 'Home'),
    (icon: Icons.format_list_bulleted_rounded, label: 'Tasks'),
    (icon: Icons.timer_outlined, label: 'Focus'),
    (icon: Icons.bar_chart_rounded, label: 'Stats'),
    (icon: Icons.more_horiz_rounded, label: 'More'),
  ];

  Widget _page(int index) => switch (index) {
        AppTab.home => const DashboardPage(),
        AppTab.tasks => const TasksPage(),
        AppTab.focus => const FocusPage(),
        AppTab.stats => const StatsPage(),
        _ => const ComingSoon(title: 'More'),
      };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ValueListenableBuilder<int>(
      valueListenable: AppState.tab,
      builder: (context, current, _) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: current,
            children: [for (var i = 0; i < _tabs.length; i++) _page(i)],
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: p.card,
            border: Border(top: BorderSide(color: p.line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    _NavButton(
                      icon: _tabs[i].icon,
                      label: _tabs[i].label,
                      selected: i == current,
                      onTap: () => AppState.tab.value = i,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.deep : p.muted;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder for a tab that is built on its own feature branch.
class ComingSoon extends StatelessWidget {
  const ComingSoon({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
      children: [
        ScreenHeader(title: title, subtitle: 'Coming soon'),
      ],
    );
  }
}
