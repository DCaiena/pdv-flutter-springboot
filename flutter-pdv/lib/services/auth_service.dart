import '../models/user.dart';
import 'api_service.dart';
import 'storage_service.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  // Login
  static Future<User> login(String email, String password) async {
    try {
      final response = await ApiService.post(
        '/auth/login',
        data: {
          'email': email,
          'password': password,
        },
      );

      final token = response['token'];
      final userData = response['user'];

      if (token == null || userData == null) {
        throw ApiException('Resposta de login inválida');
      }

      // Salvar token e dados do usuário
      await StorageService.saveString(_tokenKey, token);
      await StorageService.saveString(_userKey, userData.toString());

      return User.fromJson(userData);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro no login: $e');
    }
  }

  // Logout
  static Future<void> logout() async {
    try {
      final token = await getToken();
      if (token != null) {
        // Tentar fazer logout no servidor
        await ApiService.post('/auth/logout', data: {}, token: token);
      }
    } catch (e) {
      // Ignora erro de logout no servidor
    } finally {
      // Sempre limpa dados locais
      await StorageService.remove(_tokenKey);
      await StorageService.remove(_userKey);
    }
  }

  // Verificar se está logado
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Obter token
  static Future<String?> getToken() async {
    return await StorageService.getString(_tokenKey);
  }

  // Obter usuário atual
  static Future<User?> getCurrentUser() async {
    try {
      final token = await getToken();
      if (token == null) return null;

      final response = await ApiService.get('/auth/me', token: token);
      return User.fromJson(response['user']);
    } catch (e) {
      return null;
    }
  }

  // Validar token
  static Future<bool> validateToken() async {
    try {
      final token = await getToken();
      if (token == null) return false;

      await ApiService.get('/auth/validate', token: token);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Refresh token
  static Future<String?> refreshToken() async {
    try {
      final token = await getToken();
      if (token == null) return null;

      final response = await ApiService.post(
        '/auth/refresh',
        data: {},
        token: token,
      );

      final newToken = response['token'];
      if (newToken != null) {
        await StorageService.saveString(_tokenKey, newToken);
        return newToken;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Alterar senha
  static Future<void> changePassword(String currentPassword, String newPassword) async {
    try {
      final token = await getToken();
      if (token == null) throw ApiException('Usuário não autenticado');

      await ApiService.put(
        '/auth/change-password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
        },
        token: token,
      );
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao alterar senha: $e');
    }
  }

  // Esqueci a senha
  static Future<void> forgotPassword(String email) async {
    try {
      await ApiService.post(
        '/auth/forgot-password',
        data: {'email': email},
      );
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao solicitar recuperação de senha: $e');
    }
  }
}