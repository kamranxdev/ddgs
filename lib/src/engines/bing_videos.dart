/// Bing videos search engine implementation.
library;

import '../base_search_engine.dart';
import '../results.dart';

/// Bing videos search engine.
class BingVideosEngine extends BaseSearchEngine<VideosResult> {
  BingVideosEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'bing';

  @override
  String get category => 'videos';

  @override
  String get provider => 'bing';

  @override
  double get priority => 3;

  @override
  String get searchUrl => 'https://www.bing.com/videos/search';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => '[ourl]';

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
    if (page > 1) {
      payload['first'] = '${(page - 1) * 20}';
    }
    return payload;
  }

  @override
  List<VideosResult> extractResults(String htmlText) {
    final results = <VideosResult>[];
    final doc = extractTree(htmlText);
    final elements = doc.querySelectorAll('[ourl]');

    for (final el in elements) {
      final videoUrl = el.attributes['ourl'] ?? '';
      if (videoUrl.isEmpty) continue;

      // Extract title and metadata from aria-label or child elements
      final parentWithAria = el.parent?.attributes['aria-label'] != null
          ? el.parent
          : (el.attributes['aria-label'] != null ? el : null);
      final ariaLabel = parentWithAria?.attributes['aria-label'] ?? '';

      var title = '';
      var duration = '';
      var publisher = '';

      if (ariaLabel.isNotEmpty) {
        // e.g. "Title from YouTube · Duration: 10 mins · uploaded by Channel"
        final parts = ariaLabel.split(' · ');
        if (parts.isNotEmpty) {
          title = parts[0]
              .replaceAll(RegExp(r'\s+from\s+[A-Za-z0-9]+$'), '')
              .trim();
        }
        for (final p in parts) {
          if (p.toLowerCase().contains('duration:')) {
            duration = p
                .replaceFirst(RegExp(r'duration:\s*', caseSensitive: false), '')
                .trim();
          } else if (p.toLowerCase().contains('uploaded by')) {
            publisher = p
                .replaceFirst(
                    RegExp(r'uploaded by\s*', caseSensitive: false), '')
                .trim();
          }
        }
      }

      if (title.isEmpty) {
        final titleEl = el.querySelector('.mc_vtvc_title, h2, a');
        title = titleEl?.text.trim() ?? videoUrl;
      }

      final imgEl = el.querySelector('img');
      final thumb =
          imgEl?.attributes['data-src-hq'] ?? imgEl?.attributes['src'] ?? '';

      // Generate actual playable embed URL for YouTube and other video platforms
      var embedUrl = videoUrl;
      final ytMatch = RegExp(
              r'(?:youtube\.com\/(?:watch\?v=|embed\/|v\/)|youtu\.be\/)([a-zA-Z0-9_-]{11})')
          .firstMatch(videoUrl);
      if (ytMatch != null) {
        final videoId = ytMatch.group(1);
        embedUrl = 'https://www.youtube.com/embed/$videoId';
      }

      results.add(
        VideosResult(
          title: title,
          content: videoUrl,
          embedUrl: embedUrl,
          duration: duration,
          publisher: publisher,
          provider: 'bing',
          images: thumb.isNotEmpty ? {'large': thumb, 'small': thumb} : {},
        ),
      );
    }

    return results;
  }
}
