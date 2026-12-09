import '../utils/intake_dates.dart';

/// Pilihan waktu makan, sama dengan MEAL_CHOICES di Django.
const Map<String, String> mealChoices = {
  'sarapan': 'Sarapan',
  'makan_siang': 'Makan siang',
  'makan_malam': 'Makan malam',
  'camilan': 'Camilan',
};

/// Data yang dikirim saat menambah atau mengubah catatan.
class LogInput {
  const LogInput({
    required this.foodId,
    required this.grams,
    required this.meal,
    required this.date,
    this.note = '',
  });

  final int foodId;
  final int grams;
  final String meal;
  final DateTime date;
  final String note;

  Map<String, dynamic> toJson() => {
        'food': foodId,
        'grams': grams,
        'meal': meal,
        'date': formatApiDate(date),
        'note': note,
      };
}

/// Satu catatan makan dari endpoint /api/v1/intake/.
class ConsumptionLog {
  const ConsumptionLog({
    required this.id,
    required this.foodId,
    required this.foodName,
    required this.category,
    required this.grams,
    required this.meal,
    required this.mealLabel,
    required this.date,
    required this.note,
    required this.emission,
    required this.level,
  });

  final int id;
  final int foodId;
  final String foodName;
  final String category;
  final int grams;
  final String meal;
  final String mealLabel;
  final DateTime date;
  final String note;

  /// kg CO2e, sudah dihitung server: carbon_per_kg x gram / 1000.
  final double emission;

  /// "Rendah", "Sedang", atau "Tinggi".
  final String level;

  factory ConsumptionLog.fromJson(Map<String, dynamic> json) {
    final meal = json['meal'] as String;
    return ConsumptionLog(
      id: json['id'] as int,
      foodId: json['food'] as int,
      foodName: json['food_name'] as String,
      category: (json['category'] ?? '') as String,
      grams: json['grams'] as int,
      meal: meal,
      mealLabel: (json['meal_label'] ?? mealChoices[meal] ?? meal) as String,
      date: DateTime.parse(json['date'] as String),
      note: (json['note'] ?? '') as String,
      emission: (json['emission'] as num).toDouble(),
      level: json['level'] as String,
    );
  }
}
