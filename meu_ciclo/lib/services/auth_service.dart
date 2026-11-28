import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import 'crypto_service.dart';

/// Conta do app de ciclo (disfarce) + PIN/biometria da área secreta.
/// Conta local por enquanto; o login com Google entra com Firebase Auth (ver README).
class AuthService extends ChangeNotifier {
  late SharedPreferences _prefs;
  final _crypto = CryptoService.instance;
  final _bio = LocalAuthentication();

  Future<void> init() async => _prefs = await SharedPreferences.getInstance();

  bool get loggedIn => _prefs.getBool(Keys.loggedIn) ?? false;
  String get userName => _prefs.getString(Keys.userName) ?? '';
  bool get instructionsSeen => _prefs.getBool(Keys.instructionsSeen) ?? false;
  bool get hasAccount => _prefs.getString(Keys.userHash) != null;

  Future<void> register(String name, String email, String password) async {
    final salt = _crypto.newSalt();
    await _prefs.setString(Keys.userName, name);
    await _prefs.setString(Keys.userEmail, email.trim().toLowerCase());
    await _prefs.setString(Keys.userSalt, salt);
    await _prefs.setString(Keys.userHash, _crypto.hash(password, salt));
    await _prefs.setBool(Keys.loggedIn, true);
    notifyListeners();
  }

  // Normaliza o e-mail para que diferenças de maiúsculas ou espaços não impeçam o acesso.
  Future<bool> login(String email, String password) async {
    final salt = _prefs.getString(Keys.userSalt);
    final ok = salt != null &&
        _prefs.getString(Keys.userEmail) == email.trim().toLowerCase() &&
        _prefs.getString(Keys.userHash) == _crypto.hash(password, salt);
    if (ok) {
      await _prefs.setBool(Keys.loggedIn, true);
      notifyListeners();
    }
    return ok;
  }

  Future<void> markInstructionsSeen() async {
    await _prefs.setBool(Keys.instructionsSeen, true);
    notifyListeners();
  }

  // ---------------- PIN da área secreta ----------------
  Future<bool> hasPin() async => (await _crypto.readSecret(Keys.pinHash)) != null;

  Future<void> setPin(String pin) async {
    final salt = _crypto.newSalt();
    await _crypto.writeSecret(Keys.pinSalt, salt);
    await _crypto.writeSecret(Keys.pinHash, _crypto.hash(pin, salt));
  }

  Future<bool> checkPin(String pin) async {
    final salt = await _crypto.readSecret(Keys.pinSalt);
    final h = await _crypto.readSecret(Keys.pinHash);
    return salt != null && h == _crypto.hash(pin, salt);
  }

  Future<bool> biometricAvailable() async {
    try {
      return await _bio.canCheckBiometrics && await _bio.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  bool get biometricEnabled => _prefs.getBool(Keys.biometric) ?? false;
  Future<void> setBiometric(bool v) async => _prefs.setBool(Keys.biometric, v);

  Future<bool> authenticateBiometric() async {
    try {
      return await _bio.authenticate(
        localizedReason: 'Confirme sua identidade',
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }
}
