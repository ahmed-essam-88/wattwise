import 'package:flutter/material.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import 'prediction.dart';
import 'bills.dart';
import 'savings.dart';
import 'challenges.dart';
import 'reports.dart';
import 'profile.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.trending_up, 'sec_predict', const PredictionPage(), WColors.cyan),
      (Icons.receipt_long, 'sec_bills', const BillsPage(), WColors.energyGreen),
      (Icons.savings_outlined, 'sec_savings', const SavingsPage(), WColors.warn),
      (Icons.emoji_events_outlined, 'sec_challenges', const ChallengesPage(), WColors.electricBlue),
      (Icons.picture_as_pdf_outlined, 'sec_reports', const ReportsPage(), WColors.danger),
      (Icons.person_outline, 'sec_profile', const ProfilePage(), WColors.gray),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(S.t('more_sections'))),
      body: GridView.count(
        crossAxisCount: 2, padding: const EdgeInsets.all(14),
        mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.35,
        children: [
          for (final it in items)
            Card(child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => it.$3)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(it.$1, size: 38, color: it.$4),
                const SizedBox(height: 10),
                Text(S.t(it.$2), textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            )),
        ],
      ),
    );
  }
}
