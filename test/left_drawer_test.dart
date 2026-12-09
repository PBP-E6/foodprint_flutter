import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:foodprint_flutter/api/auth_service.dart';
import 'package:foodprint_flutter/main.dart';

void main() {
  testWidgets('Drawer lists every module', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthService(),
        child: const FoodPrintApp(),
      ),
    );

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    final drawer = find.byType(Drawer);
    expect(
      find.descendant(of: drawer, matching: find.text('Home')),
      findsOneWidget,
    );
    for (final module in modules) {
      expect(
        find.descendant(of: drawer, matching: find.text(module.name)),
        findsOneWidget,
      );
    }
  });

  testWidgets('Drawer opens the module page', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthService(),
        child: const FoodPrintApp(),
      ),
    );

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.text('Eco-Alternatives'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Eco-Alternatives'), findsOneWidget);
    expect(
      find.text(
        'Bagikan dan temukan saran makanan pengganti yang lebih rendah karbon.',
      ),
      findsOneWidget,
    );
  });
}
