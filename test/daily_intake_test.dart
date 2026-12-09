import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodprint_flutter/api/auth_service.dart';
import 'package:foodprint_flutter/features/daily_intake/models/consumption_log.dart';
import 'package:foodprint_flutter/features/daily_intake/screens/daily_intake_page.dart';
import 'package:foodprint_flutter/features/daily_intake/utils/intake_dates.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _rice = {
  'id': 1,
  'food': 3,
  'food_name': 'Nasi putih',
  'category': 'karbohidrat',
  'grams': 150,
  'meal': 'makan_siang',
  'meal_label': 'Makan siang',
  'date': '2026-12-09',
  'note': 'beli di kantin',
  'emission': 0.6,
  'level': 'Sedang',
  'created_at': '2026-12-09T12:30:00+07:00',
};

Future<AuthService> _auth({bool loggedIn = true}) async {
  SharedPreferences.setMockInitialValues(
    loggedIn ? {'token': 'abc123', 'username': 'william'} : {},
  );
  final auth = AuthService();
  await auth.load();
  return auth;
}

Widget _app(AuthService auth, {http.Client? client}) {
  return ChangeNotifierProvider.value(
    value: auth,
    child: MaterialApp(home: DailyIntakePage(client: client)),
  );
}

void main() {
  test('ConsumptionLog reads the api json', () {
    final log = ConsumptionLog.fromJson(_rice);
    expect(log.foodName, 'Nasi putih');
    expect(log.mealLabel, 'Makan siang');
    expect(log.emission, 0.6);
    expect(log.date, DateTime(2026, 12, 9));
  });

  test('Dates are formatted like the website and the api', () {
    expect(formatLongDate(DateTime(2026, 12, 9)), 'Rabu, 9 Des 2026');
    expect(formatApiDate(DateTime(2026, 1, 5)), '2026-01-05');
  });

  testWidgets('Guest is asked to log in', (tester) async {
    await tester.pumpWidget(_app(await _auth(loggedIn: false)));
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Logs are loaded with the token and shown', (tester) async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response(jsonEncode([_rice]), 200);
    });

    await tester.pumpWidget(_app(await _auth(), client: client));
    await tester.pumpAndSettle();

    expect(sent.headers['Authorization'], 'Token abc123');
    expect(sent.url.path, '/api/v1/intake/');
    expect(sent.url.queryParameters['date'], formatApiDate(DateTime.now()));
    expect(find.text('Nasi putih'), findsNWidgets(2));
    expect(find.text('150 g · Makan siang'), findsOneWidget);
    expect(find.text('0.60 kg'), findsOneWidget);
    expect(find.text('1 makanan tercatat'), findsOneWidget);
    expect(find.text('100% dari total'), findsOneWidget);
  });

  testWidgets('Logs are grouped by meal with the biggest contributor', (
    tester,
  ) async {
    final beef = {
      ..._rice,
      'id': 2,
      'food_name': 'Daging sapi',
      'grams': 100,
      'meal': 'sarapan',
      'meal_label': 'Sarapan',
      'emission': 9.95,
      'level': 'Tinggi',
    };
    final client = MockClient(
      (_) async => http.Response(jsonEncode([_rice, beef]), 200),
    );
    await tester.pumpWidget(_app(await _auth(), client: client));
    await tester.pumpAndSettle();

    // Sarapan tampil sebelum Makan siang, mengikuti urutan di web
    final breakfast = tester.getTopLeft(find.text('Sarapan')).dy;
    final lunch = tester.getTopLeft(find.text('Makan siang')).dy;
    expect(breakfast, lessThan(lunch));
    expect(find.text('9.95 kg CO₂e'), findsOneWidget);
    expect(find.text('Daging sapi'), findsNWidgets(2));
    expect(find.text('94% dari total'), findsOneWidget);
    expect(find.text('2 makanan tercatat'), findsOneWidget);
  });

  testWidgets('Expired token shows a message', (tester) async {
    final client = MockClient(
      (_) async => http.Response('{"detail": "x"}', 401),
    );
    await tester.pumpWidget(_app(await _auth(), client: client));
    await tester.pumpAndSettle();
    expect(
      find.text('Sesi login berakhir. Silakan login lagi.'),
      findsOneWidget,
    );
  });

  group('Form and delete', () {
    late List<http.Request> requests;
    late List<Map<String, dynamic>> logs;
    late http.Response Function(http.Request) onPost;

    MockClient server() => MockClient((request) async {
      requests.add(request);
      final path = request.url.path;
      if (path == '/api/v1/foods/') {
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': null,
            'results': [_food],
          }),
          200,
        );
      }
      if (request.method == 'POST') return onPost(request);
      if (request.method == 'DELETE') {
        logs.clear();
        return http.Response('', 204);
      }
      return http.Response(jsonEncode(logs), 200);
    });

    setUp(() {
      requests = [];
      logs = [];
      onPost = (request) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final created = {
          ..._rice,
          'id': 7,
          'grams': body['grams'],
          'date': body['date'],
        };
        logs.add(created);
        return http.Response(jsonEncode(created), 201);
      };
    });

    Future<void> scrollToSave(WidgetTester tester) async {
      final formList = find.descendant(
        of: find.byType(Form),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Simpan'),
        200,
        scrollable: formList.first,
      );
    }

    Future<void> openForm(WidgetTester tester) async {
      await tester.pumpWidget(_app(await _auth(), client: server()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah catatan'));
      await tester.pumpAndSettle();
    }

    testWidgets('Empty form shows the same messages as the website', (
      tester,
    ) async {
      await openForm(tester);
      await scrollToSave(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Isi porsinya dulu.'), findsOneWidget);
      expect(find.text('Pilih makanan dulu.'), findsOneWidget);
      expect(requests.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('Adding a log sends it and shows it in the list', (
      tester,
    ) async {
      await openForm(tester);
      await tester.tap(find.byKey(const Key('food-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nasi putih').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('grams-field')), '150');
      await tester.tap(find.text('Makan siang'));
      await scrollToSave(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      final post = requests.firstWhere((r) => r.method == 'POST');
      expect(post.headers['Authorization'], 'Token abc123');
      final body = jsonDecode(post.body) as Map<String, dynamic>;
      expect(body['food'], 3);
      expect(body['grams'], 150);
      expect(body['meal'], 'makan_siang');
      expect(find.text('Catatan berhasil ditambahkan'), findsOneWidget);
      expect(find.text('150 g · Makan siang'), findsOneWidget);
    });

    testWidgets('Server validation error is shown under the field', (
      tester,
    ) async {
      onPost = (_) => http.Response(
        jsonEncode({
          'grams': ['Porsi terlalu besar.'],
        }),
        400,
      );
      await openForm(tester);
      await tester.tap(find.byKey(const Key('food-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nasi putih').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('grams-field')), '99999');
      await scrollToSave(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Porsi terlalu besar.'), findsOneWidget);
    });

    testWidgets('Deleting asks for confirmation first', (tester) async {
      logs.add(_rice);
      await tester.pumpWidget(_app(await _auth(), client: server()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Pilihan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Nasi putih?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();
      final delete = requests.firstWhere((r) => r.method == 'DELETE');
      expect(delete.url.path, '/api/v1/intake/1/');
      expect(find.text('Catatan berhasil dihapus'), findsOneWidget);
      expect(
        find.text('Belum ada catatan makan di tanggal ini.'),
        findsOneWidget,
      );
    });
  });
}

const _food = {
  'id': 3,
  'name': 'Nasi putih',
  'category': 'karbohidrat',
  'category_label': 'Karbohidrat',
  'carbon_per_kg': '4.000',
  'description': '',
  'image_url': '',
  'source': 'manual',
};
