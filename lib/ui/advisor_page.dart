import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/advisor.dart';

class AdvisorPage extends StatefulWidget {
  const AdvisorPage({super.key});
  @override
  State<AdvisorPage> createState() => _AdvisorPageState();
}

class _Msg {
  final String text;
  final bool me;
  _Msg(this.text, this.me);
}

class _AdvisorPageState extends State<AdvisorPage> {
  final _ctrl = TextEditingController();
  final List<_Msg> _msgs = [];

  @override
  void initState() {
    super.initState();
    _msgs.add(_Msg(S.t('adv_intro'), false));
  }

  void _ask() {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    final store = context.read<Store>();
    final adv = Advisor(
      appliances: store.appliances, bills: store.bills, readings: store.readings,
      flat: store.flatTariff, useTiers: store.useTiers, tiers: store.tiers,
      currency: store.currency,
    );
    setState(() {
      _msgs.add(_Msg(q, true));
      _msgs.add(_Msg(adv.answer(q, S.rtl), false));
      _ctrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.t('adv_title'))),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _msgs.length,
            itemBuilder: (_, i) {
              final m = _msgs[i];
              return Align(
                alignment: m.me ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                  decoration: BoxDecoration(
                    color: m.me ? WColors.electricBlue : Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(m.text, style: TextStyle(
                    color: m.me ? Colors.white : null, height: 1.45,
                  )),
                ),
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Row(children: [
              Expanded(child: TextField(
                controller: _ctrl,
                onSubmitted: (_) => _ask(),
                decoration: InputDecoration(hintText: S.t('adv_hint')),
              )),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _ask, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}
