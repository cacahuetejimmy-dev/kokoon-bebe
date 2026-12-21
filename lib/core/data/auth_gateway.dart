import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

/// Erreur de connexion, avec un message prêt à afficher.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Connexion par e-mail et mot de passe. Interface séparée de Firebase pour
/// pouvoir tester les écrans sans serveur.
abstract class AuthGateway {
  /// uid de la personne connectée (null = déconnectée).
  Stream<String?> get uidChanges;
  String? get currentUid;
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway(this.auth);
  final FirebaseAuth auth;

  @override
  Stream<String?> get uidChanges => auth.authStateChanges().map((u) => u?.uid);
  @override
  String? get currentUid => auth.currentUser?.uid;

  Future<void> _guard(Future<void> Function() f) async {
    try {
      await f();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(switch (e.code) {
        'invalid-email' => 'Cette adresse e-mail n’est pas valide.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' => 'E-mail ou mot de passe incorrect.',
        'email-already-in-use' =>
          'Un compte existe déjà avec cet e-mail. Connectez-vous.',
        'weak-password' => 'Mot de passe trop court : 8 caractères minimum.',
        'network-request-failed' =>
          'Pas de connexion internet. La première connexion demande le réseau.',
        'too-many-requests' =>
          'Trop d’essais. Réessayez dans quelques minutes.',
        _ => 'Connexion impossible (${e.code}).',
      });
    }
  }

  @override
  Future<void> signIn(String email, String password) => _guard(
    () => auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );
  @override
  Future<void> signUp(String email, String password) => _guard(
    () => auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );
  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => auth.sendPasswordResetEmail(email: email.trim()));
  @override
  Future<void> signOut() => auth.signOut();
}

/// Connexion en mémoire (tests et démo).
class MemoryAuthGateway implements AuthGateway {
  final _accounts = <String, String>{};
  final _ctrl = StreamController<String?>.broadcast();
  String? _uid;

  String _uidOf(String email) => 'u_${email.trim().toLowerCase().hashCode}';

  @override
  Stream<String?> get uidChanges async* {
    yield _uid;
    yield* _ctrl.stream;
  }

  @override
  String? get currentUid => _uid;

  void _set(String? uid) {
    _uid = uid;
    _ctrl.add(uid);
  }

  @override
  Future<void> signIn(String email, String password) async {
    final key = email.trim().toLowerCase();
    if (_accounts[key] != password) {
      throw const AuthFailure('E-mail ou mot de passe incorrect.');
    }
    _set(_uidOf(key));
  }

  @override
  Future<void> signUp(String email, String password) async {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthFailure(
        'Un compte existe déjà avec cet e-mail. Connectez-vous.',
      );
    }
    if (password.length < 8) {
      throw const AuthFailure(
        'Mot de passe trop court : 8 caractères minimum.',
      );
    }
    _accounts[key] = password;
    _set(_uidOf(key));
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async => _set(null);
}
