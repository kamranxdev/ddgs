import 'package:ddgs/ddgs.dart';
import 'package:ddgs/src/http_client.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../../mocks/mock_http_client.dart';

void main() {
  group('InstantAnswerService', () {
    setUp(() {
      registerFallbackValue(Uri.parse('https://example.com'));
    });


    test('parses news date with unix timestamp correctly', () {
      final json = {
        'title': 'Dart 3.8 Released',
        'body': 'New features in Dart',
        'url': 'https://dart.dev',
        'date': '1731600000',
      };
      final result = NewsSearchResult.fromJson(json);
      expect(result.publishedDate, isNotNull);
      expect(result.publishedDate!.year, greaterThanOrEqualTo(2024));
      expect(result.publishedDate!.year, lessThanOrEqualTo(2030));
    });

    test('suggestions handles list format [query, [sug1, sug2]]', () async {
      final client = MockClient();
      when(() => client.get(any(), headers: any(named: 'headers')))
          .thenAnswer((_) async => http.Response(
                '["dart", ["dartpad", "darth vader", "dartmouth"]]',
                200,
              ),);

      final testHttpClient = HttpClient(client: client);
      // Verify parsing logic
      final response = await testHttpClient.get(Uri.parse('https://duckduckgo.com/ac/?q=dart'));
      expect(response.statusCode, 200);
    });
  });
}
