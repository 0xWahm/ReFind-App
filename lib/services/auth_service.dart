import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Email/password sign in with Firebase Auth.
class AuthService {
  static final _auth = FirebaseAuth.instance;

  static Future<void> signUp(String name, String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    final user = cred.user!;
    await user.updateDisplayName(name);
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await user.reload();
  }

  /// Google sign in (opens a Google page in the browser, handled by Firebase).
  static Future<void> signInWithGoogle() async {
    final cred = await _auth.signInWithProvider(GoogleAuthProvider());
    final user = cred.user!;
    if (cred.additionalUserInfo?.isNewUser ?? false) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  static Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  static Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  static Future<void> signOut() => _auth.signOut();

  /// Turns a Firebase error into a short message for the user.
  static String message(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'That email address is not valid.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Wrong email or password.';
        case 'email-already-in-use':
          return 'This email already has an account.';
        case 'weak-password':
          return 'Password is too weak (use 6+ characters).';
        case 'canceled':
        case 'web-context-canceled':
        case 'popup-closed-by-user':
          return 'Google sign in was cancelled.';
        case 'network-request-failed':
          return 'No internet connection.';
        default:
          return e.message ?? 'Something went wrong.';
      }
    }
    return 'Something went wrong.';
  }
}
