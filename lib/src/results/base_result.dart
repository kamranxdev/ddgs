/// Base result classes.
library;

import '../utils.dart';

/// Base class for all results. Contains normalization functions.
abstract class BaseResult {
  static final Map<String, String Function(String)> _normalizers = {
    'title': normalizeText,
    'body': normalizeText,
    'href': normalizeUrl,
    'url': normalizeUrl,
    'thumbnail': normalizeUrl,
    'image': normalizeUrl,
    'date': normalizeDate,
    'author': normalizeText,
    'publisher': normalizeText,
    'info': normalizeText,
  };

  /// Normalize a field value if a normalizer exists.
  String normalizeField(String fieldName, String value) {
    final normalizer = _normalizers[fieldName];
    return normalizer != null ? normalizer(value) : value;
  }

  Map<String, dynamic> toJson();
}

/// Results aggregator for deduplication.
class ResultsAggregator<T extends BaseResult> {
  ResultsAggregator(this._uniqueFields);
  final List<T> _results = [];
  final Set<String> _seenKeys = {};
  final Set<String> _uniqueFields;

  static String _canonicalizeUrl(String rawUrl) {
    final url = rawUrl.trim();
    if (url.isEmpty) return '';
    try {
      final uri = Uri.parse(url);
      if (uri.hasScheme && uri.host.isNotEmpty) {
        var host = uri.host.toLowerCase();
        if (host.startsWith('www.')) host = host.substring(4);
        var path = uri.path;
        while (path.endsWith('/') && path.length > 1) {
          path = path.substring(0, path.length - 1);
        }
        // Remove tracking query params
        final queryParams = Map<String, String>.from(uri.queryParameters)
          ..removeWhere(
            (k, _) =>
                k.startsWith('utm_') ||
                k == 'ref' ||
                k == 'source' ||
                k == 'fbclid' ||
                k == 'gclid',
          );
        final cleanUri = Uri(
          scheme: uri.scheme.toLowerCase(),
          host: host,
          path: path,
          queryParameters: queryParams.isNotEmpty ? queryParams : null,
        );
        return cleanUri.toString();
      }
    } catch (_) {}
    return url.toLowerCase().replaceAll(RegExp(r'/+$'), '');
  }

  static String _normalizeTitle(String rawTitle) =>
      rawTitle.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  void add(T result) {
    final json = result.toJson();

    // Check each unique field independently (e.g. href, url, embed_url)
    final candidateKeys = <String>[];
    for (final field in _uniqueFields) {
      final val = json[field]?.toString().trim() ?? '';
      if (val.isNotEmpty) {
        candidateKeys.add(_canonicalizeUrl(val));
      }
    }

    // Also check title if present
    final title = json['title']?.toString() ?? '';
    final normalizedTitle = title.isNotEmpty ? _normalizeTitle(title) : '';
    if (normalizedTitle.isNotEmpty) {
      candidateKeys.add('title:$normalizedTitle');
    }

    // If any candidate key is already seen, this is a duplicate
    for (final key in candidateKeys) {
      if (key.isNotEmpty && _seenKeys.contains(key)) {
        return;
      }
    }

    // Mark all candidate keys as seen and add result
    for (final key in candidateKeys) {
      if (key.isNotEmpty) {
        _seenKeys.add(key);
      }
    }
    _results.add(result);
  }

  void addAll(List<T> results) {
    for (final result in results) {
      add(result);
    }
  }

  List<T> get results => List.unmodifiable(_results);
  int get length => _results.length;
}
