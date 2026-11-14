/// Strongly-typed search result classes with full documentation.
library;

import 'results.dart';

/// Sealed class representing any search result type.
sealed class SearchResult {
  const SearchResult({this.provider, this.relevanceScore});

  /// The search engine/provider that returned this result.
  final String? provider;

  /// Relevance score (0-100) for ranking.
  final int? relevanceScore;

  /// Convert to JSON map.
  Map<String, dynamic> toJson();

  /// Create from JSON map based on result type.
  static SearchResult fromJson(Map<String, dynamic> json, String type) =>
      switch (type) {
        'text' => TextSearchResult.fromJson(json),
        'image' => ImageSearchResult.fromJson(json),
        'video' => VideoSearchResult.fromJson(json),
        'news' => NewsSearchResult.fromJson(json),
        _ => TextSearchResult.fromJson(json),
      };
}

/// Text search result with full metadata.
final class TextSearchResult extends SearchResult {
  const TextSearchResult({
    required this.title,
    required this.href,
    required this.body,
    this.favicon,
    this.publishedDate,
    super.provider,
    super.relevanceScore,
  });

  factory TextSearchResult.fromJson(Map<String, dynamic> json) =>
      TextSearchResult(
        title: json['title'] as String? ?? '',
        href: json['href'] as String? ?? json['url'] as String? ?? '',
        body: json['body'] as String? ?? json['description'] as String? ?? '',
        favicon: json['favicon'] as String?,
        provider: json['provider'] as String?,
        relevanceScore: json['relevanceScore'] as int?,
      );

  factory TextSearchResult.fromTextResult(TextResult result,
          {String? provider}) =>
      TextSearchResult(
        title: result.title,
        href: result.href,
        body: result.body,
        provider: provider,
      );
  final String title;
  final String href;
  final String body;
  final String? favicon;
  final DateTime? publishedDate;

  @override
  Map<String, dynamic> toJson() => {
        'title': title,
        'href': href,
        'body': body,
        if (favicon != null) 'favicon': favicon,
        if (publishedDate != null)
          'publishedDate': publishedDate?.toIso8601String(),
        if (provider != null) 'provider': provider,
        if (relevanceScore != null) 'relevanceScore': relevanceScore,
      };

  @override
  String toString() => 'TextSearchResult(title: $title, href: $href)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TextSearchResult && href == other.href;

  @override
  int get hashCode => href.hashCode;
}

/// Image search result with dimensions and source info.
final class ImageSearchResult extends SearchResult {
  const ImageSearchResult({
    required this.title,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.sourceUrl,
    this.width,
    this.height,
    this.source,
    this.format,
    this.fileSize,
    super.provider,
    super.relevanceScore,
  });

  factory ImageSearchResult.fromJson(Map<String, dynamic> json) =>
      ImageSearchResult(
        title: json['title'] as String? ?? '',
        imageUrl: json['image'] as String? ?? '',
        thumbnailUrl: json['thumbnail'] as String? ?? '',
        sourceUrl: json['url'] as String? ?? '',
        width: int.tryParse(json['width']?.toString() ?? ''),
        height: int.tryParse(json['height']?.toString() ?? ''),
        source: json['source'] as String?,
        format: json['format'] as String?,
        fileSize: json['fileSize'] as int?,
        provider: json['provider'] as String?,
      );

  factory ImageSearchResult.fromImagesResult(ImagesResult result,
          {String? provider}) =>
      ImageSearchResult(
        title: result.title,
        imageUrl: result.image,
        thumbnailUrl: result.thumbnail,
        sourceUrl: result.url,
        width: int.tryParse(result.width),
        height: int.tryParse(result.height),
        source: result.source,
        provider: provider,
      );
  final String title;
  final String imageUrl;
  final String thumbnailUrl;
  final String sourceUrl;
  final int? width;
  final int? height;
  final String? source;
  final String? format;
  final int? fileSize;

  /// Aspect ratio of the image (width/height).
  double? get aspectRatio {
    if (width != null && height != null && height! > 0) {
      return width! / height!;
    }
    return null;
  }

  /// Check if image is landscape orientation.
  bool get isLandscape => (aspectRatio ?? 1) > 1;

  /// Check if image is portrait orientation.
  bool get isPortrait => (aspectRatio ?? 1) < 1;

  @override
  Map<String, dynamic> toJson() => {
        'title': title,
        'image': imageUrl,
        'thumbnail': thumbnailUrl,
        'url': sourceUrl,
        if (width != null) 'width': width,
        if (height != null) 'height': height,
        if (source != null) 'source': source,
        if (format != null) 'format': format,
        if (fileSize != null) 'fileSize': fileSize,
        if (provider != null) 'provider': provider,
      };

  @override
  String toString() => 'ImageSearchResult(title: $title, imageUrl: $imageUrl)';
}

/// Video search result with duration and embed info.
final class VideoSearchResult extends SearchResult {
  const VideoSearchResult({
    required this.title,
    required this.description,
    required this.embedUrl,
    this.embedHtml,
    this.thumbnailUrl,
    this.duration,
    this.publisher,
    this.publishedDate,
    this.viewCount,
    this.uploader,
    super.provider,
    super.relevanceScore,
  });

  factory VideoSearchResult.fromJson(Map<String, dynamic> json) =>
      VideoSearchResult(
        title: json['title'] as String? ?? '',
        description:
            json['description'] as String? ?? json['content'] as String? ?? '',
        embedUrl: json['embed_url'] as String? ?? '',
        embedHtml: json['embed_html'] as String?,
        thumbnailUrl: json['thumbnail'] as String?,
        duration: _parseDuration(json['duration'] as String?),
        publisher: json['publisher'] as String?,
        uploader: json['uploader'] as String?,
        provider: json['provider'] as String?,
      );

  factory VideoSearchResult.fromVideosResult(VideosResult result,
          {String? provider}) =>
      VideoSearchResult(
        title: result.title,
        description:
            result.description.isNotEmpty ? result.description : result.content,
        embedUrl: result.embedUrl,
        embedHtml: result.embedHtml,
        duration: _parseDuration(result.duration),
        publisher: result.publisher,
        uploader: result.uploader,
        provider: provider ?? result.provider,
      );
  final String title;
  final String description;
  final String embedUrl;
  final String? embedHtml;
  final String? thumbnailUrl;
  final Duration? duration;
  final String? publisher;
  final DateTime? publishedDate;
  final int? viewCount;
  final String? uploader;

  static Duration? _parseDuration(String? durationStr) {
    if (durationStr == null || durationStr.isEmpty) return null;
    try {
      final parts = durationStr.split(':').map(int.parse).toList();
      if (parts.length == 2) {
        return Duration(minutes: parts[0], seconds: parts[1]);
      } else if (parts.length == 3) {
        return Duration(hours: parts[0], minutes: parts[1], seconds: parts[2]);
      }
    } catch (_) {}
    return null;
  }

  /// Format duration as human-readable string.
  String get formattedDuration {
    if (duration == null) return '';
    final hours = duration!.inHours;
    final minutes = duration!.inMinutes.remainder(60);
    final seconds = duration!.inSeconds.remainder(60);
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description,
        'embed_url': embedUrl,
        if (embedHtml != null) 'embed_html': embedHtml,
        if (thumbnailUrl != null) 'thumbnail': thumbnailUrl,
        if (duration != null) 'duration': formattedDuration,
        if (publisher != null) 'publisher': publisher,
        if (publishedDate != null)
          'publishedDate': publishedDate?.toIso8601String(),
        if (viewCount != null) 'viewCount': viewCount,
        if (uploader != null) 'uploader': uploader,
        if (provider != null) 'provider': provider,
      };

  @override
  String toString() => 'VideoSearchResult(title: $title, embedUrl: $embedUrl)';
}

/// News search result with source and date info.
final class NewsSearchResult extends SearchResult {
  const NewsSearchResult({
    required this.title,
    required this.body,
    required this.url,
    this.imageUrl,
    this.source,
    this.publishedDate,
    this.author,
    this.category,
    super.provider,
    super.relevanceScore,
  });

  static DateTime? _parseDate(dynamic date) {
    if (date == null) return null;
    if (date is int) {
      return DateTime.fromMillisecondsSinceEpoch(
        date < 10000000000 ? date * 1000 : date,
      );
    }
    if (date is String) {
      final trimmed = date.trim();
      final asInt = int.tryParse(trimmed);
      if (asInt != null) {
        return DateTime.fromMillisecondsSinceEpoch(
          asInt < 10000000000 ? asInt * 1000 : asInt,
        );
      }
      return DateTime.tryParse(trimmed);
    }
    return null;
  }

  factory NewsSearchResult.fromJson(Map<String, dynamic> json) =>
      NewsSearchResult(
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        url: json['url'] as String? ?? '',
        imageUrl: json['image'] as String?,
        source: json['source'] as String?,
        publishedDate: _parseDate(json['date']),
        author: json['author'] as String?,
        category: json['category'] as String?,
        provider: json['provider'] as String?,
      );

  factory NewsSearchResult.fromNewsResult(NewsResult result,
          {String? provider}) =>
      NewsSearchResult(
        title: result.title,
        body: result.body,
        url: result.url,
        imageUrl: result.image,
        source: result.source,
        publishedDate: _parseDate(result.date),
        provider: provider,
      );
  final String title;
  final String body;
  final String url;
  final String? imageUrl;
  final String? source;
  final DateTime? publishedDate;
  final String? author;
  final String? category;

  /// Check if the news is recent (within last 24 hours).
  bool get isRecent {
    if (publishedDate == null) return false;
    final diff = DateTime.now().difference(publishedDate!);
    return !diff.isNegative && diff.inHours < 24;
  }

  /// Get relative time string (e.g., "2 hours ago").
  String get relativeTime {
    if (publishedDate == null) return '';
    final diff = DateTime.now().difference(publishedDate!);
    if (diff.isNegative) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} minutes ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return '${(diff.inDays / 7).floor()} weeks ago';
  }

  @override
  Map<String, dynamic> toJson() => {
        'title': title,
        'body': body,
        'url': url,
        if (imageUrl != null) 'image': imageUrl,
        if (source != null) 'source': source,
        if (publishedDate != null) 'date': publishedDate?.toIso8601String(),
        if (author != null) 'author': author,
        if (category != null) 'category': category,
        if (provider != null) 'provider': provider,
      };

  @override
  String toString() => 'NewsSearchResult(title: $title, url: $url)';
}
