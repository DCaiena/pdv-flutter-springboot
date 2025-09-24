import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => 'ApiException: $message';
}

class ApiService {
  static const String baseUrl = 'https://api.pdvsystem.com'; // Substituir pela URL real
  static const Duration timeout = Duration(seconds: 30);
  
  // Headers padrão
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // Headers com autenticação
  static Map<String, String> _authHeaders(String token) => {
    ..._headers,
    'Authorization': 'Bearer $token',
  };

  // GET request
  static Future<Map<String, dynamic>> get(
    String endpoint, {
    String? token,
    Map<String, String>? queryParams,
  }) async {
    try {
      final uri = _buildUri(endpoint, queryParams);
      final headers = token != null ? _authHeaders(token) : _headers;
      
      final response = await http.get(uri, headers: headers).timeout(timeout);
      
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Sem conexão com a internet');
    } on HttpException {
      throw ApiException('Erro na requisição HTTP');
    } catch (e) {
      throw ApiException('Erro inesperado: $e');
    }
  }

  // POST request
  static Future<Map<String, dynamic>> post(
    String endpoint, {
    required Map<String, dynamic> data,
    String? token,
  }) async {
    try {
      final uri = _buildUri(endpoint);
      final headers = token != null ? _authHeaders(token) : _headers;
      final body = jsonEncode(data);
      
      final response = await http.post(uri, headers: headers, body: body).timeout(timeout);
      
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Sem conexão com a internet');
    } on HttpException {
      throw ApiException('Erro na requisição HTTP');
    } catch (e) {
      throw ApiException('Erro inesperado: $e');
    }
  }

  // PUT request
  static Future<Map<String, dynamic>> put(
    String endpoint, {
    required Map<String, dynamic> data,
    String? token,
  }) async {
    try {
      final uri = _buildUri(endpoint);
      final headers = token != null ? _authHeaders(token) : _headers;
      final body = jsonEncode(data);
      
      final response = await http.put(uri, headers: headers, body: body).timeout(timeout);
      
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Sem conexão com a internet');
    } on HttpException {
      throw ApiException('Erro na requisição HTTP');
    } catch (e) {
      throw ApiException('Erro inesperado: $e');
    }
  }

  // DELETE request
  static Future<Map<String, dynamic>> delete(
    String endpoint, {
    String? token,
  }) async {
    try {
      final uri = _buildUri(endpoint);
      final headers = token != null ? _authHeaders(token) : _headers;
      
      final response = await http.delete(uri, headers: headers).timeout(timeout);
      
      return _handleResponse(response);
    } on SocketException {
      throw ApiException('Sem conexão com a internet');
    } on HttpException {
      throw ApiException('Erro na requisição HTTP');
    } catch (e) {
      throw ApiException('Erro inesperado: $e');
    }
  }

  // Construir URI
  static Uri _buildUri(String endpoint, [Map<String, String>? queryParams]) {
    final uri = Uri.parse('$baseUrl$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  // Lidar com a resposta
  static Map<String, dynamic> _handleResponse(http.Response response) {
    final statusCode = response.statusCode;
    
    if (statusCode >= 200 && statusCode < 300) {
      if (response.body.isEmpty) {
        return {'success': true};
      }
      
      try {
        return jsonDecode(response.body);
      } catch (e) {
        throw ApiException('Erro ao decodificar resposta JSON');
      }
    }
    
    // Lidar com erros HTTP
    String errorMessage;
    try {
      final errorData = jsonDecode(response.body);
      errorMessage = errorData['message'] ?? 'Erro desconhecido';
    } catch (e) {
      errorMessage = _getErrorMessage(statusCode);
    }
    
    throw ApiException(errorMessage, statusCode);
  }

  // Mensagens de erro baseadas no status code
  static String _getErrorMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Requisição inválida';
      case 401:
        return 'Não autorizado';
      case 403:
        return 'Acesso negado';
      case 404:
        return 'Recurso não encontrado';
      case 500:
        return 'Erro interno do servidor';
      case 502:
        return 'Servidor indisponível';
      case 503:
        return 'Serviço temporariamente indisponível';
      default:
        return 'Erro na comunicação com o servidor (Código: $statusCode)';
    }
  }
}