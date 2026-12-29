import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class LocalAuthException implements Exception {
  const LocalAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LocalAuthService {
  LocalAuthService(this._prefs)
    : _isLoggedIn = _prefs.getBool(_isLoggedInKey) ?? false,
      _email = _prefs.getString(_emailKey) ?? defaultEmail,
      _displayName = _prefs.getString(_displayNameKey) ?? defaultDisplayName;

  static const defaultEmail = 'user@packwise.app';
  static const defaultDisplayName = 'Traveler';

  static const _isLoggedInKey = 'packwise_is_logged_in';
  static const _emailKey = 'packwise_logged_in_email';
  static const _displayNameKey = 'packwise_logged_in_name';

  final SharedPreferences _prefs;
  final _authController = StreamController<bool>.broadcast();
  bool _isLoggedIn;
  String _email;
  String _displayName;

  Stream<bool> get authStateChanges => _authController.stream;

  bool get isLoggedIn => _isLoggedIn;

  String get currentEmail => _email;

  String get currentDisplayName => _displayName;

  Future<void> signIn({required String name, required String email}) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim();
    if (normalizedName.isEmpty) {
      throw const LocalAuthException('Enter your name to continue.');
    }
    if (normalizedEmail.isEmpty) {
      throw const LocalAuthException('Enter your email address to continue.');
    }

    if (!await _prefs.setBool(_isLoggedInKey, true) ||
        !await _prefs.setString(_emailKey, normalizedEmail) ||
        !await _prefs.setString(_displayNameKey, normalizedName)) {
      throw const LocalAuthException(
        'Could not save your login session on this device.',
      );
    }

    _isLoggedIn = true;
    _email = normalizedEmail;
    _displayName = normalizedName;
    if (!_authController.isClosed) _authController.add(true);
  }

  Future<void> signOut() async {
    if (!await _prefs.setBool(_isLoggedInKey, false)) {
      throw const LocalAuthException('Could not log out on this device.');
    }
    _isLoggedIn = false;
    if (!_authController.isClosed) _authController.add(false);
  }

  Future<void> dispose() => _authController.close();
}
