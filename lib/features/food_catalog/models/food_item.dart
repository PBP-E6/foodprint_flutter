/// Satu makanan dari endpoint /api/v1/foods/.
class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryLabel,
    required this.carbonPerKg,
    required this.description,
    required this.imageUrl,
    required this.source,
  });

  final int id;
  final String name;
  final String category;
  final String categoryLabel;

  /// kg CO2e per 1 kg makanan.
  final double carbonPerKg;
  final String description;
  final String imageUrl;
  final String source;

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'] as int,
      name: json['name'] as String,
      category: json['category'] as String,
      categoryLabel: (json['category_label'] ?? json['category']) as String,
      // DRF mengirim DecimalField sebagai teks ("2.370") agar presisinya terjaga.
      carbonPerKg: double.parse(json['carbon_per_kg'].toString()),
      description: (json['description'] ?? '') as String,
      imageUrl: (json['image_url'] ?? '') as String,
      source: (json['source'] ?? 'manual') as String,
    );
  }
}

/// Kategori makanan dari /api/v1/foods/categories/.
class FoodCategory {
  const FoodCategory({required this.value, required this.label});

  final String value;
  final String label;

  factory FoodCategory.fromJson(Map<String, dynamic> json) {
    return FoodCategory(
      value: json['value'] as String,
      label: json['label'] as String,
    );
  }
}

/// Satu halaman hasil dari endpoint daftar (format pagination DRF).
class FoodPage {
  const FoodPage({
    required this.items,
    required this.count,
    required this.hasNext,
  });

  final List<FoodItem> items;
  final int count;
  final bool hasNext;
}
