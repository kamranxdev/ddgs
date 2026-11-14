/// Bing news search engine implementation.
library;

import '../base_search_engine.dart';
import '../results.dart';

/// Bing news search engine.
class BingNewsEngine extends BaseSearchEngine<NewsResult> {
  BingNewsEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'bing';

  @override
  String get category => 'news';

  @override
  String get provider => 'bing';

  @override
  double get priority => 3;

  @override
  String get searchUrl => 'https://www.bing.com/news/search';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => '.news-card';

  @override
  Map<String, String> get elementsSelector => {};

  @override
  Map<String, String> buildPayload({
    required String query,
    required String region,
    required String safesearch,
    String? timelimit,
    int page = 1,
    Map<String, dynamic>? extra,
  }) {
    final payload = {
      'q': query,
    };
    if (timelimit != null) {
      const intervalMap = {
        'd': '4',
        'w': '7',
        'm': '8',
        'y': '9',
      };
      final interval = intervalMap[timelimit.toLowerCase()];
      if (interval != null) {
        payload['qft'] = 'interval="$interval"';
        payload['sortby'] = 'date';
      }
    }
    if (page > 1) {
      payload['first'] = '${(page - 1) * 10}';
    }
    return payload;
  }

  @override
  List<NewsResult> extractResults(String htmlText) {
    final results = <NewsResult>[];
    final doc = extractTree(htmlText);
    final cards = doc.querySelectorAll('.news-card');

    for (final card in cards) {
      final titleEl = card.querySelector('.title') ?? card.querySelector('a');
      final title = titleEl?.text.trim() ?? '';
      var url = card.attributes['url'] ?? titleEl?.attributes['href'] ?? '';
      if (url.startsWith('/')) {
        url = 'https://www.bing.com$url';
      }

      final snippetEl = card.querySelector('.snippet');
      final body = snippetEl?.text.trim() ?? '';

      final sourceEl = card.querySelector('.source');
      final sourceRaw = sourceEl?.text.trim() ?? 'bing';

      // Parse relative publication timestamp (e.g. "2h ago", "14m", "1d ago")
      var pubDate = DateTime.now();
      final timeMatch = RegExp(
        r'(\d+)\s*(m|h|d|w|min|hour|day)s?(?:\s*ago)?',
        caseSensitive: false,
      ).firstMatch(sourceRaw);
      if (timeMatch != null) {
        final amount = int.tryParse(timeMatch.group(1) ?? '0') ?? 0;
        final unit = timeMatch.group(2)!.toLowerCase();
        if (unit.startsWith('m')) {
          pubDate = pubDate.subtract(Duration(minutes: amount));
        } else if (unit.startsWith('h')) {
          pubDate = pubDate.subtract(Duration(hours: amount));
        } else if (unit.startsWith('d')) {
          pubDate = pubDate.subtract(Duration(days: amount));
        } else if (unit.startsWith('w')) {
          pubDate = pubDate.subtract(Duration(days: amount * 7));
        }
      }

      final cleanSource = sourceRaw
          .replaceAll(
            RegExp(r'\s*\d+[mhdwy].*|\s*·.*', caseSensitive: false),
            '',
          )
          .trim();

      final imgEl = card.querySelector('img');
      final image =
          imgEl?.attributes['data-src-hq'] ?? imgEl?.attributes['src'] ?? '';

      if (title.isNotEmpty && url.isNotEmpty) {
        results.add(
          NewsResult(
            title: title,
            body: body,
            url: url,
            source: cleanSource.isNotEmpty ? cleanSource : 'bing',
            image: image,
            date: pubDate.toIso8601String(),
          ),
        );
      }
    }

    return results;
  }
}
