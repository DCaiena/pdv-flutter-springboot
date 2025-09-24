# 🔌 Serviços de API - PDV System

Esta documentação explica como usar os serviços de API criados para o sistema PDV.

## 📁 Estrutura dos Serviços

```
lib/
├── services/
│   ├── api_service.dart      # Serviço base para requisições HTTP
│   ├── auth_service.dart     # Autenticação e autorização
│   ├── storage_service.dart  # Armazenamento local
│   ├── product_service.dart  # Gestão de produtos
│   └── sale_service.dart     # Gestão de vendas
├── models/
│   ├── user.dart            # Modelo do usuário
│   ├── product.dart         # Modelo do produto
│   └── sale.dart            # Modelo da venda
└── examples/
    └── api_usage_examples.dart # Exemplos de uso
```

## 🚀 Configuração Inicial

### 1. Instalar Dependências

```bash
flutter pub get
```

### 2. Configurar URL da API

Edite o arquivo `lib/services/api_service.dart` e altere a URL base:

```dart
static const String baseUrl = 'https://sua-api.com/api';
```

### 3. Inicializar Storage

No `main.dart`, inicialize o serviço de storage:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.init();
  runApp(const MyApp());
}
```

## 📚 Como Usar os Serviços

### 🔐 Autenticação

```dart
import '../services/auth_service.dart';

// Login
try {
  final user = await AuthService.login('email@example.com', 'senha123');
  print('Logado como: ${user.name}');
} catch (e) {
  print('Erro no login: $e');
}

// Verificar se está logado
final isLoggedIn = await AuthService.isLoggedIn();

// Logout
await AuthService.logout();

// Obter usuário atual
final user = await AuthService.getCurrentUser();
```

### 📦 Produtos

```dart
import '../services/product_service.dart';

// Buscar produtos
final products = await ProductService.getProducts(
  page: 1,
  limit: 20,
  search: 'coca',
  category: 'Bebidas',
);

// Buscar por código de barras
final product = await ProductService.getProductByBarcode('123456789');

// Atualizar estoque
await ProductService.updateStock('product_id', 50);

// Produtos com estoque baixo
final lowStock = await ProductService.getLowStockProducts(threshold: 10);
```

### 💰 Vendas

```dart
import '../services/sale_service.dart';
import '../models/sale.dart';

// Criar venda
final items = [
  SaleItem(
    productId: '1',
    productName: 'Produto A',
    price: 10.00,
    quantity: 2,
    subtotal: 20.00,
  ),
];

final sale = await SaleService.createSale(
  items: items,
  paymentMethod: 'dinheiro',
  discount: 2.00,
);

// Relatórios
final dailyReport = await SaleService.getDailySalesReport();
final topProducts = await SaleService.getTopProducts(limit: 5);
```

## 🔧 Tratamento de Erros

Todos os serviços usam a classe `ApiException` para erros:

```dart
try {
  final products = await ProductService.getProducts();
} on ApiException catch (e) {
  if (e.statusCode == 401) {
    // Token expirado, fazer login novamente
    Navigator.pushReplacement(context, LoginScreen());
  } else {
    // Mostrar erro para o usuário
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.message)),
    );
  }
} catch (e) {
  // Erro inesperado
  print('Erro inesperado: $e');
}
```

## 📡 Estados de Conectividade

Para lidar com falta de internet, use o padrão:

```dart
try {
  final data = await ApiService.get('/endpoint');
  // Usar dados da API
} on ApiException catch (e) {
  if (e.message.contains('internet')) {
    // Usar dados do cache local
    final cachedData = await StorageService.getJson('cached_data');
    if (cachedData != null) {
      // Usar dados do cache
    }
  }
}
```

## 🎯 Exemplos Práticos

### Fluxo de Login Completo

```dart
class LoginScreen extends StatefulWidget {
  // ... código do widget

  Future<void> _performLogin() async {
    setState(() => _isLoading = true);
    
    try {
      final user = await AuthService.login(_email, _password);
      
      // Salvar dados do usuário localmente se necessário
      await StorageService.saveJson('user', user.toJson());
      
      // Navegar para dashboard
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => DashboardScreen()),
      );
    } on ApiException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
}
```

### Carregamento de Produtos com Cache

```dart
class ProductsPage extends StatefulWidget {
  // ... código do widget

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    
    try {
      final products = await ProductService.getProducts();
      
      // Salvar no cache
      await StorageService.saveJson('products_cache', {
        'data': products.map((p) => p.toJson()).toList(),
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
      
      setState(() {
        _products = products;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      // Tentar usar cache
      final cached = await StorageService.getJson('products_cache');
      if (cached != null) {
        final data = cached['data'] as List;
        setState(() {
          _products = data.map((p) => Product.fromJson(p)).toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }
}
```

## 🔒 Segurança

- **Tokens**: Armazenados de forma segura usando SharedPreferences
- **Refresh**: Tokens são automaticamente renovados quando necessário
- **Timeout**: Todas as requisições têm timeout de 30 segundos
- **HTTPS**: Sempre use HTTPS em produção

## 📊 Monitoramento

Para monitorar as chamadas de API, você pode adicionar logs:

```dart
// No ApiService, adicione logs:
print('🌐 ${method.toUpperCase()} $endpoint');
print('📤 Request: $data');
print('📥 Response: ${response.statusCode}');
```

## 🧪 Testes

Para testar os serviços, use mocks:

```dart
// Exemplo de teste
testWidgets('Should load products', (tester) async {
  // Mock do serviço
  when(mockProductService.getProducts())
    .thenAnswer((_) async => [mockProduct]);
  
  // Testar widget
  await tester.pumpWidget(ProductsPage());
  await tester.pump();
  
  expect(find.text('Produto Mock'), findsOneWidget);
});
```

## 📝 Notas Importantes

1. **Sempre trate erros** - Use try/catch em todas as chamadas
2. **Cache inteligente** - Salve dados importantes localmente
3. **Loading states** - Sempre mostre loading durante requisições
4. **Offline first** - Implemente funcionalidade offline quando possível
5. **Retry logic** - Implemente retry automático para operações críticas

## 🆘 Solução de Problemas

### Erro 401 (Não autorizado)
- Token expirado ou inválido
- Fazer login novamente

### Erro 403 (Acesso negado)
- Usuário sem permissão
- Verificar role do usuário

### Erro 404 (Não encontrado)
- Endpoint não existe
- Verificar URL da API

### Erro de conexão
- Verificar internet
- Usar dados do cache

### Timeout
- Verificar velocidade da internet
- Aumentar timeout se necessário

---

Para mais exemplos, consulte o arquivo `lib/examples/api_usage_examples.dart`.