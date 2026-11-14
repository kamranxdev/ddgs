/// Bing images search engine implementation.
library;

import 'dart:convert';
import '../base_search_engine.dart';
import '../results.dart';

/// Bing images search engine.
class BingImagesEngine extends BaseSearchEngine<ImagesResult> {
  BingImagesEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'bing_images';

  @override
  String get category => 'images';

  @override
  String get provider => 'bing';

  @override
  double get priority => 3;

  @override
  String get searchUrl => 'https://www.bing.com/images/search';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => 'a.iusc';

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
    final payload = <String, String>{
      'q': query,
      'FORM': 'HDRSC2',
    };

    if (page > 1) {
      payload['first'] = '${(page - 1) * 35}';
    }

    return payload;
  }

  @override
  List<ImagesResult> extractResults(String htmlText) {
    final results = <ImagesResult>[];
    final document = extractTree(htmlText);
    final items = document.querySelectorAll(itemsSelector);

    for (final item in items) {
      final rawMetadata = item.attributes['m'];
      if (rawMetadata == null || rawMetadata.isEmpty) continue;

      try {
        final decoded = json.decode(rawMetadata);
        if (decoded is Map<String, dynamic>) {
          final murl = decoded['murl']?.toString() ?? '';
          final turl = decoded['turl']?.toString() ?? '';
          final purl = decoded['purl']?.toString() ?? '';
          final title =
              decoded['t']?.toString() ?? decoded['desc']?.toString() ?? '';

          if (murl.isNotEmpty) {
            results.add(
              ImagesResult(
                title: title,
                image: murl,
                thumbnail: turl.isNotEmpty ? turl : murl,
                url: purl.isNotEmpty ? purl : murl,
                source: 'bing',
              ),
            );
          }
        }
      } catch (_) {
        // Skip unparseable items
      }
    }

    return results;
  }
}
