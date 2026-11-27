import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';

class ChallengesPage extends StatelessWidget {
  const ChallengesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final challenges = store.challenges;
    final done = challenges.where((c) => c.done).length;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('chal_title'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(child: ListTile(
          leading: const Icon(Icons.emoji_events, color: WColors.warn, size: 34),
          title: Text('${S.t('badges')}: $done / ${challenges.length}'),
          subtitle: Text(S.t('chal_progress')),
        )),
        const SizedBox(height: 8),
        for (final c in challenges)
          Card(child: ListTile(
            leading: Icon(
              (c.done) ? Icons.check_circle : Icons.radio_button_unchecked,
              color: (c.done) ? WColors.energyGreen : WColors.gray,
            ),
            title: Text(S.t(c.key)),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: (c.progress / c.target).clamp(0, 1),
                color: WColors.cyan, minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
              const SizedBox(height: 4),
              Text('${c.progress}/${c.target}${(c.done) ? ' — ${S.t('chal_done')}' : ''}',
                  style: const TextStyle(fontSize: 12, color: WColors.gray)),
            ]),
            trailing: c.key == 'chal_reduce' && !c.done
                ? TextButton(
                    onPressed: () => store.markChallengeDone(c.key),
                    child: Text(S.t('chal_done')),
                  )
                : null,
          )),
        const SizedBox(height: 8),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            S.rtl
                ? 'المكافآت على أنشطة مكتملة فعلاً — مش توفير مختلق.'
                : 'Rewards are for actually completed activities — not fabricated savings.',
            style: const TextStyle(fontSize: 12, color: WColors.gray, height: 1.4),
          ),
        )),
      ]),
    );
  }
}
