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
    required String identifier,
    required String password,
  }) async {
    if (name.trim().isEmpty || identifier.trim().isEmpty || password.length < 6) {
      throw const ValidationFailure(
        'Please fill in all fields (password min 6 characters).',
      );
    }
    if (_apiClient.isConfigured) {
      final cleanIdentifier = identifier.trim();
      final isEmail = cleanIdentifier.contains('@');
      final email = isEmail ? cleanIdentifier.toLowerCase() : '$cleanIdentifier@hopkid.in';
      final phone = isEmail ? null : cleanIdentifier;
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'fullName': name.trim(),
          'email': email,
          'phone': ?phone,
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
      await login(identifier: email, password: password);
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
