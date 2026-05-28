import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../models/product.dart';
import '../widgets/stock_badge.dart';
import '../widgets/summary_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseService();
  final _auth = AuthService();

  List<Product> _products = [];
  bool _loading = true;
  String? _error;
  String _search = '';
  String? _selectedCategory;
  List<String> _categories = [];
  SortOption _sort = SortOption.nameAsc;
  StockSummary? _summary;

  final _searchController = TextEditingController();
  final _currencyFormat =
      NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _db.getProducts(
            category: _selectedCategory, search: _search, sort: _sort),
        _db.getCategories(),
        _db.getStockSummary(),
      ]);
      if (!mounted) return;
      setState(() {
        _products = results[0] as List<Product>;
        _categories = results[1] as List<String>;
        _summary = results[2] as StockSummary;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Excluir produto'),
        content: Text('Deseja excluir "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _db.deleteProduct(product.id!);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${product.name}" excluído.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFFF6B6B),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _logout() async {
    await _auth.logout();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final userName =
        _auth.currentUser?.userMetadata?['full_name'] as String? ??
            _auth.currentUser?.email?.split('@').first ??
            'usuário';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('StockWise'),
            Text(
              'Olá, $userName',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400,
                  color: Color(0xFF00C896)),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () =>
                Navigator.pushNamed(context, '/profile').then((_) => _loadData()),
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF00C896).withOpacity(0.15),
              child: const Icon(Icons.person, size: 18,
                  color: Color(0xFF00C896)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Sair',
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.pushNamed(context, '/product/new')
                .then((_) => _loadData()),
        backgroundColor: const Color(0xFF00C896),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Produto', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: const Color(0xFF00C896),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _buildError()
                : _buildContent(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildSummary()),
        SliverToBoxAdapter(child: _buildSearchBar()),
        SliverToBoxAdapter(child: _buildFilters()),
        if (_products.isEmpty)
          SliverFillRemaining(child: _buildEmpty())
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => _buildProductTile(_products[i]),
              childCount: _products.length,
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildSummary() {
    if (_summary == null) return const SizedBox.shrink();
    return Container(
      height: 120,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        children: [
          SummaryCard(
            label: 'Produtos',
            value: _summary!.totalProducts.toString(),
            icon: Icons.inventory_2_outlined,
            color: const Color(0xFF4ECDC4),
          ),
          SummaryCard(
            label: 'Itens em estoque',
            value: _summary!.totalItems.toString(),
            icon: Icons.layers_outlined,
            color: const Color(0xFF00C896),
          ),
          SummaryCard(
            label: 'Valor total',
            value: _currencyFormat.format(_summary!.totalValue),
            icon: Icons.attach_money_rounded,
            color: const Color(0xFF6C63FF),
          ),
          SummaryCard(
            label: 'Estoque baixo',
            value: _summary!.lowStockCount.toString(),
            icon: Icons.warning_amber_rounded,
            color: const Color(0xFFFFB800),
          ),
          SummaryCard(
            label: 'Sem estoque',
            value: _summary!.outOfStockCount.toString(),
            icon: Icons.remove_circle_outline,
            color: const Color(0xFFFF6B6B),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: TextField(
        controller: _searchController,
        onChanged: (v) {
          setState(() => _search = v);
          _loadData();
        },
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          hintText: 'Buscar produtos...',
          suffixIcon: _search.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _search = '');
                    _loadData();
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          // Filtro de categoria
          _FilterChip(
            label: 'Todos',
            selected: _selectedCategory == null,
            onTap: () {
              setState(() => _selectedCategory = null);
              _loadData();
            },
          ),
          ..._categories.map((cat) => _FilterChip(
                label: cat,
                selected: _selectedCategory == cat,
                onTap: () {
                  setState(() => _selectedCategory =
                      _selectedCategory == cat ? null : cat);
                  _loadData();
                },
              )),
          const SizedBox(width: 8),
          // Ordenação
          PopupMenuButton<SortOption>(
            onSelected: (v) {
              setState(() => _sort = v);
              _loadData();
            },
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF00C896)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sort, size: 16, color: Color(0xFF00C896)),
                  const SizedBox(width: 4),
                  Text('Ordenar',
                      style: const TextStyle(
                          color: Color(0xFF00C896), fontSize: 13)),
                ],
              ),
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(value: SortOption.nameAsc, child: Text('Nome A-Z')),
              PopupMenuItem(
                  value: SortOption.nameDesc, child: Text('Nome Z-A')),
              PopupMenuItem(
                  value: SortOption.priceAsc, child: Text('Menor preço')),
              PopupMenuItem(
                  value: SortOption.priceDesc, child: Text('Maior preço')),
              PopupMenuItem(
                  value: SortOption.lowStock, child: Text('Estoque baixo')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductTile(Product product) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Slidable(
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          children: [
            SlidableAction(
              onPressed: (_) => Navigator.pushNamed(
                context,
                '/product/edit',
                arguments: {'product': product},
              ).then((_) => _loadData()),
              backgroundColor: const Color(0xFF4ECDC4),
              foregroundColor: Colors.white,
              icon: Icons.edit,
              label: 'Editar',
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
            ),
            SlidableAction(
              onPressed: (_) => _deleteProduct(product),
              backgroundColor: const Color(0xFFFF6B6B),
              foregroundColor: Colors.white,
              icon: Icons.delete,
              label: 'Excluir',
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
          ],
        ),
        child: Card(
          child: InkWell(
            onTap: () => Navigator.pushNamed(
              context,
              '/product/detail',
              arguments: {'product': product},
            ).then((_) => _loadData()),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _categoryColor(product.category).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _categoryIcon(product.category),
                      color: _categoryColor(product.category),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              product.category,
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade500),
                            ),
                            const SizedBox(width: 8),
                            StockBadge(status: product.stockStatus),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _currencyFormat.format(product.price),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF00C896),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${product.quantity} un.',
                        style: TextStyle(
                          fontSize: 12,
                          color: product.isOutOfStock
                              ? const Color(0xFFFF6B6B)
                              : product.isLowStock
                                  ? const Color(0xFFFFB800)
                                  : Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            _search.isNotEmpty
                ? 'Nenhum produto encontrado'
                : 'Nenhum produto cadastrado',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 8),
          Text(
            _search.isNotEmpty
                ? 'Tente outra busca'
                : 'Toque em + para adicionar',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  Color _categoryColor(String category) {
    const colors = {
      'Eletrônicos': Color(0xFF6C63FF),
      'Alimentos': Color(0xFFFF8C42),
      'Roupas': Color(0xFFFF6B9D),
      'Ferramentas': Color(0xFF4ECDC4),
      'Livros': Color(0xFFFFB800),
    };
    return colors[category] ?? const Color(0xFF00C896);
  }

  IconData _categoryIcon(String category) {
    const icons = {
      'Eletrônicos': Icons.devices,
      'Alimentos': Icons.fastfood,
      'Roupas': Icons.checkroom,
      'Ferramentas': Icons.build,
      'Livros': Icons.menu_book,
    };
    return icons[category] ?? Icons.inventory_2_outlined;
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF00C896)
                : Colors.transparent,
            border: Border.all(
              color: selected
                  ? const Color(0xFF00C896)
                  : Colors.grey.shade300,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.grey.shade600,
              fontSize: 13,
              fontWeight:
                  selected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}
