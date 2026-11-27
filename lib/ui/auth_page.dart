import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/strings.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/auth.dart';
import 'app.dart';

/// Email login / register / recovery / verification + guest mode.
class AuthPage extends StatefulWidget {
  final Auth auth;
  const AuthPage({super.key, required this.auth});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _email = TextEditingController(), _pass = TextEditingController();
  bool _register = false, _busy = false;
  String? _msg, _err;

  Future<void> _go(Future<AuthUser> Function() f) async {
    setState(() { _busy = true; _err = null; _msg = null; });
    try {
      final u = await f();
      if (!u.verified && _register) {
        setState(() => _msg = S.t('verify_sent'));
      }
      _enter();
    } on AuthFailure catch (e) {
      setState(() => _err = S.t(e.key));
    } catch (_) {
      setState(() => _err = S.t('auth_err_network'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _enter() {
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell()));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<Store>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 30),
            ShaderMask(
              shaderCallback: (r) => WColors.boltGradient.createShader(r),
              child: const Icon(Icons.bolt, size: 72, color: Colors.white),
            ),
            Text(S.t('app_name'), textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 3)),
            const SizedBox(height: 28),
            if (!widget.auth.available) ...[
              Card(child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(S.t('auth_offline'), style: const TextStyle(fontSize: 13)),
              )),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () { store.guestMode = true; _enter(); },
                child: Text(S.t('guest')),
              ),
            ] else ...[
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: S.t('email'), prefixIcon: const Icon(Icons.email_outlined)),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pass,
                obscureText: true,
                decoration: InputDecoration(labelText: S.t('password'), prefixIcon: const Icon(Icons.lock_outline)),
              ),
              if (_err != null) Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_err!, style: const TextStyle(color: WColors.danger)),
              ),
              if (_msg != null) Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_msg!, style: const TextStyle(color: WColors.energyGreen)),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _busy ? null : () => _go(() => _register
                    ? widget.auth.register(_email.text.trim(), _pass.text)
                    : widget.auth.login(_email.text.trim(), _pass.text)),
                child: _busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_register ? S.t('register') : S.t('login')),
              ),
              TextButton(
                onPressed: () => setState(() { _register = !_register; _err = null; _msg = null; }),
                child: Text(_register ? S.t('login') : S.t('register')),
              ),
              TextButton(
                onPressed: _busy ? null : () async {
                  setState(() { _busy = true; _err = null; });
                  try {
                    await widget.auth.resetPassword(_email.text.trim());
                    setState(() => _msg = S.t('reset_sent'));
                  } on AuthFailure catch (e) {
                    setState(() => _err = S.t(e.key));
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
                child: Text(S.t('forgot')),
              ),
              const Divider(height: 30),
              OutlinedButton(
                onPressed: () { store.guestMode = true; _enter(); },
                child: Text(S.t('guest')),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
