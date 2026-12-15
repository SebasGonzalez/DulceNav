import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class BetaConsentStore {
  Future<String?> load();
  Future<void> save(String invite);
  Future<void> clear();
}

/// Consent and the invitation exist together in the OS secure store.
/// A nonsecret fail-closed marker prevents a failed credential deletion
/// from silently restoring consent on a later launch.
class SecureBetaConsentStore implements BetaConsentStore {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _key = 'dulcenav.beta.invite.v1';
  static const _blocked = 'dulcenav.beta.prevent_restore.v1';

  @override
  Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    if (prefs.getBool(_blocked) ?? false) return null;
    return _storage.read(key: _key);
  }

  @override
  Future<void> save(String invite) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(_blocked, true)) {
      throw StateError('Consent storage unavailable');
    }
    await _storage.write(key: _key, value: invite);
    if (await _storage.read(key: _key) != invite ||
        !await prefs.setBool(_blocked, false)) {
      throw StateError('Consent storage unavailable');
    }
  }

  @override
  Future<void> clear() async {
    bool blocked = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      blocked = await prefs.setBool(_blocked, true);
    } catch (_) {
      // Still attempt to erase the secret even if the marker failed.
    }
    try {
      await _storage.delete(key: _key);
      if (await _storage.read(key: _key) != null) {
        throw StateError('Consent deletion unavailable');
      }
    } catch (_) {
      throw StateError(blocked
          ? 'Consent deletion unavailable'
          : 'Consent deletion and restart block unavailable');
    }
  }
}
