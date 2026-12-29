import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'local_auth_service.dart';

class LocalDataStore {
  LocalDataStore(this._prefs, this._authService);

  final SharedPreferences _prefs;
  final LocalAuthService _authService;
  final Random _random = Random.secure();

  List<Map<String, dynamic>> readRows(String collection) {
    final stored = _prefs.getString(_storageKey(collection));
    if (stored == null) return [];
    final decoded = jsonDecode(stored);
    if (decoded is! List) {
      throw FormatException('Saved $collection data is not a list.');
    }

    return decoded.map((row) {
      if (row is! Map) {
        throw FormatException('Saved $collection contains an invalid entry.');
      }
      return Map<String, dynamic>.from(row);
    }).toList();
  }

  Future<void> writeRows(
    String collection,
    List<Map<String, dynamic>> rows,
  ) async {
    final saved = await _prefs.setString(
      _storageKey(collection),
      jsonEncode(rows),
    );
    if (!saved) {
      throw StateError('Could not save $collection on this device.');
    }
  }

  String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}'
      '${_random.nextInt(0x7fffffff).toRadixString(16)}';

  String _storageKey(String collection) {
    final email = _authService.currentEmail.trim().toLowerCase();
    if (email.isEmpty) {
      throw StateError('Log in before accessing local PackWise data.');
    }
    final profileId = base64Url.encode(utf8.encode(email));
    return 'packwise_data_${profileId}_$collection';
  }
}
