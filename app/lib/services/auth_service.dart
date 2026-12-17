import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// A signed-in learner.
class AppUser {
  const AppUser({required this.id, required this.email});
  final String id;
  final String email;
}

/// Error with a message that can be shown to the learner as it is.
class AuthException implements Exception {
  AuthException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

/// Accounts and learner profiles (AM-01, AM-03, AM-04, AM-05, AM-06).
abstract class AuthService {
  bool get isDemoMode;
  Future<AppUser?> currentUser();
  Future<AppUser> signUp(String email, String password);
  Future<AppUser> logIn(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> logOut();
  Future<UserProfile?> loadProfile(AppUser user);
  Future<void> saveProfile(AppUser user, UserProfile profile);
}

/// Firebase Authentication for accounts, Cloud Firestore (users/{uid}) for the profile.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({fb.FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? fb.FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  final fb.FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  bool get isDemoMode => false;

  AppUser _wrap(fb.User u) => AppUser(id: u.uid, email: u.email ?? '');

  @override
  Future<AppUser?> currentUser() async {
    final u = _auth.currentUser;
    return u == null ? null : _wrap(u);
  }

  @override
  Future<AppUser> signUp(String email, String password) => _guard(() async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    return _wrap(cred.user!);
  });

  @override
  Future<AppUser> logIn(String email, String password) => _guard(() async {
    final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    return _wrap(cred.user!);
  });

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> logOut() => _auth.signOut();

  @override
  Future<UserProfile?> loadProfile(AppUser user) async {
    final snap = await _db.collection('users').doc(user.id).get();
    return UserProfile.fromJson(snap.data());
  }

  @override
  Future<void> saveProfile(AppUser user, UserProfile profile) => _db.collection('users').doc(user.id).set({
    ...profile.toJson(),
    'email': user.email,
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(e.code, _message(e.code));
    }
  }

  static String _message(String code) => switch (code) {
    'invalid-email' => 'Enter a valid email address, like name@example.com.',
    'user-not-found' => 'No account was found with this email. Sign up first.',
    'wrong-password' => 'Wrong password. Try again or reset it.',
    // Newer Firebase projects hide which of the two was wrong, to protect accounts.
    'invalid-credential' => 'Email or password is incorrect.',
    'email-already-in-use' => 'An account with this email already exists. Log in instead.',
    'weak-password' => 'Password is too weak: use at least 8 characters with a letter and a number.',
    'too-many-requests' => 'Too many attempts. Wait a minute and try again.',
    'network-request-failed' => 'No internet connection. Check it and try again.',
    _ => 'Something went wrong ($code). Please try again.',
  };
}

/// Demo mode: accounts kept on this device so the app works before Firebase is set up.
/// Passwords are stored only as salted SHA-256 hashes.
class LocalAuthService implements AuthService {
  static const _usersKey = 'demo_users';
  static const _sessionKey = 'demo_session';

  @override
  bool get isDemoMode => true;

  Future<Map<String, dynamic>> _users(SharedPreferences p) async =>
      (jsonDecode(p.getString(_usersKey) ?? '{}') as Map).cast<String, dynamic>();

  String _hash(String email, String password) => sha256.convert(utf8.encode('langusic:$email:$password')).toString();

  @override
  Future<AppUser?> currentUser() async {
    final p = await SharedPreferences.getInstance();
    final email = p.getString(_sessionKey);
    return email == null ? null : AppUser(id: email, email: email);
  }

  @override
  Future<AppUser> signUp(String email, String password) async {
    final p = await SharedPreferences.getInstance();
    final key = email.trim().toLowerCase();
    final users = await _users(p);
    if (users.containsKey(key)) {
      throw AuthException('email-already-in-use', 'An account with this email already exists. Log in instead.');
    }
    users[key] = {'hash': _hash(key, password)};
    await p.setString(_usersKey, jsonEncode(users));
    await p.setString(_sessionKey, key);
    return AppUser(id: key, email: key);
  }

  @override
  Future<AppUser> logIn(String email, String password) async {
    final p = await SharedPreferences.getInstance();
    final key = email.trim().toLowerCase();
    final user = (await _users(p))[key] as Map<String, dynamic>?;
    if (user == null) throw AuthException('user-not-found', 'No account was found with this email. Sign up first.');
    if (user['hash'] != _hash(key, password)) throw AuthException('wrong-password', 'Wrong password. Try again or reset it.');
    await p.setString(_sessionKey, key);
    return AppUser(id: key, email: key);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    throw AuthException('demo-mode', 'Password reset emails need Firebase, which is not set up in this demo build.');
  }

  @override
  Future<void> logOut() async => (await SharedPreferences.getInstance()).remove(_sessionKey);

  @override
  Future<UserProfile?> loadProfile(AppUser user) async {
    final raw = (await SharedPreferences.getInstance()).getString('demo_profile_${user.id}');
    return raw == null ? null : UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> saveProfile(AppUser user, UserProfile profile) async =>
      (await SharedPreferences.getInstance()).setString('demo_profile_${user.id}', jsonEncode(profile.toJson()));
}
