/// Real Translation engine implementation using MyMemory API.
library;

import '../base_search_engine.dart';
import '../results.dart';
import '../utils.dart';

/// Translation search engine powered by real language translation endpoints.
class DuckDuckGoTranslationsEngine extends BaseSearchEngine<TranslationResult> {
  DuckDuckGoTranslationsEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'translations';

  @override
  String get category => 'translations';

  @override
  String get provider => 'mymemory';

  @override
  double get priority => 1.5;

  @override
  String get searchUrl => 'https://api.mymemory.translated.net/get';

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
  }) {
    const sourceLang = 'autodetect';
    var targetLang = 'en';
    var textToTranslate = query.trim();

    // Support "X to Y" syntax (e.g. "hello to es" or "bonjour to english")
    final match =
        RegExp(r'^(.*?)\s+to\s+([a-zA-Z]{2,10})$', caseSensitive: false)
            .firstMatch(textToTranslate);
    if (match != null) {
      textToTranslate = match.group(1)?.trim() ?? textToTranslate;
      targetLang = match.group(2)?.trim().toLowerCase() ?? 'en';
    }

    return {
      'q': textToTranslate,
      'langpair': '$sourceLang|$targetLang',
    };
  }

  @override
  List<TranslationResult> extractResults(String htmlText) {
    final results = <TranslationResult>[];

    try {
      final data = jsonDecode(htmlText) as Map<String, dynamic>;
      final responseData = data['responseData'] as Map<String, dynamic>?;
      final translatedText = responseData?['translatedText'] as String? ?? '';
      final matches = data['matches'] as List<dynamic>? ?? [];

      var detectedLang = 'auto';
      var targetLang = 'en';
      var sourceText = '';

      if (matches.isNotEmpty) {
        final firstMatch = matches.first as Map<String, dynamic>?;
        if (firstMatch != null) {
          final rawSource = firstMatch['source'];
          detectedLang = (rawSource is String && rawSource.isNotEmpty)
              ? rawSource
              : 'auto';
          final rawTarget = firstMatch['target'];
          targetLang = (rawTarget is String && rawTarget.isNotEmpty)
              ? rawTarget
              : targetLang;
          final rawSegment = firstMatch['segment'];
          sourceText =
              (rawSegment is String && rawSegment.isNotEmpty) ? rawSegment : '';
        }
      }

      if (translatedText.isNotEmpty) {
        results.add(
          TranslationResult(
            detectedLanguage: detectedLang,
            translatedText: translatedText,
            sourceText: sourceText.isNotEmpty ? sourceText : 'Query',
            targetLanguage: targetLang,
            href: 'https://mymemory.translated.net/',
          ),
        );
      }
    } catch (_) {
      // Return empty list on parse error
    }

    return results;
  }
}
