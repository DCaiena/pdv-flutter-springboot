import '../models/product.dart';
import 'api_service.dart';
import 'auth_service.dart';

class ProductService {
  // Buscar todos os produtos
  static Future<List<Product>> getProducts({
    int page = 1,
    int limit = 20,
    String? search,
    String? category,
  }) async {
    try {
      final token = await AuthService.getToken();
      
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };
      
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }
      
      if (category != null && category.isNotEmpty) {
        queryParams['category'] = category;
      }

      final response = await ApiService.get(
        '/products',
        token: token,
        queryParams: queryParams,
      );

      final productsData = response['products'] as List;
      return productsData.map((product) => Product.fromJson(product)).toList();
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar produtos: $e');
    }
  }

  // Buscar produto por ID
  static Future<Product> getProductById(String productId) async {
    try {
      final token = await AuthService.getToken();
      
      final response = await ApiService.get(
        '/products/$productId',
        token: token,
      );

      return Product.fromJson(response['product']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar produto: $e');
    }
  }

  // Buscar produto por código de barras
  static Future<Product?> getProductByBarcode(String barcode) async {
    try {
      final token = await AuthService.getToken();
      
      final response = await ApiService.get(
        '/products/barcode/$barcode',
        token: token,
      );

      return Product.fromJson(response['product']);
    } catch (e) {
      if (e is ApiException && e.statusCode == 404) {
        return null; // Produto não encontrado
      }
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao buscar produto por código de barras: $e');
    }
  }

  // Criar novo produto
  static Future<Product> createProduct(Product product) async {
    try {
      final token = await AuthService.getToken();
      if (token == null) throw ApiException('Usuário não autenticado');
      
      final response = await ApiService.post(
        '/products',
        data: product.toJson(),
        token: token,
      );

      return Product.fromJson(response['product']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao criar produto: $e');
    }
  }

  // Atualizar produto
  static Future<Product> updateProduct(String productId, Product product) async {
    try {
      final token = await AuthService.getToken();
      if (token == null) throw ApiException('Usuário não autenticado');
      
      final response = await ApiService.put(
        '/products/$productId',
        data: product.toJson(),
        token: token,
      );

      return Product.fromJson(response['product']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao atualizar produto: $e');
    }
  }

  // Deletar produto
  static Future<void> deleteProduct(String productId) async {
    try {
      final token = await AuthService.getToken();
      if (token == null) throw ApiException('Usuário não autenticado');
      
      await ApiService.delete(
        '/products/$productId',
        token: token,
      );
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao deletar produto: $e');
    }
  }

  // Atualizar estoque
  static Future<Product> updateStock(String productId, int newStock) async {
    try {
      final token = await AuthService.getToken();
      if (token == null) throw ApiException('Usuário não autenticado');
      
      final response = await ApiService.put(
        '/products/$productId/stock',
        data: {'stock': newStock},
        token: token,
      );

      return Product.fromJson(response['product']);
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao atualizar estoque: $e');
    }
  }

  // Buscar categorias
  static Future<List<String>> getCategories() async {
    try {
      final token = await AuthService.getToken();
      
      final response = await ApiService.get(
        '/products/categories',
        token: token,
      );

      final categoriesData = response['categories'] as List;
      return categoriesData.cast<String>();
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar categorias: $e');
    }
  }

  // Buscar produtos com estoque baixo
  static Future<List<Product>> getLowStockProducts({int threshold = 10}) async {
    try {
      final token = await AuthService.getToken();
      
      final response = await ApiService.get(
        '/products/low-stock',
        token: token,
        queryParams: {'threshold': threshold.toString()},
      );

      final productsData = response['products'] as List;
      return productsData.map((product) => Product.fromJson(product)).toList();
    } catch (e) {
      if (e is ApiException) {
        rethrow;
      }
      throw ApiException('Erro ao carregar produtos com estoque baixo: $e');
    }
  }
}