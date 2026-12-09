import 'json_utils.dart';

class CustomMealItem {
  final int food;
  final String foodName;
  final String category;
  final double carbonPerKg;
  final int quantityGrams;
  final double emissionKg;

  const CustomMealItem({
    required this.food,
    required this.foodName,
    required this.category,
    required this.carbonPerKg,
    required this.quantityGrams,
    required this.emissionKg,
  });

  String get categoryLabel => capitalize(category);

  factory CustomMealItem.fromJson(Map<String, dynamic> j) {
    final qty = parseInt(j['quantity_grams']);
    final cpk = parseDouble(j['carbon_per_kg']);
    return CustomMealItem(
      food: parseInt(j['food']),
      foodName: (j['food_name'] ?? '').toString(),
      category: (j['food_category'] ?? '').toString(),
      carbonPerKg: cpk,
      quantityGrams: qty,
      emissionKg: j['emission_kg'] != null
          ? parseDouble(j['emission_kg'])
          : qty / 1000 * cpk,
    );
  }
}

class CustomMeal {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final bool isPublic;
  final bool isOwner;
  final String? owner; 
  final String level; 
  final String levelLabel;
  final double totalEmission;
  final int totalGrams;
  final int itemCount;
  final List<CustomMealItem> items; 

  const CustomMeal({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.isPublic,
    required this.isOwner,
    required this.owner,
    required this.level,
    required this.levelLabel,
    required this.totalEmission,
    required this.totalGrams,
    required this.itemCount,
    required this.items,
  });

  factory CustomMeal.fromJson(Map<String, dynamic> j) {
    final level = (j['level'] ?? 'rendah').toString();
    return CustomMeal(
      id: parseInt(j['id']),
      name: (j['name'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      imageUrl: (j['image_url'] ?? '').toString(),
      isPublic: j['is_public'] == true,
      isOwner: j['is_owner'] == true,
      owner: j['owner'] as String?,
      level: level,
      levelLabel: (j['level_label'] as String?) ?? capitalize(level),
      totalEmission: parseDouble(j['total_emission']),
      totalGrams: parseInt(j['total_grams']),
      itemCount: parseInt(j['item_count']),
      items: ((j['items'] as List?) ?? const [])
          .map(
            (e) => CustomMealItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );
  }
}
