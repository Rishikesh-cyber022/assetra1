import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Authenticated user summary returned by [AuthService].
class AuthUserInfo {
  const AuthUserInfo({
    required this.email,
    this.name,
    this.phone,
  });

  final String email;
  final String? name;
  final String? phone;
}

/// User-facing exception thrown by [AuthService] operations.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstract backend so [AuthService] supports live FirebaseAuth and unit tests.
abstract class AuthBackend {
  bool get isFirebaseReady;
  AuthUserInfo? get currentUser;

  Future<void> initialize();
  Future<AuthUserInfo> signInWithEmail({
    required String email,
    required String password,
  });
  Future<AuthUserInfo> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  });
  Future<void> sendPasswordResetEmail(String email);
  Future<void> signOut();
}

/// Live Firebase Authentication backend using `firebase_core` & `firebase_auth`.
class FirebaseAuthBackend implements AuthBackend {
  bool _firebaseInitialized = false;

  @override
  bool get isFirebaseReady => _firebaseInitialized && Firebase.apps.isNotEmpty;

  @override
  AuthUserInfo? get currentUser {
    if (!isFirebaseReady) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.email == null) return null;
    return AuthUserInfo(
      email: user.email!,
      name: user.displayName,
      phone: user.phoneNumber,
    );
  }

  @override
  Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseInitialized = Firebase.apps.isNotEmpty;
    } catch (_) {
      // Keep running gracefully if google-services.json / firebase_options.dart
      // has not been added to the platform configuration yet.
      _firebaseInitialized = false;
    }
  }

  @override
  Future<AuthUserInfo> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim();
    if (!isFirebaseReady) {
      return AuthUserInfo(email: normalized);
    }
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: normalized,
        password: password,
      );
      return AuthUserInfo(
        email: credential.user?.email ?? normalized,
        name: credential.user?.displayName,
        phone: credential.user?.phoneNumber,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthFailure(
        'Unable to sign in right now. Please check your connection and try again.',
      );
    }
  }

  @override
  Future<AuthUserInfo> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim();
    final cleanPhone = phone.trim();

    if (!isFirebaseReady) {
      return AuthUserInfo(
        email: cleanEmail,
        name: cleanName,
        phone: cleanPhone,
      );
    }

    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      if (cleanName.isNotEmpty) {
        await credential.user?.updateDisplayName(cleanName);
      }
      return AuthUserInfo(
        email: credential.user?.email ?? cleanEmail,
        name: cleanName,
        phone: cleanPhone,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthFailure(
        'Unable to create your account right now. Please try again.',
      );
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    final normalized = email.trim();
    if (!isFirebaseReady) {
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: normalized);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error));
    } catch (_) {
      throw const AuthFailure(
        'Could not send password reset email. Please try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    if (!isFirebaseReady) return;
    await FirebaseAuth.instance.signOut();
  }

  String _mapFirebaseError(FirebaseAuthException error) {
    return switch (error.code) {
      'invalid-email' => 'That email address does not look valid.',
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' => 'No account was found for that email address.',
      'wrong-password' || 'invalid-credential' =>
        'Incorrect email or password. Please try again.',
      'email-already-in-use' =>
        'An account already exists with this email address.',
      'weak-password' =>
        'Please choose a stronger password (at least 6 characters).',
      'operation-not-allowed' =>
        'Email/password accounts are not enabled in Firebase yet.',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'Network error. Check your internet connection and try again.',
      _ => error.message ?? 'Authentication failed (${error.code}).',
    };
  }
}

/// Coordinates authentication calls for the Assetra UI.
class AuthService {
  AuthService({AuthBackend? backend})
      : _backend = backend ?? FirebaseAuthBackend();

  final AuthBackend _backend;

  bool get isFirebaseReady => _backend.isFirebaseReady;
  AuthUserInfo? get currentUser => _backend.currentUser;
  String? get currentUserEmail => _backend.currentUser?.email;

  Future<void> initialize() => _backend.initialize();

  Future<AuthUserInfo> signInWithEmail({
    required String email,
    required String password,
  }) =>
      _backend.signInWithEmail(email: email, password: password);

  Future<AuthUserInfo> registerWithEmail({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) =>
      _backend.registerWithEmail(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );

  Future<void> sendPasswordResetEmail(String email) =>
      _backend.sendPasswordResetEmail(email);

  Future<void> signOut() => _backend.signOut();
}
