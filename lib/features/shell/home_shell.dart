import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/strings.dart';
import '../../core/theme/app_colors.dart';

/// Four-tab bottom navigation (DESIGN.md "Çözüm yaklaşımı").
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
        child: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: S.tabPanel),
          NavigationDestination(icon: Icon(Icons.calendar_today_outlined), label: S.tabCalendar),
          NavigationDestination(icon: Icon(Icons.medication_outlined), label: S.tabMedications),
          NavigationDestination(icon: Icon(Icons.people_outline), label: S.tabCircle),
        ],
        ),
      ),
    );
  }
}
