import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import '../../data/api_client.dart';
import '../../domain/models/models.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.error,
    this.biometricEnabled = false,
  });

  final AppUser? user;
  final bool isLoading;
  final String? error;
  final bool biometricEnabled;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AppUser? user,
    bool? isLoading,
    String? error,
    bool? biometricEnabled,
    bool clearUser = false,
    bool clearError = false,
  }) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      );
}

const _storage = FlutterSecureStorage();
final _localAuth = LocalAuthentication();

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState(isLoading: true)) {
    _init();
  }

  Future<void> _init() async {
    try {
      final token = await _storage.read(key: 'ft_token');
      final biometricEnabled =
          (await _storage.read(key: 'ft_biometric_enabled')) == 'true';

      if (token == null) {
        state = AuthState(biometricEnabled: biometricEnabled);
        return;
      }

      try {
        final data = await ApiClient.me();
        final userStr = await _storage.read(key: 'ft_user');
        AppUser user;
        if (userStr != null) {
          user = AppUser.fromJson(jsonDecode(userStr) as Map<String, dynamic>);
        } else {
          user = AppUser.fromJson(data);
        }
        state = AuthState(user: user, biometricEnabled: biometricEnabled);
      } catch (e) {
        if (ApiClient.isTimeoutError(e)) {
          // Render cold start: use cached user to avoid forcing re-login
          final userStr = await _storage.read(key: 'ft_user');
          if (userStr != null) {
            final user = AppUser.fromJson(
                jsonDecode(userStr) as Map<String, dynamic>);
            state = AuthState(user: user, biometricEnabled: biometricEnabled);
            return;
          }
        }
        // Token invalid (401) or no cached user — force re-login
        await _storage.deleteAll();
        state = AuthState(biometricEnabled: biometricEnabled);
      }
    } catch (_) {
      await _storage.deleteAll();
      state = const AuthState();
    }
  }

  Future<void> login(String username, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _attemptLogin(username, password);
    } catch (e) {
      if (ApiClient.isTimeoutError(e)) {
        // Render cold start: inform user and retry automatically
        state = state.copyWith(
          error: 'El servidor está iniciando, reintentando…',
        );
        await Future.delayed(const Duration(seconds: 6));
        try {
          await _attemptLogin(username, password);
        } catch (e2) {
          state =
              state.copyWith(isLoading: false, error: ApiClient.parseError(e2));
        }
      } else {
        state = state.copyWith(isLoading: false, error: ApiClient.parseError(e));
      }
    }
  }

  Future<void> _attemptLogin(String username, String password) async {
    final data = await ApiClient.login(username, password);
    await _saveSession(data);
    final biometricEnabled =
        (await _storage.read(key: 'ft_biometric_enabled')) == 'true';
    state = AuthState(
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
      biometricEnabled: biometricEnabled,
    );
  }

  Future<void> register(
      String name, String username, String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await ApiClient.register(name, username, email, password);
      await _saveSession(data);
      state = AuthState(
          user: AppUser.fromJson(data['user'] as Map<String, dynamic>));
    } catch (e) {
      state = state.copyWith(isLoading: false, error: ApiClient.parseError(e));
    }
  }

  // ── Biometric ─────────────────────────────────────────────────────

  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (_) {
      return false;
    }
  }

  Future<void> enableBiometric(String username, String password) async {
    await _storage.write(key: 'ft_biometric_user', value: username);
    await _storage.write(key: 'ft_biometric_pass', value: password);
    await _storage.write(key: 'ft_biometric_enabled', value: 'true');
    state = state.copyWith(biometricEnabled: true);
  }

  Future<void> disableBiometric() async {
    await _storage.delete(key: 'ft_biometric_user');
    await _storage.delete(key: 'ft_biometric_pass');
    await _storage.write(key: 'ft_biometric_enabled', value: 'false');
    state = state.copyWith(biometricEnabled: false);
  }

  /// Returns true if biometric auth succeeded and login was triggered.
  /// Returns false if user cancelled or hardware not available.
  Future<bool> loginWithBiometric() async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Verificá tu identidad para ingresar',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      if (!authenticated) return false;

      final username = await _storage.read(key: 'ft_biometric_user');
      final password = await _storage.read(key: 'ft_biometric_pass');
      if (username == null || password == null) return false;

      await login(username, password);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Session ────────────────────────────────────────────────────────

  Future<void> logout() async {
    final biometricEnabled =
        (await _storage.read(key: 'ft_biometric_enabled')) == 'true';
    final bioUser = await _storage.read(key: 'ft_biometric_user');
    final bioPass = await _storage.read(key: 'ft_biometric_pass');

    await _storage.deleteAll();

    // Re-save biometric creds so they survive logout
    if (biometricEnabled && bioUser != null && bioPass != null) {
      await _storage.write(key: 'ft_biometric_enabled', value: 'true');
      await _storage.write(key: 'ft_biometric_user', value: bioUser);
      await _storage.write(key: 'ft_biometric_pass', value: bioPass);
    }

    state = AuthState(biometricEnabled: biometricEnabled);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    await _storage.write(key: 'ft_token', value: data['token'] as String);
    await _storage.write(key: 'ft_user', value: jsonEncode(data['user']));
  }
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());
