/// Wikipedia search engine implementation.
library;

import '../base_search_engine.dart';
import '../results.dart';
import '../utils.dart';

/// Wikipedia search engine.
class WikipediaEngine extends BaseSearchEngine<TextResult> {
  WikipediaEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'wikipedia';

  @override
  String get category => 'text';

  @override
  String get provider => 'wikipedia';

  @override
  double get priority => 2.5;

  @override
  String get searchUrl => 'https://en.wikipedia.org/w/api.php';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => '.mw-search-result';

  @override
  Map<String, String> get elementsSelector => {
        'title': '.mw-search-result-heading',
        'href': '.mw-search-result-heading a',
        'body': '.searchresult',
      };

  @override
  Map<String, String> buildPayload({
    required String query,
    required String region,
    required String safesearch,
    String? timelimit,
    int page = 1,
    Map<String, dynamic>? extra,
  }) =>
      {
        'action': 'query',
        'list': 'search',
        'srsearch': query,
        'format': 'json',
        'srlimit': '10',
        'sroffset': ((page - 1) * 10).toString(),
      };

  @override
  Future<List<TextResult>?> search({
    required String query,
    String region = 'us-en',
    String safesearch = 'moderate',
    String? timelimit,
    int page = 1,
    Map<String, dynamic>? extra,
  }) async {
    final parts = region.toLowerCase().split('-');
    final lang =
        parts.length > 1 ? parts[1] : (parts.isNotEmpty ? parts[0] : 'en');
    final validLang = (lang.length == 2 && lang != 'wt') ? lang : 'en';
    final dynamicUrl = 'https://$validLang.wikipedia.org/w/api.php';

    final payload = buildPayload(
      query: query,
      region: region,
      safesearch: safesearch,
      timelimit: timelimit,
      page: page,
      extra: extra,
    );

    final htmlText = await request(
      searchMethod,
      dynamicUrl,
      params: payload,
    );

    if (htmlText == null) return null;

    final results = extractResults(htmlText);
    final localizedResults = results.map((r) {
      final updatedHref = r.href.replaceFirst(
        'https://en.wikipedia.org',
        'https://$validLang.wikipedia.org',
      );
      return TextResult(title: r.title, href: updatedHref, body: r.body);
    }).toList();
    return postExtractResults(localizedResults);
  }

  @override
  List<TextResult> extractResults(String htmlText) {
    final results = <TextResult>[];
    try {
      final data = jsonDecode(htmlText) as Map<String, dynamic>;
      final query = data['query'] as Map<String, dynamic>?;
      final searchItems = query?['search'] as List<dynamic>? ?? [];

      for (final item in searchItems) {
        if (item is! Map<String, dynamic>) continue;
        final title = item['title']?.toString() ?? '';
        final rawSnippet = item['snippet']?.toString() ?? '';
        // Strip HTML tags from Wikipedia snippet
        final snippet = rawSnippet.replaceAll(RegExp('<[^>]*>'), '');
        final urlTitle = Uri.encodeComponent(title.replaceAll(' ', '_'));
        final url = 'https://en.wikipedia.org/wiki/$urlTitle';

        if (title.isNotEmpty) {
          results.add(TextResult(title: title, href: url, body: snippet));
        }
      }
    } catch (_) {
      // Fallback to HTML parsing if not JSON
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
          final fullHref =
              href.startsWith('http') ? href : 'https://en.wikipedia.org$href';
          results.add(TextResult(title: title, href: fullHref, body: body));
        }
      }
    }

    return results;
  }
}
