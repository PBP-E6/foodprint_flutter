import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foodprint_flutter/api/auth_service.dart';
import 'package:foodprint_flutter/features/eco_alternatives/models/eco_alternative.dart';
import 'package:foodprint_flutter/features/eco_alternatives/screens/eco_alternatives_page.dart';
import 'package:foodprint_flutter/features/eco_alternatives/services/eco_api.dart';
import 'package:foodprint_flutter/features/eco_alternatives/utils/eco_format.dart';
import 'package:foodprint_flutter/features/food_catalog/services/food_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _swap = {
  'id': 1,
  'title': 'Ganti daging sapi dengan tempe',
  'content': 'Tempe tinggi protein dan jauh lebih rendah emisi.',
  'author': 'rafif',
  'created_at': '2026-12-09T10:00:00Z',
  'original_food': 4,
  'original_food_name': 'Daging sapi',
  'original_carbon': '60.000',
  'alternative_food': 9,
  'alternative_food_name': 'Tempe',
  'alternative_carbon': '2.100',
  'upvote_count': 3,
  'has_upvoted': false,
  'reply_count': 1,
  'can_edit': false,
};

const _tip = {
  'id': 2,
  'title': 'Bawa bekal sendiri',
  'content': 'Kurangi kemasan sekali pakai.',
  'author': 'demo',
  'created_at': '2026-12-08T10:00:00Z',
  'original_food': null,
  'original_food_name': null,
  'original_carbon': null,
  'alternative_food': null,
  'alternative_food_name': null,
  'alternative_carbon': null,
  'upvote_count': 0,
  'has_upvoted': false,
  'reply_count': 0,
  'can_edit': true,
};

Future<AuthService> _auth({bool loggedIn = false}) async {
  SharedPreferences.setMockInitialValues(
    loggedIn ? {'token': 'abc123', 'username': 'rafif'} : {},
  );
  final auth = AuthService();
  await auth.load();
  return auth;
}

Widget _app(AuthService auth, {http.Client? client}) {
  return ChangeNotifierProvider.value(
    value: auth,
    child: MaterialApp(home: EcoAlternativesPage(client: client)),
  );
}

void main() {
  group('Model', () {
    test('Swap topic reads decimals sent as text and computes savings', () {
      final topic = EcoAlternative.fromJson(_swap);
      expect(topic.isSwap, true);
      expect(topic.originalCarbon, 60.0);
      expect(topic.alternativeCarbon, 2.1);
      expect(topic.carbonSaved, closeTo(57.9, 1e-9));
      expect(topic.savedPercent, 97);
      expect(topic.replies, isEmpty);
    });

    test('General tip has no foods and no savings', () {
      final topic = EcoAlternative.fromJson(_tip);
      expect(topic.isSwap, false);
      expect(topic.savedPercent, isNull);
      expect(topic.canEdit, true);
    });

    test('Detail json fills replies and falls back to is_owner', () {
      final topic = EcoAlternative.fromJson({
        ..._swap,
        'reply_count': null,
        'replies': [
          {
            'id': 5,
            'author': 'demo',
            'content': 'Setuju!',
            'created_at': '2026-12-09T11:00:00Z',
            'is_owner': true,
          },
        ],
      });
      expect(topic.replyCount, 1);
      expect(topic.replies.single.content, 'Setuju!');
      expect(topic.replies.single.canDelete, true);
    });

    test('Upvote copy keeps everything else', () {
      final topic = EcoAlternative.fromJson(_swap);
      final upvoted = topic.withUpvote(upvoted: true, count: 4);
      expect(upvoted.hasUpvoted, true);
      expect(upvoted.upvoteCount, 4);
      expect(upvoted.title, topic.title);
      expect(upvoted.savedPercent, topic.savedPercent);
    });

    test('Input sends null foods for a general tip', () {
      const input = EcoInput(title: 'Tips', content: 'Isi');
      expect(input.toJson(), {
        'title': 'Tips',
        'content': 'Isi',
        'original_food': null,
        'alternative_food': null,
      });
    });

    test('Post time is short when recent and a date when old', () {
      final now = DateTime(2026, 12, 9, 12);
      expect(formatPostTime(now, now: now), 'baru saja');
      expect(
        formatPostTime(now.subtract(const Duration(minutes: 5)), now: now),
        '5 menit lalu',
      );
      expect(
        formatPostTime(now.subtract(const Duration(hours: 3)), now: now),
        '3 jam lalu',
      );
      expect(
        formatPostTime(now.subtract(const Duration(days: 2)), now: now),
        '2 hari lalu',
      );
      expect(formatPostTime(DateTime(2026, 11, 1), now: now), '1 Nov 2026');
    });
  });

  group('Api', () {
    test('List sends search and sort, and accepts paginated json', () async {
      late http.Request sent;
      final api = EcoApi(
        await _auth(),
        client: MockClient((request) async {
          sent = request;
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'results': [_swap],
            }),
            200,
          );
        }),
      );
      final topics = await api.fetchTopics(query: 'tempe', sort: 'upvotes');
      expect(sent.url.path, '/api/v1/eco-alternatives/');
      expect(sent.url.queryParameters, {'q': 'tempe', 'sort': 'upvotes'});
      expect(sent.headers.containsKey('Authorization'), false);
      expect(topics.single.title, 'Ganti daging sapi dengan tempe');
    });

    test('Upvote posts with the token and reads the new count', () async {
      late http.Request sent;
      final api = EcoApi(
        await _auth(loggedIn: true),
        client: MockClient((request) async {
          sent = request;
          return http.Response(
            jsonEncode({'has_upvoted': true, 'upvote_count': 4}),
            200,
          );
        }),
      );
      final result = await api.toggleUpvote(1);
      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/eco-alternatives/1/upvote/');
      expect(sent.headers['Authorization'], 'Token abc123');
      expect(result.upvoteCount, 4);
      expect(result.hasUpvoted, true);
    });

    test('Validation errors are grouped per field', () async {
      final api = EcoApi(
        await _auth(loggedIn: true),
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'title': ['Judul wajib diisi.'],
            }),
            400,
          ),
        ),
      );
      expect(
        () => api.createTopic(const EcoInput(title: '', content: 'x')),
        throwsA(
          isA<EcoValidationException>().having(
            (e) => e.fieldErrors['title'],
            'title errors',
            ['Judul wajib diisi.'],
          ),
        ),
      );
    });

    test('Missing list endpoint explains the module is not ready', () async {
      final api = EcoApi(
        await _auth(),
        client: MockClient((_) async => http.Response('Not found', 404)),
      );
      expect(
        api.fetchTopics,
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Forum Eco-Alternatives belum tersedia di server.',
          ),
        ),
      );
    });
  });

  group('Page', () {
    testWidgets('Guest sees topics with savings and counts', (tester) async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode([_swap, _tip]), 200),
      );
      await tester.pumpWidget(_app(await _auth(), client: client));
      await tester.pumpAndSettle();

      expect(find.text('Ganti daging sapi dengan tempe'), findsOneWidget);
      expect(find.text('Bawa bekal sendiri'), findsOneWidget);
      expect(find.text('Hemat 97%'), findsOneWidget);
      expect(find.text('Daging sapi'), findsOneWidget);
      expect(find.text('Tempe'), findsOneWidget);
      expect(find.text('Buat topik'), findsOneWidget);
    });

    testWidgets('Empty list shows an invitation', (tester) async {
      final client = MockClient((_) async => http.Response('[]', 200));
      await tester.pumpWidget(_app(await _auth(), client: client));
      await tester.pumpAndSettle();
      expect(
        find.text('Belum ada topik. Jadilah yang pertama berbagi saran!'),
        findsOneWidget,
      );
    });

    testWidgets('Choosing a sort chip asks the server again', (tester) async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response(jsonEncode([_swap]), 200);
      });
      await tester.pumpWidget(_app(await _auth(), client: client));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Upvote'));
      await tester.pumpAndSettle();
      expect(requests.last.url.queryParameters['sort'], 'upvotes');
    });

    testWidgets('Opening a topic shows replies and the login prompt', (
      tester,
    ) async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/v1/eco-alternatives/1/') {
          return http.Response(
            jsonEncode({
              ..._swap,
              'replies': [
                {
                  'id': 5,
                  'author': 'demo',
                  'content': 'Tempe goreng juga enak!',
                  'created_at': '2026-12-09T11:00:00Z',
                  'can_delete': false,
                },
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode([_swap]), 200);
      });
      await tester.pumpWidget(_app(await _auth(), client: client));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ganti daging sapi dengan tempe'));
      await tester.pumpAndSettle();

      expect(find.text('Detail topik'), findsOneWidget);
      expect(find.text('Tempe goreng juga enak!'), findsOneWidget);
      expect(find.text('3 upvote'), findsOneWidget);
      expect(
        find.text('Login untuk membalas dan memberi upvote'),
        findsOneWidget,
      );
    });

    testWidgets('Form checks that both foods are chosen together', (
      tester,
    ) async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/v1/foods/') {
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'results': []}),
            200,
          );
        }
        return http.Response('[]', 200);
      });
      await tester.pumpWidget(
        _app(await _auth(loggedIn: true), client: client),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buat topik'));
      await tester.pumpAndSettle();

      final formList = find.descendant(
        of: find.byType(Form),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Simpan'),
        200,
        scrollable: formList.first,
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Isi sarannya dulu.'), findsOneWidget);
      expect(
        requests.where(
          (r) => r.method == 'POST' && r.url.path.contains('eco'),
        ),
        isEmpty,
      );
    });
  });
}
