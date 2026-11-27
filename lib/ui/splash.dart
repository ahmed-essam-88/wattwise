import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/auth.dart';
import 'app.dart';
import 'auth_page.dart';

/// Splash -> onboarding (language + slides) -> auth -> app.
class SplashGate extends StatefulWidget {
  final Auth auth;
  const SplashGate({super.key, required this.auth});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      final store = context.read<Store>();
      final logged = widget.auth.current != null || store.guestMode;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => !store.onboarded
            ? OnboardingPage(auth: widget.auth)
            : (logged ? const AppShell() : AuthPage(auth: widget.auth)),
      ));
    });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WColors.navy,
      body: Center(
        child: FadeTransition(
          opacity: _c,
          child: ScaleTransition(
            scale: CurvedAnimation(parent: _c, curve: Curves.easeOutBack),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ShaderMask(
                shaderCallback: (r) => WColors.boltGradient.createShader(r),
                child: const Icon(Icons.bolt, size: 110, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(S.t('app_name'),
                  style: const TextStyle(color: Colors.white, fontSize: 34,
                      fontWeight: FontWeight.w800, letterSpacing: 4)),
              Text(S.t('tagline'),
                  style: const TextStyle(color: WColors.gray, fontSize: 14)),
            ]),
          ),
        ),
      ),
    );
  }
}

class OnboardingPage extends StatefulWidget {
  final Auth auth;
  const OnboardingPage({super.key, required this.auth});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pc = PageController();
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.read<Store>();
    final slides = [
      (Icons.electric_meter, 'onb1_t', 'onb1_b'),
      (Icons.verified, 'onb2_t', 'onb2_b'),
      (Icons.savings, 'onb3_t', 'onb3_b'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Text(S.t('choose_lang'), style: const TextStyle(color: WColors.gray)),
              const Spacer(),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'ar', label: Text('عربي')),
                  ButtonSegment(value: 'en', label: Text('EN')),
                ],
                selected: {store.language},
                onSelectionChanged: (v) {
                  store.language = v.first;
                  setState(() {});
                },
              ),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pc,
              itemCount: slides.length + 1,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) {
                if (i == slides.length) return _SetupSlide(store: store);
                final s = slides[i];
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: WColors.boltGradient,
                      ),
                      child: Icon(s.$1, size: 72, color: WColors.navy),
                    ),
                    const SizedBox(height: 32),
                    Text(S.t(s.$2), textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    Text(S.t(s.$3), textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 15, color: WColors.gray, height: 1.5)),
                  ]),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < slides.length + 1; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.all(4),
                width: _page == i ? 22 : 8, height: 8,
                decoration: BoxDecoration(
                  color: _page == i ? WColors.cyan : WColors.gray.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_page < slides.length) {
                    _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                  } else {
                    store.onboarded = true;
                    Navigator.of(context).pushReplacement(MaterialPageRoute(
                        builder: (_) => AuthPage(auth: widget.auth)));
                  }
                },
                child: Text(_page < slides.length ? S.t('next') : S.t('start')),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Final onboarding page: household size, currency, and optional flat
/// tariff. All editable later in Profile; nothing is assumed silently:
/// leaving the tariff empty keeps costs at zero with an explanation,
/// never an invented price.
class _SetupSlide extends StatelessWidget {
  final Store store;
  const _SetupSlide({required this.store});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: WColors.boltGradient),
            child: const Icon(Icons.tune, size: 56, color: WColors.navy),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(S.t('setup_title'), textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(S.t('setup_sub'), textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: WColors.gray, height: 1.5)),
        ),
        const SizedBox(height: 24),
        TextFormField(
          initialValue: '${store.householdSize}',
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: S.t('household'),
            prefixIcon: const Icon(Icons.people_outline),
          ),
          onChanged: (v) {
            final d = int.tryParse(v);
            if (d != null && d > 0 && d < 100) store.householdSize = d;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          initialValue: store.currency,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: S.t('currency'),
            prefixIcon: const Icon(Icons.payments_outlined),
          ),
          onChanged: (v) {
            if (v.trim().isNotEmpty) store.currency = v.trim().toUpperCase();
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          initialValue: store.flatTariff > 0 ? '${store.flatTariff}' : '',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: S.t('tariff_flat'),
            hintText: S.t('setup_tariff_hint'),
            prefixIcon: const Icon(Icons.bolt_outlined),
          ),
          onChanged: (v) {
            final d = double.tryParse(v);
            store.flatTariff = (d != null && d >= 0) ? d : 0.0;
          },
        ),
        const SizedBox(height: 10),
        Text(S.t('setup_tariff_note'),
            style: const TextStyle(fontSize: 12, color: WColors.gray, height: 1.4)),
      ]),
    );
  }
}
