import '../../data/models/food.dart';

String foodServingDisplay(Food food) {
  if (food.description != null && food.description!.trim().isNotEmpty) {
    return food.description!;
  }
  return '${_formatAmount(food.servingSizeAmount)} ${food.servingSizeUnit}';
}

String _formatAmount(num n) {
  if (n is int) return n.toString();
  if (n == n.roundToDouble()) return n.toInt().toString();
  return n.toString();
}
