import 'package:flutter/material.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Todos';

  final List<Map<String, dynamic>> _products = [
    {
      'name': 'Coca-Cola 350ml',
      'price': 4.50,
      'category': 'Bebidas',
      'stock': 48,
      'barcode': '7894900011012',
    },
    {
      'name': 'Pão de Açúcar',
      'price': 6.90,
      'category': 'Padaria',
      'stock': 12,
      'barcode': '7891000053508',
    },
    {
      'name': 'Sabonete Dove',
      'price': 3.25,
      'category': 'Higiene',
      'stock': 25,
      'barcode': '7891150056466',
    },
    {
      'name': 'Arroz 5kg',
      'price': 18.90,
      'category': 'Alimentos',
      'stock': 8,
      'barcode': '7896036098905',
    },
    {
      'name': 'Leite Integral 1L',
      'price': 5.30,
      'category': 'Laticínios',
      'stock': 20,
      'barcode': '7891000100103',
    },
  ];

  final List<String> _categories = [
    'Todos',
    'Bebidas',
    'Padaria',
    'Higiene',
    'Alimentos',
    'Laticínios',
  ];

  List<Map<String, dynamic>> get _filteredProducts {
    List<Map<String, dynamic>> filtered = _products;

    if (_selectedCategory != 'Todos') {
      filtered = filtered.where((product) => product['category'] == _selectedCategory).toList();
    }

    if (_searchController.text.isNotEmpty) {
      filtered = filtered.where((product) {
        return product['name'].toLowerCase().contains(_searchController.text.toLowerCase()) ||
            product['barcode'].contains(_searchController.text);
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Barra de pesquisa
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar produto ou código...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                  onChanged: (value) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Scanner de código de barras')),
                  );
                },
                icon: const Icon(Icons.qr_code_scanner),
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(12),
                ),
              ),
            ],
          ),
        ),

        // Filtro de categorias
        SizedBox(
          height: 50,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final category = _categories[index];
              final isSelected = category == _selectedCategory;
              
              return Container(
                margin: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                  selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                  checkmarkColor: Theme.of(context).colorScheme.primary,
                ),
              );
            },
          ),
        ),

        // Lista de produtos
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _filteredProducts.length,
            itemBuilder: (context, index) {
              final product = _filteredProducts[index];
              return _buildProductCard(context, product);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, Map<String, dynamic> product) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            _getCategoryIcon(product['category']),
            color: Theme.of(context).colorScheme.primary,
            size: 30,
          ),
        ),
        title: Text(
          product['name'],
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('${product['category']} • Código: ${product['barcode']}'),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'Estoque: ${product['stock']}',
                  style: TextStyle(
                    color: product['stock'] < 10 ? Colors.red : Colors.grey[600],
                    fontWeight: product['stock'] < 10 ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'R\$ ${product['price'].toStringAsFixed(2)}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _showProductDetails(context, product),
                  icon: const Icon(Icons.edit, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _addToCart(context, product),
                  icon: const Icon(Icons.add_shopping_cart, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Bebidas':
        return Icons.local_drink;
      case 'Padaria':
        return Icons.bakery_dining;
      case 'Higiene':
        return Icons.soap;
      case 'Alimentos':
        return Icons.fastfood;
      case 'Laticínios':
        return Icons.local_grocery_store;
      default:
        return Icons.inventory;
    }
  }

  void _showProductDetails(BuildContext context, Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(product['name']),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Categoria: ${product['category']}'),
              Text('Preço: R\$ ${product['price'].toStringAsFixed(2)}'),
              Text('Estoque: ${product['stock']} unidades'),
              Text('Código: ${product['barcode']}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fechar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Edição de produto em desenvolvimento')),
                );
              },
              child: const Text('Editar'),
            ),
          ],
        );
      },
    );
  }

  void _addToCart(BuildContext context, Map<String, dynamic> product) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product['name']} adicionado ao carrinho')),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}