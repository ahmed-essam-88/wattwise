import 'package:flutter/material.dart';

/// WATTWISE identity: deep navy, electric blue, cyan, energy green,
/// clean white, neutral gray. Light and dark themes.
class WColors {
  WColors._();
  static const navy = Color(0xFF0A1628);
  static const navyLight = Color(0xFF12233D);
  static const electricBlue = Color(0xFF2563EB);
  static const cyan = Color(0xFF22D3EE);
  static const energyGreen = Color(0xFF34D399);
  static const white = Color(0xFFF8FAFC);
  static const gray = Color(0xFF94A3B8);
  static const warn = Color(0xFFFBBF24);
  static const danger = Color(0xFFF87171);

  static const boltGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [cyan, energyGreen],
  );
}

ThemeData wattTheme({required bool dark}) {
  final base = dark ? ThemeData.dark() : ThemeData.light();
  final scheme = ColorScheme.fromSeed(
    seedColor: WColors.electricBlue,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? WColors.cyan : WColors.electricBlue,
    secondary: WColors.energyGreen,
    surface: dark ? WColors.navyLight : WColors.white,
  );
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? WColors.navy : const Color(0xFFF1F5F9),
    textTheme: base.textTheme.apply(fontFamily: 'Tajawal'),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? WColors.navy : WColors.white,
      foregroundColor: dark ? WColors.white : WColors.navy,
      elevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: dark ? WColors.navyLight : Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: dark ? WColors.navyLight : Colors.white,
      selectedItemColor: dark ? WColors.cyan : WColors.electricBlue,
      unselectedItemColor: WColors.gray,
      type: BottomNavigationBarType.fixed,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: dark ? WColors.navy : Colors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: dark ? WColors.cyan : WColors.electricBlue,
        foregroundColor: dark ? WColors.navy : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      ),
    ),
  );
}

/// Small labeled chip that marks the origin of a number. Central to the app.
class SourceChip extends StatelessWidget {
  final String label;
  final Color color;
  const SourceChip(this.label, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, color: color)),
      );
}
