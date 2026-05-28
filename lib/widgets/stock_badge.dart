import 'package:flutter/material.dart';
import '../models/product.dart';

class StockBadge extends StatelessWidget {
  final StockStatus status;

  const StockBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      StockStatus.ok => ('Em estoque', const Color(0xFF00C896)),
      StockStatus.low => ('Estoque baixo', const Color(0xFFFFB800)),
      StockStatus.outOfStock => ('Sem estoque', const Color(0xFFFF6B6B)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
