/// Open Library search engine implementation for books.
library;

import '../base_search_engine.dart';
import '../results.dart';
import '../utils.dart';

/// Open Library books search engine.
class OpenLibraryBooksEngine extends BaseSearchEngine<BooksResult> {
  OpenLibraryBooksEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'openlibrary';

  @override
  String get category => 'books';

  @override
  String get provider => 'openlibrary';

  @override
  double get priority => 1.5;

  @override
  String get searchUrl => 'https://openlibrary.org/search.json';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => '';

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
  }) =>
      {
        'q': query,
        'limit': '20',
        'page': '$page',
      };

  @override
  List<BooksResult> extractResults(String htmlText) {
    final results = <BooksResult>[];

    try {
      final data = jsonDecode(htmlText) as Map<String, dynamic>;
      final docs = data['docs'] as List<dynamic>? ?? [];

      for (final doc in docs) {
        if (doc is! Map<String, dynamic>) continue;

        final title = doc['title']?.toString() ?? '';
        final authors = doc['author_name'] as List<dynamic>?;
        final author =
            authors?.isNotEmpty ?? false ? authors!.first.toString() : '';
        final publishers = doc['publisher'] as List<dynamic>?;
        final publisher =
            publishers?.isNotEmpty ?? false ? publishers!.first.toString() : '';
        final firstPublishYear = doc['first_publish_year'];
        final info =
            firstPublishYear != null ? 'Published: $firstPublishYear' : '';
        final key = doc['key']?.toString() ?? '';
        final url = key.isNotEmpty ? 'https://openlibrary.org$key' : '';

        if (title.isNotEmpty) {
          results.add(
            BooksResult(
              title: title,
              author: author,
              publisher: publisher,
              info: info,
              url: url,
            ),
          );
        }
      }
    } catch (_) {
      // Return empty list on parse error
    }

    return results;
  }
}
