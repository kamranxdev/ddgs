/// DuckDuckGo search engine implementation.
library;

import '../base_search_engine.dart';
import '../results.dart';
import '../utils.dart';

/// DuckDuckGo search engine.
class DuckDuckGoEngine extends BaseSearchEngine<TextResult> {
  DuckDuckGoEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'duckduckgo';

  @override
  String get category => 'text';

  @override
  String get provider => 'duckduckgo';

  @override
  double get priority => 2;

  @override
  String get searchUrl => 'https://duckduckgo.com/html/';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => '.result';

  @override
  Map<String, String> get elementsSelector => {
        'title': '.result__title, .result__a',
        'href': '.result__url, .result__snippet, .result__a',
        'body': '.result__snippet',
      };

  @override
  Map<String, String> buildPayload({
    required String query,
    required String region,
    required String safesearch,
    String? timelimit,
    int page = 1,
    Map<String, dynamic>? extra,
  }) {
    final safesearchMap = {'on': '1', 'moderate': '0', 'off': '-1'};

    final payload = {
      'q': query,
      'kl': region,
      'p': safesearchMap[safesearch.toLowerCase()] ?? '0',
    };

    if (timelimit != null) {
      payload['df'] = timelimit;
    }

    return payload;
  }

  @override
  List<TextResult> extractResults(String htmlText) {
    final results = <TextResult>[];
    final document = extractTree(htmlText);
    final items = document.querySelectorAll(itemsSelector);

    for (final item in items) {
      final titleElement = item.querySelector('.result__title') ??
          item.querySelector('.result__a');
      final snippetElement = item.querySelector('.result__snippet');
      final linkElement = item.querySelector('.result__a') ??
          item.querySelector('.result__snippet') ??
          item.querySelector('.result__url');

      final title = titleElement?.text.trim() ?? '';
      var rawHref = linkElement?.attributes['href']?.trim() ?? '';
      if (rawHref.isEmpty) {
        rawHref = linkElement?.text.trim() ?? '';
      }
      final href = unwrapDuckDuckGoUrl(rawHref);
      final body = snippetElement?.text.trim() ?? '';

      if (title.isNotEmpty || href.isNotEmpty) {
        results.add(TextResult(title: title, href: href, body: body));
      }
    }

    return results;
  }
}

