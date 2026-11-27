import 'package:flutter/material.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import 'home.dart';
import 'appliances.dart';
import 'analysis.dart';
import 'advisor_page.dart';
import 'more.dart';

/// Main shell: 5-tab bottom navigation. Remaining sections live under More.
class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _i = 0;
  final _pages = const [HomePage(), AppliancesPage(), AnalysisPage(), AdvisorPage(), MorePage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _pages[_i],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _i,
        onTap: (i) => setState(() => _i = i),
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.bolt), label: S.t('nav_home')),
          BottomNavigationBarItem(icon: const Icon(Icons.devices), label: S.t('nav_devices')),
          BottomNavigationBarItem(icon: const Icon(Icons.insights), label: S.t('nav_analysis')),
          BottomNavigationBarItem(icon: const Icon(Icons.chat_bubble_outline), label: S.t('nav_advisor')),
          BottomNavigationBarItem(icon: const Icon(Icons.grid_view), label: S.t('nav_more')),
        ],
      ),
    );
  }
}

/// Reusable labeled value card with source chip (numbers never unlabeled).
class StatCard extends StatelessWidget {
  final String title, value, srcLabel;
  final Color srcColor;
  final IconData? icon;
  final VoidCallback? onTap;
  const StatCard({super.key, required this.title, required this.value,
      required this.srcLabel, required this.srcColor, this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (icon != null) ...[Icon(icon, size: 18, color: WColors.gray), const SizedBox(width: 6)],
              Expanded(child: Text(title, style: const TextStyle(fontSize: 13, color: WColors.gray))),
            ]),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            SourceChip(srcLabel, srcColor),
          ]),
        ),
      ),
    );
  }
}

Color srcColor(String label, BuildContext ctx) {
  // measured/bill = green, estimate = cyan, prediction/simulation = amber
  if (label == S.t('src_measured') || label == S.t('src_bill')) return WColors.energyGreen;
  if (label == S.t('src_prediction') || label == S.t('src_simulation')) return WColors.warn;
  return WColors.cyan;
}
