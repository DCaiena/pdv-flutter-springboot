import '../models/sale.dart';
import 'api_service.dart';
import 'auth_service.dart';

class SaleService {
  // Criar nova venda
  static Future<Sale> createSale({
    required List<SaleItem> items,
    required String paymentMethod,
    double? discount,
    String? notes,
  }) async {
    try {
      final token = await AuthService.getToken();
      if (token == null) throw ApiException('Usuário não autenticado');

      final total = items.fold(0.0, (sum, item) => sum + item.subtotal);
      final finalTotal = discount != null ? total - discount : total;

      final saleData = {
        'items': items.map((item) => item.toJson()).toList(),
        'total': finalTotal,
        'payment_method': paymentMethod,
        'discount': discount,
        'notes': notes,
      };

      final response = await ApiService.post(
        '/sales',
        data: saleData,
        token: token,
      );

      return Sale.fromJson(response['sale']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao criar venda: $e');
    }
  }

  // Buscar vendas
  static Future<List<Sale>> getSales({
    int page = 1,
    int limit = 20,
    DateTime? startDate,
    DateTime? endDate,
    String? paymentMethod,
  }) async {
    try {
      final token = await AuthService.getToken();
      
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };
      
      if (startDate != null) {
        queryParams['start_date'] = startDate.toIso8601String();
      }
      
      if (endDate != null) {
        queryParams['end_date'] = endDate.toIso8601String();
      }
      
      if (paymentMethod != null && paymentMethod.isNotEmpty) {
        queryParams['payment_method'] = paymentMethod;
      }

      final response = await ApiService.get(
        '/sales',
        token: token,
        queryParams: queryParams,
      );

      final salesData = response['sales'] as List;
      return salesData.map((sale) => Sale.fromJson(sale)).toList();
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar vendas: $e');
    }
  }

  // Buscar venda por ID
  static Future<Sale> getSaleById(String saleId) async {
    try {
      final token = await AuthService.getToken();
      
      final response = await ApiService.get(
        '/sales/$saleId',
        token: token,
      );

      return Sale.fromJson(response['sale']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar venda: $e');
    }
  }

  // Cancelar venda
  static Future<Sale> cancelSale(String saleId, String reason) async {
    try {
      final token = await AuthService.getToken();
      if (token == null) throw ApiException('Usuário não autenticado');
      
      final response = await ApiService.put(
        '/sales/$saleId/cancel',
        data: {'reason': reason},
        token: token,
      );

      return Sale.fromJson(response['sale']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao cancelar venda: $e');
    }
  }

  // Relatório de vendas diárias
  static Future<Map<String, dynamic>> getDailySalesReport({DateTime? date}) async {
    try {
      final token = await AuthService.getToken();
      
      final queryParams = <String, String>{};
      if (date != null) {
        queryParams['date'] = date.toIso8601String().split('T')[0];
      }
      
      final response = await ApiService.get(
        '/sales/reports/daily',
        token: token,
        queryParams: queryParams,
      );

      return response['report'];
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar relatório diário: $e');
    }
  }

  // Relatório de vendas mensais
  static Future<Map<String, dynamic>> getMonthlySalesReport({
    int? year,
    int? month,
  }) async {
    try {
      final token = await AuthService.getToken();
      
      final queryParams = <String, String>{};
      if (year != null) {
        queryParams['year'] = year.toString();
      }
      if (month != null) {
        queryParams['month'] = month.toString();
      }
      
      final response = await ApiService.get(
        '/sales/reports/monthly',
        token: token,
        queryParams: queryParams,
      );

      return response['report'];
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar relatório mensal: $e');
    }
  }

  // Top produtos vendidos
  static Future<List<Map<String, dynamic>>> getTopProducts({
    DateTime? startDate,
    DateTime? endDate,
    int limit = 10,
  }) async {
    try {
      final token = await AuthService.getToken();
      
      final queryParams = <String, String>{
        'limit': limit.toString(),
      };
      
      if (startDate != null) {
        queryParams['start_date'] = startDate.toIso8601String();
      }
      
      if (endDate != null) {
        queryParams['end_date'] = endDate.toIso8601String();
      }
      
      final response = await ApiService.get(
        '/sales/reports/top-products',
        token: token,
        queryParams: queryParams,
      );

      return List<Map<String, dynamic>>.from(response['products']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar top produtos: $e');
    }
  }

  // Estatísticas de vendas
  static Future<Map<String, dynamic>> getSalesStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final token = await AuthService.getToken();
      
      final queryParams = <String, String>{};
      
      if (startDate != null) {
        queryParams['start_date'] = startDate.toIso8601String();
      }
      
      if (endDate != null) {
        queryParams['end_date'] = endDate.toIso8601String();
      }
      
      final response = await ApiService.get(
        '/sales/statistics',
        token: token,
        queryParams: queryParams,
      );

      return response['statistics'];
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar estatísticas: $e');
    }
  }
}