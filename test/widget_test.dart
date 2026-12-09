import 'package:provider/provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:foodprint_flutter/api/auth_service.dart';
import 'package:foodprint_flutter/main.dart';

void main() {
  testWidgets('Home page shows module list', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthService(),
        child: const FoodPrintApp(),
      ),
    );

    expect(find.text('FoodPrint'), findsOneWidget);
    expect(find.text('Food Catalog'), findsOneWidget);
  });
}
