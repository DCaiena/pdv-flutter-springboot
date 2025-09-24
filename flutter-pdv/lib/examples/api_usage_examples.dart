import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/sale.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/product_service.dart';
import '../services/sale_service.dart';

/// Exemplo de como usar os serviços de API
class ApiExampleUsage {
  
  /// Exemplo de login
  static Future<void> loginExample(String email, String password) async {
    try {
      final user = await AuthService.login(email, password);
      print('Login realizado com sucesso: ${user.name}');
    } catch (e) {
      print('Erro no login: $e');
    }
  }

  /// Exemplo de carregar produtos
  static Future<void> loadProductsExample() async {
    try {
      final products = await ProductService.getProducts(
        page: 1,
        limit: 20,
        search: 'coca', // Buscar produtos com "coca" no nome
        category: 'Bebidas',
      );
      
      print('Produtos carregados: ${products.length}');
      for (final product in products) {
        print('- ${product.name}: R\$ ${product.price.toStringAsFixed(2)}');
      }
    } catch (e) {
      print('Erro ao carregar produtos: $e');
    }
  }

  /// Exemplo de buscar produto por código de barras
  static Future<void> scanBarcodeExample(String barcode) async {
    try {
      final product = await ProductService.getProductByBarcode(barcode);
      if (product != null) {
        print('Produto encontrado: ${product.name}');
        print('Preço: R\$ ${product.price.toStringAsFixed(2)}');
        print('Estoque: ${product.stock} unidades');
      } else {
        print('Produto não encontrado');
      }
    } catch (e) {
      print('Erro ao buscar produto: $e');
    }
  }

  /// Exemplo de criar uma venda
  static Future<void> createSaleExample() async {
    try {
      final items = [
        SaleItem(
          productId: '1',
          productName: 'Coca-Cola 350ml',
          price: 4.50,
          quantity: 2,
          subtotal: 9.00,
        ),
        SaleItem(
          productId: '2',
          productName: 'Pão de Açúcar',
          price: 6.90,
          quantity: 1,
          subtotal: 6.90,
        ),
      ];

      final sale = await SaleService.createSale(
        items: items,
        paymentMethod: 'dinheiro',
        discount: 1.00, // R$ 1,00 de desconto
        notes: 'Cliente preferencial',
      );

      print('Venda criada com sucesso!');
      print('ID: ${sale.id}');
      print('Total: R\$ ${sale.total.toStringAsFixed(2)}');
    } catch (e) {
      print('Erro ao criar venda: $e');
    }
  }

  /// Exemplo de carregar relatório diário
  static Future<void> loadDailyReportExample() async {
    try {
      final report = await SaleService.getDailySalesReport(
        date: DateTime.now(),
      );

      print('Relatório do dia:');
      print('Total de vendas: R\$ ${report['total_sales']}');
      print('Número de transações: ${report['transaction_count']}');
      print('Ticket médio: R\$ ${report['average_ticket']}');
    } catch (e) {
      print('Erro ao carregar relatório: $e');
    }
  }

  /// Exemplo de verificar produtos com estoque baixo
  static Future<void> checkLowStockExample() async {
    try {
      final lowStockProducts = await ProductService.getLowStockProducts(
        threshold: 10, // Produtos com menos de 10 unidades
      );

      if (lowStockProducts.isNotEmpty) {
        print('⚠️  Produtos com estoque baixo:');
        for (final product in lowStockProducts) {
          print('- ${product.name}: ${product.stock} unidades');
        }
      } else {
        print('✅ Todos os produtos têm estoque adequado');
      }
    } catch (e) {
      print('Erro ao verificar estoque: $e');
    }
  }

  /// Exemplo de carregar top produtos
  static Future<void> loadTopProductsExample() async {
    try {
      final topProducts = await SaleService.getTopProducts(
        startDate: DateTime.now().subtract(const Duration(days: 30)),
        endDate: DateTime.now(),
        limit: 5,
      );

      print('Top 5 produtos mais vendidos (últimos 30 dias):');
      for (int i = 0; i < topProducts.length; i++) {
        final product = topProducts[i];
        print('${i + 1}. ${product['name']} - ${product['quantity_sold']} vendidos');
      }
    } catch (e) {
      print('Erro ao carregar top produtos: $e');
    }
  }

  /// Exemplo completo de um fluxo de venda
  static Future<void> completeSaleFlowExample() async {
    try {
      // 1. Verificar se o usuário está logado
      final isLoggedIn = await AuthService.isLoggedIn();
      if (!isLoggedIn) {
        print('Usuário não está logado');
        return;
      }

      // 2. Buscar produto por código de barras
      final product = await ProductService.getProductByBarcode('7894900011012');
      if (product == null) {
        print('Produto não encontrado');
        return;
      }

      // 3. Verificar estoque
      if (product.stock < 1) {
        print('Produto sem estoque');
        return;
      }

      // 4. Criar item da venda
      final item = SaleItem(
        productId: product.id,
        productName: product.name,
        price: product.price,
        quantity: 1,
        subtotal: product.price,
      );

      // 5. Processar venda
      final sale = await SaleService.createSale(
        items: [item],
        paymentMethod: 'cartao',
      );

      // 6. Atualizar estoque
      await ProductService.updateStock(product.id, product.stock - 1);

      print('✅ Venda processada com sucesso!');
      print('Produto: ${product.name}');
      print('Total: R\$ ${sale.total.toStringAsFixed(2)}');
      print('Novo estoque: ${product.stock - 1}');

    } catch (e) {
      print('❌ Erro no fluxo de venda: $e');
    }
  }
}

/// Widget de exemplo mostrando como usar em uma tela
class ApiExampleScreen extends StatefulWidget {
  const ApiExampleScreen({super.key});

  @override
  State<ApiExampleScreen> createState() => _ApiExampleScreenState();
}

class _ApiExampleScreenState extends State<ApiExampleScreen> {
  bool isLoading = false;
  String result = '';

  Future<void> _runExample(Future<void> Function() example) async {
    setState(() {
      isLoading = true;
      result = '';
    });

    try {
      await example();
      setState(() {
        result = 'Operação executada com sucesso!';
      });
    } catch (e) {
      setState(() {
        result = 'Erro: $e';
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exemplos de Uso da API'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: isLoading ? null : () => _runExample(() => 
                ApiExampleUsage.loadProductsExample()
              ),
              child: const Text('Carregar Produtos'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: isLoading ? null : () => _runExample(() => 
                ApiExampleUsage.checkLowStockExample()
              ),
              child: const Text('Verificar Estoque Baixo'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: isLoading ? null : () => _runExample(() => 
                ApiExampleUsage.loadDailyReportExample()
              ),
              child: const Text('Relatório Diário'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: isLoading ? null : () => _runExample(() => 
                ApiExampleUsage.completeSaleFlowExample()
              ),
              child: const Text('Fluxo Completo de Venda'),
            ),
            const SizedBox(height: 16),
            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (result.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: result.startsWith('Erro') ? Colors.red[100] : Colors.green[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(result),
              ),
          ],
        ),
      ),
    );
  }
}