import '../main.dart';
import '../models/product.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static const _table = 'products';

  String get _userId {
    final user = supabase.auth.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');
    return user.id;
  }

  // ─────────────────────────────── CREATE ─────────────────────────────────

  Future<Product> createProduct(Product product) async {
    final data = await supabase
        .from(_table)
        .insert({...product.toJson(), 'user_id': _userId})
        .select()
        .single();

    return Product.fromJson(data);
  }

  // ─────────────────────────────── READ ───────────────────────────────────

  Future<List<Product>> getProducts({
    String? category,
    String? search,
    SortOption sort = SortOption.nameAsc,
  }) async {
    // Busca todos os produtos do usuário e filtra localmente
    // (evita problema de tipo com encadeamento condicional de .eq())
    final data = await supabase
        .from(_table)
        .select()
        .eq('user_id', _userId);

    var products = data.map((e) => Product.fromJson(e)).toList();

    // Filtro de categoria
    if (category != null && category.isNotEmpty) {
      products = products.where((p) => p.category == category).toList();
    }

    // Filtro de busca
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      products = products
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              (p.description?.toLowerCase().contains(q) ?? false) ||
              p.category.toLowerCase().contains(q))
          .toList();
    }

    // Ordenação
    switch (sort) {
      case SortOption.nameAsc:
        products.sort((a, b) => a.name.compareTo(b.name));
      case SortOption.nameDesc:
        products.sort((a, b) => b.name.compareTo(a.name));
      case SortOption.priceAsc:
        products.sort((a, b) => a.price.compareTo(b.price));
      case SortOption.priceDesc:
        products.sort((a, b) => b.price.compareTo(a.price));
      case SortOption.quantityAsc:
        products.sort((a, b) => a.quantity.compareTo(b.quantity));
      case SortOption.lowStock:
        products.sort((a, b) => a.quantity.compareTo(b.quantity));
    }

    return products;
  }

  Future<Product?> getProductById(String id) async {
    final data = await supabase
        .from(_table)
        .select()
        .eq('id', id)
        .eq('user_id', _userId)
        .maybeSingle();

    return data != null ? Product.fromJson(data) : null;
  }

  Future<List<String>> getCategories() async {
    final data = await supabase
        .from(_table)
        .select('category')
        .eq('user_id', _userId);

    final categories = data
        .map((e) => e['category'] as String)
        .toSet()
        .toList()
      ..sort();

    return categories;
  }

  Future<StockSummary> getStockSummary() async {
    final products = await getProducts();

    return StockSummary(
      totalProducts: products.length,
      totalItems: products.fold(0, (sum, p) => sum + p.quantity),
      totalValue: products.fold(0.0, (sum, p) => sum + (p.price * p.quantity)),
      lowStockCount: products.where((p) => p.isLowStock).length,
      outOfStockCount: products.where((p) => p.isOutOfStock).length,
    );
  }

  // ─────────────────────────────── UPDATE ─────────────────────────────────

  Future<Product> updateProduct(Product product) async {
    if (product.id == null) throw Exception('Produto sem ID.');

    final data = await supabase
        .from(_table)
        .update({
          ...product.toJson(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', product.id!)
        .eq('user_id', _userId)
        .select()
        .single();

    return Product.fromJson(data);
  }

  Future<Product> updateQuantity(String id, int newQuantity) async {
    if (newQuantity < 0) throw Exception('Quantidade não pode ser negativa.');

    final data = await supabase
        .from(_table)
        .update({
          'quantity': newQuantity,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id)
        .eq('user_id', _userId)
        .select()
        .single();

    return Product.fromJson(data);
  }

  // ─────────────────────────────── DELETE ─────────────────────────────────

  Future<void> deleteProduct(String id) async {
    await supabase
        .from(_table)
        .delete()
        .eq('id', id)
        .eq('user_id', _userId);
  }

  Future<void> deleteAllProducts() async {
    await supabase.from(_table).delete().eq('user_id', _userId);
  }
}

enum SortOption {
  nameAsc,
  nameDesc,
  priceAsc,
  priceDesc,
  quantityAsc,
  lowStock,
}

class StockSummary {
  final int totalProducts;
  final int totalItems;
  final double totalValue;
  final int lowStockCount;
  final int outOfStockCount;

  const StockSummary({
    required this.totalProducts,
    required this.totalItems,
    required this.totalValue,
    required this.lowStockCount,
    required this.outOfStockCount,
  });
}