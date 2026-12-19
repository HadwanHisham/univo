import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Thrown with a message that is safe to show to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository._();
  static final instance = AuthRepository._();

  final _auth = FirebaseAuth.instance;
  final _google = GoogleSignIn();

  Stream<User?> authChanges() => _auth.authStateChanges();

  Future<void> signIn(String email, String password) => _guard(() => _auth
      .signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> signUp(String email, String password) => _guard(() => _auth
      .createUserWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  /// Returns false if the user closed the Google account picker.
  Future<bool> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) return false;
    final tokens = await account.authentication;
    await _guard(() => _auth.signInWithCredential(GoogleAuthProvider.credential(
          accessToken: tokens.accessToken,
          idToken: tokens.idToken,
        )));
    return true;
  }

  Future<void> signOut() async {
    if (await _google.isSignedIn()) await _google.signOut();
    await _auth.signOut();
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e.code));
    }
  }

  static String _messageFor(String code) => switch (code) {
        'invalid-email' => 'That email address doesn\'t look right.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Wrong email or password.',
        'email-already-in-use' =>
          'An account with this email already exists. Try signing in.',
        'weak-password' => 'Use at least 6 characters for your password.',
        'too-many-requests' => 'Too many tries. Please wait a moment.',
        'network-request-failed' => 'No internet connection.',
        'user-disabled' => 'This account has been disabled.',
        _ => 'Something went wrong. Please try again.',
      };
}
