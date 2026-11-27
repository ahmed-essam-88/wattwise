import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';

class AuthUser {
  final String uid, email;
  final bool verified;
  AuthUser(this.uid, this.email, this.verified);
}

class AuthFailure implements Exception {
  final String key;
  const AuthFailure(this.key);
}

/// Firebase email auth on the free Spark plan. Config arrives via
/// --dart-define (no keys in source). When unconfigured or unreachable the
/// app stays fully usable locally (guest mode), with an honest banner.
class Auth {
  Auth._();
  static Auth? _i;
  bool available = false;
  String? unavailableReason;

  static Future<Auth> create() async {
    final a = Auth._();
    const key = String.fromEnvironment('FB_API_KEY');
    const appId = String.fromEnvironment('FB_APP_ID');
    const project = String.fromEnvironment('FB_PROJECT_ID');
    const sender = String.fromEnvironment('FB_SENDER_ID');
    if (key.isEmpty || appId.isEmpty || project.isEmpty) {
      a.unavailableReason = 'no_config';
      _i = a;
      return a;
    }
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: key, appId: appId, projectId: project,
          messagingSenderId: sender,
        ),
      ).timeout(const Duration(seconds: 8));
      a.available = true;
    } catch (_) {
      a.unavailableReason = 'init_failed';
    }
    _i = a;
    return a;
  }

  static Auth get I => _i!;

  fb.FirebaseAuth get _a => fb.FirebaseAuth.instance;
  AuthUser? get current {
    final u = available ? _a.currentUser : null;
    return u == null ? null : AuthUser(u.uid, u.email ?? '', u.emailVerified);
  }

  Never _fail(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email': throw const AuthFailure('auth_err_invalid_email');
      case 'weak-password': throw const AuthFailure('auth_err_weak');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        throw const AuthFailure('auth_err_credentials');
      case 'email-already-in-use': throw const AuthFailure('auth_err_exists');
      default: throw const AuthFailure('auth_err_network');
    }
  }

  Future<AuthUser> login(String email, String password) async {
    try {
      final c = await _a.signInWithEmailAndPassword(email: email, password: password);
      return AuthUser(c.user!.uid, c.user!.email ?? '', c.user!.emailVerified);
    } on fb.FirebaseAuthException catch (e) { throw _fail(e); }
  }

  Future<AuthUser> register(String email, String password) async {
    try {
      final c = await _a.createUserWithEmailAndPassword(email: email, password: password);
      await c.user!.sendEmailVerification();
      return AuthUser(c.user!.uid, c.user!.email ?? '', false);
    } on fb.FirebaseAuthException catch (e) { throw _fail(e); }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _a.sendPasswordResetEmail(email: email);
    } on fb.FirebaseAuthException catch (e) { throw _fail(e); }
  }

  Future<void> resendVerification() async {
    await _a.currentUser?.sendEmailVerification();
  }

  Future<void> logout() async { if (available) await _a.signOut(); }

  Future<void> deleteAccount() async {
    try {
      await _a.currentUser?.delete();
    } on fb.FirebaseAuthException catch (e) { throw _fail(e); }
  }
}
