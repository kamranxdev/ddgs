import 'package:ddgs/src/engines/bing.dart';
import 'package:ddgs/src/engines/bing_images.dart';
import 'package:ddgs/src/engines/bing_news.dart';
import 'package:ddgs/src/engines/bing_videos.dart';
import 'package:ddgs/src/engines/duckduckgo.dart';
import 'package:ddgs/src/engines/duckduckgo_maps.dart';
import 'package:ddgs/src/engines/duckduckgo_translations.dart';
import 'package:ddgs/src/engines/openlibrary.dart';
import 'package:ddgs/src/engines/wikipedia.dart';
import 'package:ddgs/src/results.dart';
import 'package:ddgs/src/utils.dart';
import 'package:test/test.dart';

void main() {
  group('DuckDuckGoEngine & Utils', () {
    test('unwrapDuckDuckGoUrl unwraps uddg parameter', () {
      const wrapped =
          '//duckduckgo.com/l/?uddg=https%3A%2F%2Fdart.dev%2Fpath&rut=123';
      final unwrapped = unwrapDuckDuckGoUrl(wrapped);
      expect(unwrapped, 'https://dart.dev/path');
    });

    test('unwrapDuckDuckGoUrl leaves standard URLs unchanged', () {
      const normal = 'https://example.com/test';
      expect(unwrapDuckDuckGoUrl(normal), 'https://example.com/test');
    });

    test('DuckDuckGoEngine extracts results and unwraps URLs', () {
      const html = '''
      <div class="result">
        <a class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fdart.dev%2F&rut=abc">Dart Language</a>
        <a class="result__snippet" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fdart.dev%2F&rut=abc">Approachable and fast.</a>
      </div>
      ''';
      final engine = DuckDuckGoEngine();
      final results = engine.extractResults(html);
      expect(results.length, 1);
      expect(results.first.title, 'Dart Language');
      expect(results.first.href, 'https://dart.dev/');
      expect(results.first.body, 'Approachable and fast.');
    });
  });

  group('BingImagesEngine', () {
    test('extracts image metadata from JSON in iusc', () {
      const html = '''
      <a class="iusc" m="{&quot;murl&quot;:&quot;https://images.example.com/cat.jpg&quot;,&quot;turl&quot;:&quot;https://images.example.com/thumb.jpg&quot;,&quot;purl&quot;:&quot;https://example.com/cats&quot;,&quot;t&quot;:&quot;Cute Cat&quot;}"></a>
      ''';
      final engine = BingImagesEngine();
      final results = engine.extractResults(html);
      expect(results.length, 1);
      expect(results.first.title, 'Cute Cat');
      expect(results.first.image, 'https://images.example.com/cat.jpg');
      expect(results.first.thumbnail, 'https://images.example.com/thumb.jpg');
      expect(results.first.url, 'https://example.com/cats');
      expect(results.first.source, 'bing');
    });
  });

  group('OpenLibraryBooksEngine', () {
    test('extracts books from JSON response', () {
      const jsonStr = '''
      {
        "docs": [
          {
            "title": "The Dart Programming Language",
            "author_name": ["Gilad Bracha"],
            "publisher": ["Addison-Wesley"],
            "first_publish_year": 2015,
            "key": "/works/OL17348520W"
          }
        ]
      }
      ''';
      final engine = OpenLibraryBooksEngine();
      final results = engine.extractResults(jsonStr);
      expect(results.length, 1);
      expect(results.first.title, 'The Dart Programming Language');
      expect(results.first.author, 'Gilad Bracha');
      expect(results.first.publisher, 'Addison-Wesley');
      expect(results.first.info, 'Published: 2015');
      expect(results.first.url, 'https://openlibrary.org/works/OL17348520W');
    });
  });

  group('DuckDuckGoMapsEngine (Nominatim)', () {
    test('extracts real geo coordinates and place names', () {
      const jsonStr = '''
      [
        {
          "name": "Eiffel Tower",
          "display_name": "Eiffel Tower, 5, Avenue Anatole France, Paris",
          "lat": "48.8582",
          "lon": "2.2945",
          "osm_type": "way",
          "osm_id": "5013364",
          "type": "tower"
        }
      ]
      ''';
      final engine = DuckDuckGoMapsEngine();
      final results = engine.extractResults(jsonStr);
      expect(results.length, 1);
      expect(results.first.title, 'Eiffel Tower');
      expect(results.first.latitude, 48.8582);
      expect(results.first.longitude, 2.2945);
      expect(results.first.source, 'OpenStreetMap');
    });
  });

  group('DuckDuckGoTranslationsEngine (MyMemory)', () {
    test('extracts real translation response', () {
      const jsonStr = '''
      {
        "responseData": {
          "translatedText": "Hola mundo"
        },
        "matches": [
          {
            "segment": "Hello world",
            "source": "en-US",
            "target": "es-ES"
          }
        ]
      }
      ''';
      final engine = DuckDuckGoTranslationsEngine();
      final results = engine.extractResults(jsonStr);
      expect(results.length, 1);
      expect(results.first.translatedText, 'Hola mundo');
      expect(results.first.sourceText, 'Hello world');
      expect(results.first.detectedLanguage, 'en-US');
      expect(results.first.targetLanguage, 'es-ES');
    });
  });

  group('WikipediaEngine', () {
    test('extracts search results from JSON API', () {
      const jsonStr = '''
      {
        "query": {
          "search": [
            {
              "title": "Dart (programming language)",
              "snippet": "<span>Dart</span> is a programming language.",
              "pageid": 33033735
            }
          ]
        }
      }
      ''';
      final engine = WikipediaEngine();
      final results = engine.extractResults(jsonStr);
      expect(results.length, 1);
      expect(results.first.title, 'Dart (programming language)');
      expect(results.first.body, 'Dart is a programming language.');
      expect(results.first.href, contains('wikipedia.org/wiki/Dart'));
    });
  });

  group('BingNewsEngine', () {
    test('extracts articles and parses relative publication dates', () {
      const html = '''
      <div class="news-card" url="https://example.com/ai-news">
        <a class="title" href="https://example.com/ai-news">AI Innovation Breakthrough</a>
        <div class="snippet">Researchers announce major milestone in machine intelligence.</div>
        <div class="source">Tech Today 2h ago</div>
      </div>
      ''';
      final engine = BingNewsEngine();
      final results = engine.extractResults(html);
      expect(results.length, 1);
      expect(results.first.title, 'AI Innovation Breakthrough');
      expect(results.first.url, 'https://example.com/ai-news');
      expect(results.first.body, contains('Researchers announce'));
      expect(results.first.source, 'Tech Today');
      expect(results.first.date, isNotEmpty);
      expect(
          DateTime.parse(results.first.date).isBefore(DateTime.now()), isTrue);
    });
  });

  group('BingVideosEngine', () {
    test('converts YouTube video URLs to playable embed URLs', () {
      const html = '''
      <a class="mc_vtvc_link" href="/videos/riverview/relatedvideo" aria-label="Learn Dart from YouTube · Duration: 15 mins · uploaded by DartTeam">
        <div ourl="https://www.youtube.com/watch?v=dQw4w9WgXcQ">
          <img src="https://images.example.com/thumb.jpg" />
        </div>
      </a>
      ''';
      final engine = BingVideosEngine();
      final results = engine.extractResults(html);
      expect(results.length, 1);
      expect(results.first.title, 'Learn Dart');
      expect(
          results.first.content, 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');
      expect(
          results.first.embedUrl, 'https://www.youtube.com/embed/dQw4w9WgXcQ');
      expect(results.first.duration, '15 mins');
      expect(results.first.publisher, 'DartTeam');
      expect(results.first.images['small'],
          'https://images.example.com/thumb.jpg');
    });
  });

  group('BingEngine Payload & Options', () {
    test('generates correct qft filter and market for US and daily time limit',
        () {
      final engine = BingEngine();
      final payload = engine.buildPayload(
        query: 'weather today',
        region: 'us-en',
        safesearch: 'on',
        timelimit: 'd',
      );
      expect(payload['q'], contains('weather today'));
      expect(payload['adlt'], 'strict');
      expect(payload['qft'], '+filterui:age-1d');
    });
  });

  group('ResultsAggregator & Deduplication', () {
    test(
        'deduplicates identical URLs with trailing slashes and tracking params',
        () {
      final aggregator = ResultsAggregator<TextResult>({'href', 'url'});
      aggregator.add(
        TextResult(
          title: 'Dart Dev',
          href: 'https://dart.dev/?utm_source=twitter&utm_medium=social',
          body: 'Official Dart website',
        ),
      );
      aggregator.add(
        TextResult(
          title: 'Dart Home',
          href: 'https://dart.dev/',
          body: 'Home page',
        ),
      );
      aggregator.add(
        TextResult(
          title: 'Dart Dev',
          href: 'https://dart.dev',
          body: 'Another link',
        ),
      );

      expect(aggregator.results.length, 1,
          reason: 'Duplicate canonical URLs must be deduplicated');
    });

    test('deduplicates identical normalized titles', () {
      final aggregator = ResultsAggregator<TextResult>({'href', 'url'});
      aggregator.add(
        TextResult(
          title: 'Flutter - Build apps for any screen',
          href: 'https://flutter.dev/page1',
          body: 'Body 1',
        ),
      );
      aggregator.add(
        TextResult(
          title: 'Flutter - Build apps for any screen',
          href: 'https://flutter.dev/page2',
          body: 'Body 2',
        ),
      );

      expect(aggregator.results.length, 1,
          reason: 'Duplicate titles must be deduplicated');
    });
  });
}
