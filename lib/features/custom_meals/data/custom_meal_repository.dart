import '../models/custom_meal.dart';

import 'package:foodprint_flutter/features/food_catalog/models/food_item.dart';

import '../models/meal_draft.dart';

class MealApiException implements Exception {
  final String message;
  final int? statusCode;
  const MealApiException(this.message, [this.statusCode]);

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

class MealValidationException implements Exception {
  final List<String> messages;
  const MealValidationException(this.messages);

  @override
  String toString() => messages.join('\n');
}

String mealErrorText(Object e) {
  if (e is MealValidationException) return e.messages.join('\n');
  if (e is MealApiException) return e.message;
  return 'Terjadi kesalahan. Coba lagi.';
}

abstract class CustomMealRepository {
  Future<List<CustomMeal>> fetchMeals({
    String q = '',
    String scope = 'all',
    String level = '',
  });

  Future<CustomMeal> fetchMeal(int id);

  Future<List<FoodItem>> fetchFoods();

  Future<String> saveMeal(MealDraft draft, {int? id});

  Future<bool> setPublic(int id, bool value);

  Future<void> deleteMeal(int id);
}
