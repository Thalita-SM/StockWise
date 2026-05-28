class Product {
  final String? id;
  final String name;
  final String? description;
  final String category;
  final double price;
  final int quantity;
  final int minStock;
  final String? imageUrl;
  final String? userId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Product({
    this.id,
    required this.name,
    this.description,
    required this.category,
    required this.price,
    required this.quantity,
    this.minStock = 5,
    this.imageUrl,
    this.userId,
    this.createdAt,
    this.updatedAt,
  });

  bool get isLowStock => quantity <= minStock && quantity > 0;
  bool get isOutOfStock => quantity == 0;

  StockStatus get stockStatus {
    if (isOutOfStock) return StockStatus.outOfStock;
    if (isLowStock) return StockStatus.low;
    return StockStatus.ok;
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String?,
      name: json['name'] as String,
      description: json['description'] as String?,
      category: json['category'] as String? ?? 'Geral',
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'] as int,
      minStock: json['min_stock'] as int? ?? 5,
      imageUrl: json['image_url'] as String?,
      userId: json['user_id'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'quantity': quantity,
      'min_stock': minStock,
      'image_url': imageUrl,
      'user_id': userId,
    };
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    double? price,
    int? quantity,
    int? minStock,
    String? imageUrl,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      minStock: minStock ?? this.minStock,
      imageUrl: imageUrl ?? this.imageUrl,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

enum StockStatus { ok, low, outOfStock }
