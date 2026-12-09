class MealDraftItem {
  final int foodId;
  final int grams;
  const MealDraftItem(this.foodId, this.grams);
}

class MealDraft {
  final String name;
  final String description;
  final String imageUrl;
  final bool isPublic;
  final List<MealDraftItem> items;

  const MealDraft({
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.isPublic,
    required this.items,
  });
}
