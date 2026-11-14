/// Brave search engine implementation.
library;

import '../base_search_engine.dart';
import '../results.dart';

/// Brave search engine.
class BraveEngine extends BaseSearchEngine<TextResult> {
  BraveEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'brave';

  @override
  String get category => 'text';

  @override
  String get provider => 'brave';

  @override
  String get searchUrl => 'https://search.brave.com/search';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => 'div[data-type="web"]';

  @override
  Map<String, String> get elementsSelector => {
        'title': '.title, .snippet-title, h3, a',
        'href': 'a',
        'body': '.snippet-description, .description, p',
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
    // Note: Brave doesn't use region/country code in query params
    // Region is handled via cookies in the HTTP client

    final payload = {
      'q': query,
      'source': 'web',
    };

    if (timelimit != null) {
      payload['tf'] = {'d': 'pd', 'w': 'pw', 'm': 'pm', 'y': 'py'}[timelimit]!;
    }

    if (page > 1) {
      payload['offset'] = '${page - 1}';
    }

    return payload;
  }

  @override
  List<TextResult> extractResults(String htmlText) {
    final results = <TextResult>[];
    final document = extractTree(htmlText);
    final items = document.querySelectorAll(itemsSelector);

    for (final item in items) {
      final titleElement = item.querySelector(elementsSelector['title']!);
      final hrefElement = item.querySelector(elementsSelector['href']!);
      final bodyElement = item.querySelector(elementsSelector['body']!);

      final title = titleElement?.text ?? '';
      final href = hrefElement?.attributes['href'] ?? '';
      final body = bodyElement?.text ?? '';

      if (title.isNotEmpty || href.isNotEmpty) {
        results.add(TextResult(title: title, href: href, body: body));
      }
    }

    return results;
  }
}
