import '../../../core/errors/failures.dart';
import '../../../core/network/api_client.dart';
import '../../../domain/repositories/auth_repository.dart';
import '../datasources/local/hopkid_local_storage.dart';

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;
  final HopkidLocalStorage _localStorage;

  AuthRepositoryImpl(this._apiClient, this._localStorage);

  @override
  Future<bool> hasActiveSession() async {
    final token = await _localStorage.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<bool> hasSeenOnboarding() => _localStorage.hasSeenOnboarding();

  @override
  Future<void> markOnboardingSeen() => _localStorage.setOnboardingSeen();

  @override
  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    if (identifier.trim().isEmpty || password.length < 6) {
      throw const ValidationFailure(
        'Please enter a valid mobile/email and password (min 6 characters).',
      );
    }
    if (_apiClient.isConfigured) {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'identifier': identifier.trim(),
          'password': password,
          'deviceName': 'Hopkid Flutter App',
        },
      );
      final raw = response.data;
      final payload = (raw?['data'] is Map<String, dynamic>)
          ? raw!['data'] as Map<String, dynamic>
          : raw;
      final token = payload?['accessToken'] as String?;
      final refreshToken = payload?['refreshToken'] as String?;
      if (token != null && token.isNotEmpty) {
        await _localStorage.saveTokens(token: token, refreshToken: refreshToken);
        return;
      }
      throw const ServerFailure('Authentication response missing access token.');
    }
    await _localStorage.saveTokens(token: 'hopkid_session_token');
  }

  @override
  Future<void> signup({
    required String name,
    required String email,
    String? phone,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPhone = phone?.replaceAll(RegExp(r'\D'), '');
    if (cleanName.length < 2) {
      throw const ValidationFailure('Please enter your full name.');
    }
    if (cleanEmail.isEmpty ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail)) {
      throw const ValidationFailure('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw const ValidationFailure('Password must be at least 6 characters.');
    }
    if (_apiClient.isConfigured) {
      final hasPhone = cleanPhone != null && cleanPhone.isNotEmpty;
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'fullName': cleanName,
          'email': cleanEmail,
          if (hasPhone) 'phone': cleanPhone,
          'password': password,
          'deviceName': 'Hopkid Flutter App',
        },
      );
      final raw = response.data;
      final payload = (raw?['data'] is Map<String, dynamic>)
          ? raw!['data'] as Map<String, dynamic>
          : raw;
      final token = payload?['accessToken'] as String?;
      final refreshToken = payload?['refreshToken'] as String?;
      if (token != null && token.isNotEmpty) {
        await _localStorage.saveTokens(token: token, refreshToken: refreshToken);
        return;
      }
      await login(identifier: cleanEmail, password: password);
      return;
    }
    await _localStorage.saveTokens(token: 'hopkid_session_token');
  }

  @override
  Future<void> loginWithGoogle() async {
    await _localStorage.saveTokens(token: 'hopkid_google_session');
  }

  @override
  Future<void> loginWithApple() async {
    await _localStorage.saveTokens(token: 'hopkid_apple_session');
  }

  @override
  Future<void> logout() async {
    if (_apiClient.isConfigured) {
      final refreshToken = await _localStorage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          await _apiClient.post<dynamic>(
            '/auth/logout',
            data: {'refreshToken': refreshToken},
          );
        } catch (_) {}
      }
    }
    await _localStorage.clearTokens();
  }
}
