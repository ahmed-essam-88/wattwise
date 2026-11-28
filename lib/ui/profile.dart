import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/auth.dart';
import '../core/models.dart';
import '../core/notify.dart';
import 'auth_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    final auth = Auth.I;
    final user = auth.current;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('profile'))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        // account
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.person_outline, color: WColors.cyan),
            title: Text(user?.email ?? S.t('guest')),
            subtitle: user != null && !user.verified
                ? Text(S.t('not_verified'), style: const TextStyle(color: WColors.warn))
                : null,
            trailing: user != null && !user.verified
                ? TextButton(
                    onPressed: () async {
                      await auth.resendVerification();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(S.t('verify_sent'))));
                      }
                    },
                    child: Text(S.t('resend')),
                  )
                : null,
          ),
          if (user != null)
            TextButton.icon(
              icon: const Icon(Icons.logout, size: 18),
              label: Text(S.t('logout')),
              onPressed: () async {
                await auth.logout();
                store.guestMode = false;
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => AuthPage(auth: auth)), (_) => false);
                }
              },
            ),
        ])),
        const SizedBox(height: 8),
        // language & theme
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.language, color: WColors.electricBlue),
            title: Text(S.t('language')),
            trailing: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ar', label: Text('عربي')),
                ButtonSegment(value: 'en', label: Text('EN')),
              ],
              selected: {store.language},
              onSelectionChanged: (v) => store.language = v.first,
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined, color: WColors.electricBlue),
            title: Text(S.t('theme')),
            subtitle: Text(store.darkMode ? S.t('theme_dark') : S.t('theme_light')),
            value: store.darkMode,
            onChanged: (v) => store.darkMode = v,
          ),
        ])),
        const SizedBox(height: 8),
        // household & tariff
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.family_restroom, color: WColors.energyGreen),
            title: Text(S.t('household')),
            trailing: SizedBox(
              width: 90,
              child: TextFormField(
                initialValue: '${store.householdSize}',
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                onFieldSubmitted: (v) {
                  final d = int.tryParse(v);
                  if (d != null && d > 0) store.householdSize = d;
                },
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.payments_outlined, color: WColors.energyGreen),
            title: Text(S.t('currency')),
            trailing: SizedBox(
              width: 110,
              child: TextFormField(
                initialValue: store.currency,
                textAlign: TextAlign.center,
                onFieldSubmitted: (v) { if (v.trim().isNotEmpty) store.currency = v.trim().toUpperCase(); },
              ),
            ),
          ),
          const Divider(),
          ListTile(title: Text(S.t('tariff'), style: const TextStyle(fontWeight: FontWeight.w700))),
          SwitchListTile(
            title: Text(S.t('tariff_tiers')),
            value: store.useTiers,
            onChanged: (v) => store.useTiers = v,
          ),
          if (!store.useTiers)
            ListTile(
              title: Text(S.t('tariff_flat')),
              subtitle: Text(S.t('bill_no_tariff'), style: const TextStyle(fontSize: 11)),
              trailing: SizedBox(
                width: 90,
                child: TextFormField(
                  initialValue: store.flatTariff > 0 ? store.flatTariff.toString() : '',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  onFieldSubmitted: (v) {
                    final d = double.tryParse(v);
                    if (d != null && d >= 0) store.flatTariff = d;
                  },
                ),
              ),
            )
          else
            _TiersEditor(store: store),
          ListTile(
            title: Text('${S.t('emission_factor')} (kg CO2/kWh)'),
            subtitle: Text(S.t('ef_source'), style: const TextStyle(fontSize: 11)),
            trailing: SizedBox(
              width: 90,
              child: TextFormField(
                initialValue: store.emissionFactor.toString(),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                onFieldSubmitted: (v) {
                  final d = double.tryParse(v);
                  if (d != null && d > 0) store.emissionFactor = d;
                },
              ),
            ),
          ),
        ])),
        const SizedBox(height: 8),
        // notifications
        Card(child: Column(children: [
          ListTile(title: Text(S.t('notifs'), style: const TextStyle(fontWeight: FontWeight.w700))),
          for (final k in ['bill', 'missing', 'unusual', 'budget', 'weekly'])
            SwitchListTile(
              title: Text(S.t('notif_$k')),
              value: store.notifOn(k),
              onChanged: (v) => store.setNotif(k, v),
            ),
          TextButton.icon(
            icon: const Icon(Icons.notification_add_outlined, size: 18),
            label: Text(S.rtl ? 'جرّب إشعار' : 'Test notification'),
            onPressed: () => Notify.show(1, S.t('app_name'), S.t('notif_bill')),
          ),
        ])),
        const SizedBox(height: 8),
        // honesty / data
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.verified_user_outlined, color: WColors.energyGreen),
            title: Text(S.t('honesty_title')),
            subtitle: Text('${S.t('honesty_body')}\n${S.t('privacy')}',
                style: const TextStyle(fontSize: 12, height: 1.4)),
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined, color: WColors.cyan),
            title: Text(S.t('export_data')),
            onTap: () async {
              final data = store.exportAll();
              final txt = const JsonEncoder.withIndent('  ').convert(data);
              await showDialog(context: context, builder: (c) => AlertDialog(
                title: Text(S.t('export_data')),
                content: SingleChildScrollView(child: SelectableText(txt, style: const TextStyle(fontSize: 11))),
                actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(S.t('close')))],
              ));
            },
          ),
          if (user != null)
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined, color: WColors.danger),
              title: Text(S.t('delete_account'), style: const TextStyle(color: WColors.danger)),
              onTap: () async {
                final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
                  title: Text(S.t('delete_account')),
                  content: Text(S.t('cannot_undo')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(S.t('cancel'))),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: Text(S.t('delete'))),
                  ],
                ));
                if (yes == true) {
                  await auth.deleteAccount();
                  await store.wipeLocal();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => AuthPage(auth: auth)), (_) => false);
                  }
                }
              },
            ),
        ])),
        const SizedBox(height: 10),
        const SizedBox(height: 6),
        const Center(child: Text('Developer · المطوّر: احمد عصام محمد توفيق حسن', style: TextStyle(fontSize: 12, color: WColors.gray))),
        Center(child: Text('${S.t('about')} • ${S.t('version')} 1.0.0',
            style: const TextStyle(fontSize: 11, color: WColors.gray))),
      ]),
    );
  }
}

class _TiersEditor extends StatelessWidget {
  final Store store;
  const _TiersEditor({required this.store});

  @override
  Widget build(BuildContext context) {
    final tiers = store.tiers;
    return Column(children: [
      for (var i = 0; i < tiers.length; i++)
        ListTile(
          dense: true,
          title: Text('${S.t('tier')} ${i + 1}: ${tiers[i].from.toStringAsFixed(0)} → '
              '${tiers[i].to < 0 ? '∞' : tiers[i].to.toStringAsFixed(0)} @ ${tiers[i].price}'),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            onPressed: () {
              final l = [...tiers]..removeAt(i);
              store.tiers = l;
            },
          ),
        ),
      TextButton.icon(
        icon: const Icon(Icons.add, size: 18),
        label: Text('${S.t('add')} ${S.t('tier')}'),
        onPressed: () async {
          final from = TextEditingController(), to = TextEditingController(), price = TextEditingController();
          final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
            title: Text('${S.t('add')} ${S.t('tier')}'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: from, keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: S.t('from'))),
              TextField(controller: to, keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: '${S.t('to')} (-1 = ∞)')),
              TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: S.t('price'))),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(S.t('cancel'))),
              TextButton(onPressed: () => Navigator.pop(c, true), child: Text(S.t('save'))),
            ],
          ));
          if (ok == true) {
            final f = double.tryParse(from.text), t = double.tryParse(to.text), p = double.tryParse(price.text);
            if (f != null && t != null && p != null && p >= 0) {
              store.tiers = [...tiers, TariffTier(f, t, p)];
            }
          }
        },
      ),
    ]);
  }
}
