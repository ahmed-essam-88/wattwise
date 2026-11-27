import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'core/store.dart';
import 'core/auth.dart';
import 'core/notify.dart';
import 'core/strings.dart';
import 'dart:async';
import 'core/reminders.dart';
import 'core/theme.dart';
import 'ui/splash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final store = await Store.open();
  S.lang = store.language;
  final auth = await Auth.create();
  await Notify.init();
  await Reminders.scheduleWeeklyDigest(store);
  unawaited(Reminders.check(store));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(ChangeNotifierProvider.value(
    value: store,
    child: WattWiseApp(auth: auth),
  ));
}

class WattWiseApp extends StatelessWidget {
  final Auth auth;
  const WattWiseApp({super.key, required this.auth});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<Store>();
    S.lang = store.language;
    return MaterialApp(
      title: 'WATTWISE',
      debugShowCheckedModeBanner: false,
      theme: wattTheme(dark: false),
      darkTheme: wattTheme(dark: true),
      themeMode: store.darkMode ? ThemeMode.dark : ThemeMode.light,
      locale: Locale(store.language),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (ctx, child) => Directionality(
        textDirection: S.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: SplashGate(auth: auth),
    );
  }
}
