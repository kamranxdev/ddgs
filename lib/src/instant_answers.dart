/// Instant answers and search suggestions support.
library;

import 'dart:convert';
import 'http_client.dart';

/// Types of instant answers.
enum InstantAnswerType {
  definition,
  calculation,
  conversion,
  translation,
  weather,
  wikipedia,
  infobox,
  relatedTopics,
  unknown,
}

/// Represents an instant answer (direct answer to a query).
class InstantAnswer {
  const InstantAnswer({
    required this.answer,
    required this.source,
    this.sourceUrl,
    this.type = InstantAnswerType.unknown,
    this.abstract,
    this.imageUrl,
    this.relatedTopics = const [],
    this.infobox,
  });

  /// The answer text.
  final String answer;

  /// The source of the answer.
  final String source;

  /// URL for more information.
  final String? sourceUrl;

  /// Type of instant answer.
  final InstantAnswerType type;

  /// Abstract/summary if available.
  final String? abstract;

  /// Image URL if available.
  final String? imageUrl;

  /// Related topics.
  final List<RelatedTopic> relatedTopics;

  /// Infobox data (structured information).
  final Map<String, String>? infobox;

  /// Check if this answer has meaningful content.
  bool get hasContent => answer.isNotEmpty || (abstract?.isNotEmpty ?? false);

  Map<String, dynamic> toJson() => {
        'answer': answer,
        'source': source,
        if (sourceUrl != null) 'sourceUrl': sourceUrl,
        'type': type.name,
        if (abstract != null) 'abstract': abstract,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (relatedTopics.isNotEmpty)
          'relatedTopics': relatedTopics.map((t) => t.toJson()).toList(),
        if (infobox != null) 'infobox': infobox,
      };
}

/// Related topic from instant answer.
class RelatedTopic {
  const RelatedTopic({
    required this.text,
    required this.url,
    this.icon,
  });
  final String text;
  final String url;
  final String? icon;

  Map<String, dynamic> toJson() => {
        'text': text,
        'url': url,
        if (icon != null) 'icon': icon,
      };
}

/// Search suggestion/autocomplete result.
class SearchSuggestion {
  const SearchSuggestion({
    required this.suggestion,
    this.score = 0,
    this.category,
  });

  /// The suggested query.
  final String suggestion;

  /// Relevance score (higher is better).
  final int score;

  /// Category of suggestion (if available).
  final String? category;

  Map<String, dynamic> toJson() => {
        'suggestion': suggestion,
        'score': score,
        if (category != null) 'category': category,
      };
}

/// Service for fetching instant answers and suggestions.
class InstantAnswerService {
  InstantAnswerService({
    String? proxy,
    Duration? timeout,
    bool verify = true,
  }) : _httpClient = HttpClient(
          proxy: proxy,
          timeout: timeout,
          verify: verify,
        );
  final HttpClient _httpClient;

  /// Get instant answer for a query.
  Future<InstantAnswer?> getInstantAnswer(String query) async {
    final calc = _tryCalculation(query);
    if (calc != null) return calc;

    try {
      final wikiAnswer = await _getWikipediaInstantAnswer(query);
      if (wikiAnswer != null && wikiAnswer.hasContent) return wikiAnswer;

      final ddgAnswer =
          await _getDuckDuckGoAnswer(query).timeout(const Duration(seconds: 2));
      if (ddgAnswer != null && ddgAnswer.hasContent) return ddgAnswer;
    } catch (_) {}

    return null;
  }

  InstantAnswer? _tryCalculation(String query) {
    final clean = query.trim().replaceAll(' ', '');
    final match = RegExp(
      r'^(\d+(?:\.\d+)?)\s*([\+\-\*\/])\s*(\d+(?:\.\d+)?)$',
    ).firstMatch(clean);
    if (match != null) {
      final a = double.tryParse(match.group(1)!);
      final op = match.group(2)!;
      final b = double.tryParse(match.group(3)!);
      if (a != null && b != null) {
        double result;
        switch (op) {
          case '+':
            result = a + b;
            break;
          case '-':
            result = a - b;
            break;
          case '*':
            result = a * b;
            break;
          case '/':
            if (b == 0) return null;
            result = a / b;
            break;
          default:
            return null;
        }
        final formattedResult = result == result.roundToDouble()
            ? result.toInt().toString()
            : result.toString();
        return InstantAnswer(
          answer: formattedResult,
          source: 'Calculator',
          type: InstantAnswerType.calculation,
          abstract: '$query = $formattedResult',
        );
      }
    }
    return null;
  }

  Future<InstantAnswer?> _getDuckDuckGoAnswer(String query) async {
    try {
      final response = await _httpClient.get(
        Uri.parse('https://api.duckduckgo.com/'),
        params: {
          'q': query,
          'format': 'json',
          'no_redirect': '1',
          'no_html': '1',
          'skip_disambig': '1',
        },
      );

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return _parseInstantAnswer(data);
    } catch (_) {
      return null;
    }
  }

  Future<InstantAnswer?> _getWikipediaInstantAnswer(String query) async {
    try {
      final uri = Uri.parse('https://en.wikipedia.org/w/api.php');
      final resp = await _httpClient.get(
        uri,
        params: {
          'action': 'query',
          'generator': 'search',
          'gsrsearch': query,
          'gsrlimit': '1',
          'prop': 'extracts|pageimages',
          'exintro': '1',
          'explaintext': '1',
          'piprop': 'original',
          'format': 'json',
        },
      ).timeout(const Duration(seconds: 4));

      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final queryMap = data['query'] as Map<String, dynamic>?;
      final pages = queryMap?['pages'] as Map<String, dynamic>?;
      if (pages == null || pages.isEmpty) return null;

      final page = pages.values.first as Map<String, dynamic>;
      final title = page['title'] as String? ?? '';
      final fullExtract = page['extract'] as String? ?? '';
      if (title.isEmpty || fullExtract.isEmpty) return null;

      // Extract the first paragraph/lead sentence
      final paragraphs =
          fullExtract.split('\n').where((p) => p.trim().isNotEmpty).toList();
      final extract =
          paragraphs.isNotEmpty ? paragraphs.first.trim() : fullExtract.trim();

      final original = page['original'] as Map<String, dynamic>?;
      final thumbnail = original?['source'] as String?;
      final pageUrl =
          'https://en.wikipedia.org/wiki/${Uri.encodeComponent(title.replaceAll(' ', '_'))}';

      return InstantAnswer(
        answer: extract,
        source: 'Wikipedia',
        sourceUrl: pageUrl,
        type: InstantAnswerType.wikipedia,
        abstract: extract,
        imageUrl: thumbnail,
      );
    } catch (_) {
      return null;
    }
  }

  InstantAnswer? _parseInstantAnswer(Map<String, dynamic> data) {
    final heading = data['Heading'] as String? ?? '';
    final rawAbstract = data['AbstractText'] as String? ?? '';
    final abstractText = rawAbstract.isNotEmpty
        ? rawAbstract
        : (data['Abstract'] as String? ?? '');
    final answer = data['Answer'] as String? ?? '';
    final definition = data['Definition'] as String? ?? '';
    final abstractSource = data['AbstractSource'] as String? ?? '';
    final abstractUrl = data['AbstractURL'] as String?;
    final imageUrl = data['Image'] as String?;

    // Determine answer type
    var type = InstantAnswerType.unknown;
    var answerText = '';

    if (answer.isNotEmpty) {
      answerText = answer;
      type = _inferAnswerType(answer);
    } else if (definition.isNotEmpty) {
      answerText = definition;
      type = InstantAnswerType.definition;
    } else if (abstractText.isNotEmpty) {
      answerText = heading.isNotEmpty ? heading : abstractText;
      type = InstantAnswerType.wikipedia;
    }

    // Parse related topics
    final relatedTopics = <RelatedTopic>[];
    final relatedData = data['RelatedTopics'] as List<dynamic>? ?? [];
    for (final topic in relatedData.take(5)) {
      if (topic is Map<String, dynamic>) {
        final text = topic['Text'] as String? ?? '';
        final url = topic['FirstURL'] as String? ?? '';
        final icon = topic['Icon']?['URL'] as String?;
        if (text.isNotEmpty && url.isNotEmpty) {
          relatedTopics.add(RelatedTopic(text: text, url: url, icon: icon));
        }
      }
    }

    // Parse infobox
    Map<String, String>? infobox;
    final infoboxData = data['Infobox'] as Map<String, dynamic>?;
    if (infoboxData != null) {
      final content = infoboxData['content'] as List<dynamic>? ?? [];
      infobox = {};
      for (final item in content) {
        if (item is Map<String, dynamic>) {
          final label = item['label'] as String? ?? '';
          final value = item['value']?.toString() ?? '';
          if (label.isNotEmpty && value.isNotEmpty) {
            infobox[label] = value;
          }
        }
      }
    }

    if (answerText.isEmpty && abstractText.isEmpty && relatedTopics.isEmpty) {
      return null;
    }

    return InstantAnswer(
      answer: answerText,
      source: abstractSource,
      sourceUrl: abstractUrl,
      type: type,
      abstract: abstractText.isNotEmpty ? abstractText : null,
      imageUrl: imageUrl?.isNotEmpty ?? false
          ? 'https://duckduckgo.com$imageUrl'
          : null,
      relatedTopics: relatedTopics,
      infobox: infobox?.isNotEmpty ?? false ? infobox : null,
    );
  }

  InstantAnswerType _inferAnswerType(String answer) {
    final lower = answer.toLowerCase();
    if (lower.contains('°c') ||
        lower.contains('°f') ||
        lower.contains('weather')) {
      return InstantAnswerType.weather;
    }
    if (RegExp(r'^\d+(\.\d+)?$').hasMatch(answer) || lower.contains('=')) {
      return InstantAnswerType.calculation;
    }
    if (lower.contains('km') ||
        lower.contains('miles') ||
        lower.contains('meters')) {
      return InstantAnswerType.conversion;
    }
    return InstantAnswerType.unknown;
  }

  /// Get search suggestions/autocomplete for a query.
  Future<List<SearchSuggestion>> getSuggestions(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.length < 2) return [];

    // Helper to parse suggestions from List format
    List<SearchSuggestion> parseList(dynamic data) {
      final suggestions = <SearchSuggestion>[];
      if (data is List) {
        var index = 0;
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final phrase = item['phrase'] as String? ?? '';
            if (phrase.isNotEmpty) {
              suggestions.add(
                SearchSuggestion(
                  suggestion: phrase,
                  score: 100 - index * 5,
                ),
              );
              index++;
            }
          } else if (item is List) {
            for (final subItem in item) {
              final str = subItem.toString().trim();
              if (str.isNotEmpty && !str.startsWith('http')) {
                suggestions.add(
                  SearchSuggestion(
                    suggestion: str,
                    score: 100 - index * 5,
                  ),
                );
                index++;
              }
            }
          } else if (item is String &&
              item.toLowerCase() != cleanQuery.toLowerCase() &&
              !item.startsWith('http')) {
            suggestions.add(
              SearchSuggestion(
                suggestion: item,
                score: 100 - index * 5,
              ),
            );
            index++;
          }
          if (suggestions.length >= 10) break;
        }
      }
      return suggestions;
    }

    // 1. Try Wikipedia OpenSearch API first (reliable, fast open endpoint)
    try {
      final wikiResponse = await _httpClient.get(
        Uri.parse('https://en.wikipedia.org/w/api.php'),
        params: {
          'action': 'opensearch',
          'search': cleanQuery,
          'limit': '10',
          'namespace': '0',
          'format': 'json',
        },
      ).timeout(const Duration(seconds: 4));

      if (wikiResponse.statusCode == 200) {
        final data = jsonDecode(wikiResponse.body);
        final list = parseList(data);
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}

    // 2. Try DuckDuckGo autocomplete as secondary
    try {
      final response = await _httpClient.get(
        Uri.parse('https://duckduckgo.com/ac/'),
        params: {'q': cleanQuery},
      ).timeout(const Duration(seconds: 2));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = parseList(data);
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}

    return [];
  }

  /// Get spelling corrections for a query.
  Future<String?> getSpellingCorrection(String query) async {
    if (query.trim().isEmpty) return null;

    // 1. Check Wikipedia suggestion API (fast, authoritative for spelling)
    try {
      final wikiResponse = await _httpClient.get(
        Uri.parse('https://en.wikipedia.org/w/api.php'),
        params: {
          'action': 'query',
          'list': 'search',
          'srsearch': query,
          'format': 'json',
        },
      ).timeout(const Duration(seconds: 3));

      if (wikiResponse.statusCode == 200) {
        final wikiData = jsonDecode(wikiResponse.body) as Map<String, dynamic>;
        final queryData = wikiData['query'] as Map<String, dynamic>?;
        final searchInfo = queryData?['searchinfo'] as Map<String, dynamic>?;
        final suggestion = searchInfo?['suggestion'] as String?;
        if (suggestion != null && suggestion.trim().isNotEmpty) {
          return suggestion.trim();
        }
      }
    } catch (_) {}

    // 2. Try DuckDuckGo redirect as secondary check
    try {
      final response = await _httpClient.get(
        Uri.parse('https://api.duckduckgo.com/'),
        params: {'q': query, 'format': 'json'},
      ).timeout(const Duration(seconds: 2));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final redirect = data['Redirect'] as String?;
        if (redirect != null && redirect.isNotEmpty) {
          final uri = Uri.tryParse(redirect);
          final corrected = uri?.queryParameters['q'];
          if (corrected != null && corrected.isNotEmpty) return corrected;
        }
      }
    } catch (_) {}

    return null;
  }

  void close() {
    _httpClient.close();
  }
}
