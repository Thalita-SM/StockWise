import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../models/product.dart';
import '../widgets/app_text_field.dart';
import '../widgets/loading_button.dart';

class ProductFormScreen extends StatefulWidget {
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _db = DatabaseService();

  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late TextEditingController _quantityController;
  late TextEditingController _minStockController;

  String _selectedCategory = 'Geral';
  bool _loading = false;

  bool get _isEditing => widget.product != null;

  static const _categories = [
    'Geral',
    'Eletrônicos',
    'Alimentos',
    'Roupas',
    'Ferramentas',
    'Livros',
    'Beleza',
    'Esportes',
    'Brinquedos',
    'Casa e Jardim',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _priceController =
        TextEditingController(text: p != null ? p.price.toStringAsFixed(2) : '');
    _quantityController =
        TextEditingController(text: p?.quantity.toString() ?? '');
    _minStockController =
        TextEditingController(text: p?.minStock.toString() ?? '5');
    _selectedCategory = p?.category ?? 'Geral';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final price =
          double.parse(_priceController.text.replaceAll(',', '.'));
      final quantity = int.parse(_quantityController.text);
      final minStock = int.parse(_minStockController.text);

      if (_isEditing) {
        final updated = widget.product!.copyWith(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          category: _selectedCategory,
          price: price,
          quantity: quantity,
          minStock: minStock,
        );
        await _db.updateProduct(updated);
      } else {
        final product = Product(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          category: _selectedCategory,
          price: price,
          quantity: quantity,
          minStock: minStock,
        );
        await _db.createProduct(product);
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              _isEditing ? 'Produto atualizado!' : 'Produto criado!'),
          backgroundColor: const Color(0xFF00C896),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro: $e'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar produto' : 'Novo produto'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSection('Informações básicas', [
                AppTextField(
                  controller: _nameController,
                  label: 'Nome do produto *',
                  hint: 'Ex: Notebook Dell Inspiron',
                  icon: Icons.label_outline,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Informe o nome do produto.';
                    }
                    if (v.trim().length < 2) return 'Nome muito curto.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _descriptionController,
                  label: 'Descrição (opcional)',
                  hint: 'Breve descrição do produto',
                  icon: Icons.notes,
                  maxLines: 3,
                ),
                const SizedBox(height: 14),
                _buildCategoryDropdown(),
              ]),
              const SizedBox(height: 20),
              _buildSection('Preço e estoque', [
                AppTextField(
                  controller: _priceController,
                  label: 'Preço (R\$) *',
                  hint: '0,00',
                  icon: Icons.attach_money,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*[.,]?\d{0,2}')),
                  ],
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Informe o preço.';
                    }
                    final d = double.tryParse(v.replaceAll(',', '.'));
                    if (d == null || d < 0) return 'Preço inválido.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _quantityController,
                        label: 'Quantidade *',
                        hint: '0',
                        icon: Icons.inventory_outlined,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Informe a quantidade.';
                          }
                          final n = int.tryParse(v);
                          if (n == null || n < 0) return 'Valor inválido.';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: AppTextField(
                        controller: _minStockController,
                        label: 'Mín. de alerta',
                        hint: '5',
                        icon: Icons.warning_amber_outlined,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        validator: (v) {
                          if (v == null || v.isEmpty) return null;
                          final n = int.tryParse(v);
                          if (n == null || n < 0) return 'Valor inválido.';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ]),
              const SizedBox(height: 32),
              LoadingButton(
                onPressed: _handleSave,
                loading: _loading,
                label: _isEditing ? 'Salvar alterações' : 'Criar produto',
                icon: _isEditing ? Icons.save : Icons.add,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF00C896),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCategory,
      decoration: InputDecoration(
        labelText: 'Categoria',
        prefixIcon: const Icon(Icons.category_outlined),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Theme.of(context).inputDecorationTheme.fillColor,
      ),
      items: _categories
          .map((cat) =>
              DropdownMenuItem(value: cat, child: Text(cat)))
          .toList(),
      onChanged: (v) => setState(() => _selectedCategory = v ?? 'Geral'),
    );
  }
}
