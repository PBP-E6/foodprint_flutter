import 'package:flutter_test/flutter_test.dart';

import 'package:foodprint_flutter/features/custom_meals/models/custom_meal.dart';

void main() {
  test('paket anonim: owner null, items kosong, angka dari server', () {
    final m = CustomMeal.fromJson({
      'id': 1,
      'name': 'Makan Siang',
      'description': '',
      'owner': null,
      'is_owner': false,
      'is_public': true,
      'image_url': '',
      'total_emission': 1.0,
      'total_grams': 380,
      'item_count': 3,
      'level': 'rendah',
      'level_label': 'Rendah',
      'items': [],
    });
    expect(m.owner, isNull);
    expect(m.isOwner, false);
    expect(m.items, isEmpty);
    expect(m.totalEmission, 1.0);
    expect(m.levelLabel, 'Rendah');
  });

  test('total_emission boleh berupa string, item memakai emission_kg', () {
    final m = CustomMeal.fromJson({
      'id': 2,
      'name': 'Steak',
      'owner': 'demo',
      'is_owner': true,
      'is_public': false,
      'total_emission': '15.0000',
      'total_grams': 250,
      'item_count': 1,
      'level': 'tinggi',
      'items': [
        {
          'id': 9,
          'food': 4,
          'food_name': 'Daging sapi',
          'food_category': 'protein',
          'carbon_per_kg': 60,
          'quantity_grams': 250,
          'emission_kg': 15.0,
        },
      ],
    });
    expect(m.totalEmission, 15.0);
    expect(m.isOwner, true);
    expect(m.levelLabel, 'Tinggi'); // fallback kalau level_label tidak ada
    expect(m.items.single.categoryLabel, 'Protein');
    expect(m.items.single.emissionKg, 15.0);
  });
}
