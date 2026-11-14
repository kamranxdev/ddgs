/// DDGS class implementation.
library;

import 'dart:async';
import 'dart:math';

import 'base_search_engine.dart';
import 'engines/engines.dart';
import 'exceptions.dart';
import 'instant_answers.dart';
import 'parallel_search.dart';
import 'platform/platform.dart';
import 'results.dart';
import 'search_options.dart';
import 'search_result.dart';
import 'streaming.dart';
import 'utils.dart';

/// DDGS | Dux Distributed Global Search.
///
/// A metasearch library that aggregates results from diverse web search services.
///
/// Example:
/// ```dart
/// final ddgs = DDGS();
/// final results = await ddgs.text('python programming');
/// ddgs.close();
/// ```
class DDGS {
  DDGS({
    String? proxy,
    Duration? timeout,
    bool verify = true,
    CacheConfig cacheConfig = CacheConfig.disabled,
    int maxRequestsPerSecond = 10,
  })  : _proxy = expandProxyTbAlias(proxy) ??
            platform.getEnvironmentVariable('DDGS_PROXY'),
        _timeout = timeout ?? const Duration(seconds: 10),
        _verify = verify,
        _cache = cacheConfig.enabled ? ResultCache(cacheConfig) : null,
        _rateLimiter = RateLimiter(maxRequestsPerSecond: maxRequestsPerSecond);
  final String? _proxy;
  final Duration _timeout;
  final bool _verify;
  final Map<String, BaseSearchEngine> _enginesCache = {};
  final ResultCache? _cache;
  final RateLimiter _rateLimiter;
  InstantAnswerService? _instantAnswerService;

  /// Number of threads/isolates to use for search.
  int? threads;

  /// Get the instant answer service (lazy initialization).
  InstantAnswerService get instantAnswerService {
    _instantAnswerService ??= InstantAnswerService(
      proxy: _proxy,
      timeout: _timeout,
      verify: _verify,
    );
    return _instantAnswerService!;
  }

  /// Get search engine instances for a category and backend.
  List<BaseSearchEngine> _getEngines(String category, String backend) {
    final backendList = backend.split(',').map((e) => e.trim()).toList();
    final engineKeys = engines[category]?.keys.toList() ?? [];
    engineKeys.shuffle();

    List<String> keys;
    if (backendList.contains('auto') || backendList.contains('all')) {
      keys = engineKeys;
      if (category == 'text') {
        keys = [
          if (keys.contains('bing')) 'bing',
          if (keys.contains('wikipedia')) 'wikipedia',
          if (keys.contains('duckduckgo')) 'duckduckgo',
          ...keys.where(
              (k) => k != 'bing' && k != 'wikipedia' && k != 'duckduckgo'),
        ];
      }
    } else {
      keys = backendList;
    }

    try {
      final instances = <BaseSearchEngine>[];
      for (final key in keys) {
        final engineClass = engines[category]?[key];
        if (engineClass == null) continue;

        final cacheKey = '$category:$key';
        // Use cached instance if available
        if (_enginesCache.containsKey(cacheKey)) {
          instances.add(_enginesCache[cacheKey]!);
        } else {
          final instance = engineClass(
            proxy: _proxy,
            timeout: _timeout,
            verify: _verify,
          );
          _enginesCache[cacheKey] = instance;
          instances.add(instance);
        }
      }

      // Sort by priority stably
      instances.sort((a, b) => b.priority.compareTo(a.priority));

      return instances;
    } catch (e) {
      // If backend doesn't exist, fall back to auto
      return _getEngines(category, 'auto');
    }
  }

  /// Perform a search across engines in the given category.
  Future<List<Map<String, dynamic>>> _search({
    required String category,
    required String query,
    String region = 'us-en',
    String safesearch = 'moderate',
    String? timelimit,
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
    Map<String, dynamic>? extra,
  }) async {
    if (query.isEmpty) {
      throw DDGSException('query is mandatory.');
    }

    final enginesList = _getEngines(category, backend);
    final seenProviders = <String>{};

    // Create results aggregator based on category
    final Set<String> uniqueFields;
    switch (category) {
      case 'images':
        uniqueFields = {'image', 'url'};
        break;
      case 'videos':
        uniqueFields = {'embed_url'};
        break;
      default:
        uniqueFields = {'href', 'url'};
    }

    final resultsAggregator = ResultsAggregator<BaseResult>(uniqueFields);
    final selectedEngines = <BaseSearchEngine>[];
    for (final engine in enginesList) {
      if (!seenProviders.contains(engine.provider)) {
        selectedEngines.add(engine);
        seenProviders.add(engine.provider);
        if (selectedEngines.length >= 5) break;
      }
    }

    final completer = Completer<void>();
    var pending = selectedEngines.length;

    if (selectedEngines.isEmpty) {
      completer.complete();
    } else {
      for (final engine in selectedEngines) {
        unawaited(
          _executeEngineSearch(
            engine,
            query,
            region,
            safesearch,
            timelimit,
            page,
            maxResults,
            extra,
            resultsAggregator,
          ).whenComplete(() {
            pending--;
            if (maxResults != null &&
                maxResults > 0 &&
                resultsAggregator.results.length >= maxResults) {
              if (!completer.isCompleted) completer.complete();
            } else if (pending <= 0) {
              if (!completer.isCompleted) completer.complete();
            }
          }),
        );
      }
    }

    await completer.future;

    // Convert results to JSON and strictly enforce maxResults
    final allResults =
        resultsAggregator.results.map((r) => r.toJson()).toList();
    if (maxResults != null &&
        maxResults > 0 &&
        allResults.length > maxResults) {
      return allResults.sublist(0, maxResults);
    }
    return allResults;
  }

  Future<void> _executeEngineSearch(
    BaseSearchEngine engine,
    String query,
    String region,
    String safesearch,
    String? timelimit,
    int page,
    int? maxResults,
    Map<String, dynamic>? extra,
    ResultsAggregator resultsAggregator,
  ) async {
    try {
      await _rateLimiter.acquire(engine.name);
      final results = await engine
          .search(
            query: query,
            region: region,
            safesearch: safesearch,
            timelimit: timelimit,
            page: page,
            extra: extra,
          )
          .timeout(_timeout);

      if (results != null && results.isNotEmpty) {
        resultsAggregator.addAll(results);
      }
    } catch (_) {
      // Search engine request failed or timed out; continue with remaining engines
    }
  }

  /// Text search.
  ///
  /// Args:
  ///   query: Search query.
  ///   region: Region code (e.g., 'us-en', 'uk-en').
  ///   safesearch: Safe search setting ('on', 'moderate', 'off').
  ///   timelimit: Time limit ('d', 'w', 'm', 'y').
  ///   maxResults: Maximum number of results to return.
  ///   page: Page number.
  ///   backend: Backend(s) to use (comma-separated or 'auto').
  ///
  /// Returns:
  ///   List of text search results.
  Future<List<Map<String, dynamic>>> text(
    String query, {
    String region = 'us-en',
    String safesearch = 'moderate',
    String? timelimit,
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
  }) =>
      _search(
        category: 'text',
        query: query,
        region: region,
        safesearch: safesearch,
        timelimit: timelimit,
        maxResults: maxResults,
        page: page,
        backend: backend,
      );

  /// Image search.
  Future<List<Map<String, dynamic>>> images(
    String query, {
    String region = 'us-en',
    String safesearch = 'moderate',
    String? timelimit,
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
  }) =>
      _search(
        category: 'images',
        query: query,
        region: region,
        safesearch: safesearch,
        timelimit: timelimit,
        maxResults: maxResults,
        page: page,
        backend: backend,
      );

  /// Video search.
  Future<List<Map<String, dynamic>>> videos(
    String query, {
    String region = 'us-en',
    String safesearch = 'moderate',
    String? timelimit,
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
  }) =>
      _search(
        category: 'videos',
        query: query,
        region: region,
        safesearch: safesearch,
        timelimit: timelimit,
        maxResults: maxResults,
        page: page,
        backend: backend,
      );

  /// News search.
  Future<List<Map<String, dynamic>>> news(
    String query, {
    String region = 'us-en',
    String safesearch = 'moderate',
    String? timelimit,
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
  }) =>
      _search(
        category: 'news',
        query: query,
        region: region,
        safesearch: safesearch,
        timelimit: timelimit,
        maxResults: maxResults,
        page: page,
        backend: backend,
      );

  /// Books search.
  Future<List<Map<String, dynamic>>> books(
    String query, {
    String region = 'us-en',
    String safesearch = 'moderate',
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
  }) =>
      _search(
        category: 'books',
        query: query,
        region: region,
        safesearch: safesearch,
        maxResults: maxResults,
        page: page,
        backend: backend,
      );

  /// Maps search.
  Future<List<Map<String, dynamic>>> maps(
    String query, {
    String region = 'us-en',
    String safesearch = 'moderate',
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
  }) =>
      _search(
        category: 'maps',
        query: query,
        region: region,
        safesearch: safesearch,
        maxResults: maxResults,
        page: page,
        backend: backend,
      );

  /// Translation search.
  Future<List<Map<String, dynamic>>> translate(
    String query, {
    String region = 'us-en',
    String safesearch = 'moderate',
    int? maxResults = 10,
    int page = 1,
    String backend = 'auto',
  }) =>
      _search(
        category: 'translations',
        query: query,
        region: region,
        safesearch: safesearch,
        maxResults: maxResults,
        page: page,
        backend: backend,
      );

  // ============================================
  // TYPED SEARCH METHODS (Strongly-Typed Results)
  // ============================================

  /// Text search with strongly-typed results.
  ///
  /// Returns a list of [TextSearchResult] objects instead of raw maps.
  Future<List<TextSearchResult>> textTyped(
    String query, {
    SearchOptions options = const SearchOptions(),
    String? region,
    String? safesearch,
    String? timelimit,
    int? maxResults,
    int? page,
    String? backend,
  }) async {
    final results = await text(
      query,
      region: region ?? options.region.code,
      safesearch: safesearch ?? options.safeSearch.code,
      timelimit: timelimit ?? options.timeLimit.code,
      maxResults: maxResults ?? options.maxResults,
      page: page ?? options.page,
      backend: backend ?? options.backend,
    );
    return results.map(TextSearchResult.fromJson).toList();
  }

  /// Image search with strongly-typed results.
  Future<List<ImageSearchResult>> imagesTyped(
    String query, {
    SearchOptions options = const SearchOptions(),
    String? region,
    String? safesearch,
    String? timelimit,
    int? maxResults,
    int? page,
    String? backend,
  }) async {
    final results = await images(
      query,
      region: region ?? options.region.code,
      safesearch: safesearch ?? options.safeSearch.code,
      timelimit: timelimit ?? options.timeLimit.code,
      maxResults: maxResults ?? options.maxResults,
      page: page ?? options.page,
      backend: backend ?? options.backend,
    );
    return results.map(ImageSearchResult.fromJson).toList();
  }

  /// Video search with strongly-typed results.
  Future<List<VideoSearchResult>> videosTyped(
    String query, {
    SearchOptions options = const SearchOptions(),
    String? region,
    String? safesearch,
    String? timelimit,
    int? maxResults,
    int? page,
    String? backend,
  }) async {
    final results = await videos(
      query,
      region: region ?? options.region.code,
      safesearch: safesearch ?? options.safeSearch.code,
      timelimit: timelimit ?? options.timeLimit.code,
      maxResults: maxResults ?? options.maxResults,
      page: page ?? options.page,
      backend: backend ?? options.backend,
    );
    return results.map(VideoSearchResult.fromJson).toList();
  }

  /// News search with strongly-typed results.
  Future<List<NewsSearchResult>> newsTyped(
    String query, {
    SearchOptions options = const SearchOptions(),
    String? region,
    String? safesearch,
    String? timelimit,
    int? maxResults,
    int? page,
    String? backend,
  }) async {
    final results = await news(
      query,
      region: region ?? options.region.code,
      safesearch: safesearch ?? options.safeSearch.code,
      timelimit: timelimit ?? options.timeLimit.code,
      maxResults: maxResults ?? options.maxResults,
      page: page ?? options.page,
      backend: backend ?? options.backend,
    );
    return results.map(NewsSearchResult.fromJson).toList();
  }

  /// Maps search with strongly-typed results.
  Future<List<MapsResult>> mapsTyped(
    String query, {
    SearchOptions options = const SearchOptions(),
  }) async {
    final results = await maps(
      query,
      region: options.region.code,
      safesearch: options.safeSearch.code,
      maxResults: options.maxResults,
      page: options.page,
      backend: options.backend,
    );
    return results.map(MapsResult.fromJson).toList();
  }

  /// Translation search with strongly-typed results.
  Future<List<TranslationResult>> translateTyped(
    String query, {
    SearchOptions options = const SearchOptions(),
  }) async {
    final results = await translate(
      query,
      region: options.region.code,
      safesearch: options.safeSearch.code,
      maxResults: options.maxResults,
      page: options.page,
      backend: options.backend,
    );
    return results.map(TranslationResult.fromJson).toList();
  }

  // ============================================
  // INSTANT ANSWERS & SUGGESTIONS
  // ============================================

  /// Get instant answer for a query.
  ///
  /// Returns structured information like definitions, calculations,
  /// Wikipedia summaries, etc.
  Future<InstantAnswer?> instantAnswer(String query) =>
      instantAnswerService.getInstantAnswer(query);

  /// Get search suggestions/autocomplete for a query.
  Future<List<SearchSuggestion>> suggestions(String query) =>
      instantAnswerService.getSuggestions(query);

  /// Get spelling correction suggestion for a query.
  Future<String?> spellingCorrection(String query) =>
      instantAnswerService.getSpellingCorrection(query);

  // ============================================
  // ADVANCED SEARCH FEATURES
  // ============================================

  /// Search with options object for cleaner API.
  Future<List<Map<String, dynamic>>> searchWithOptions(
    String query, {
    required String category,
    SearchOptions options = const SearchOptions(),
  }) {
    // Check cache first
    final cached = _cache?.get(category, query, options);
    if (cached != null) return Future.value(cached);

    return _search(
      category: category,
      query: query,
      region: options.region.code,
      safesearch: options.safeSearch.code,
      timelimit: options.timeLimit.code,
      maxResults: options.maxResults,
      page: options.page,
      backend: options.backend,
    ).then((results) {
      // Store in cache
      _cache?.put(category, query, options, results);
      return results;
    });
  }

  /// Search multiple queries in parallel.
  ///
  /// Useful for batch processing or getting related results.
  Future<Map<String, List<Map<String, dynamic>>>> batchSearch(
    List<String> queries, {
    String category = 'text',
    SearchOptions options = const SearchOptions(),
    int maxConcurrency = 3,
  }) async {
    final results = <String, List<Map<String, dynamic>>>{};
    final manager = ConcurrentSearchManager(maxConcurrency: maxConcurrency);

    final futures = queries.map(
      (query) async => manager.run(() async {
        final queryResults = await searchWithOptions(
          query,
          category: category,
          options: options,
        );
        return MapEntry(query, queryResults);
      }),
    );

    final entries = await Future.wait(futures);
    for (final entry in entries) {
      results[entry.key] = entry.value;
    }

    return results;
  }

  /// Perform a streaming search.
  ///
  /// Returns a stream of [SearchEvent]s which emit results as they arrive
  /// from different search engines.
  Stream<SearchEvent<BaseResult>> streamSearch(
    String query, {
    String category = 'text',
    SearchOptions options = const SearchOptions(),
  }) {
    final controller = StreamingSearchController<BaseResult>();

    // Start search in background
    _streamSearch(
      controller: controller,
      category: category,
      query: query,
      options: options,
    );

    return controller.stream;
  }

  Future<void> _streamSearch({
    required StreamingSearchController<BaseResult> controller,
    required String category,
    required String query,
    required SearchOptions options,
  }) async {
    controller.start();

    try {
      if (query.isEmpty) {
        throw DDGSException('query is mandatory.');
      }

      final enginesList = _getEngines(category, options.backend);
      final uniqueProviders = enginesList.map((e) => e.provider).toSet();
      final seenProviders = <String>{};

      final maxWorkers =
          min(uniqueProviders.length, (options.maxResults / 10).ceil() + 1);

      controller.updateProgress(
        SearchProgress(
          enginesQueried: 0,
          totalEngines: min(enginesList.length, maxWorkers),
          resultsFound: 0,
        ),
      );

      final futures = <Future<void>>[];
      var workersStarted = 0;
      var resultsFound = 0;
      final completedEngines = <String>[];
      final failedEngines = <String>[];

      for (final engine in enginesList) {
        if (seenProviders.contains(engine.provider) || controller.isCancelled) {
          continue;
        }

        if (workersStarted >= maxWorkers) break;

        workersStarted++;
        final future = (() async {
          final stopwatch = Stopwatch()..start();
          try {
            // Rate limiting check could go here if exposed

            final results = await engine
                .search(
                  query: query,
                  region: options.region.code,
                  safesearch: options.safeSearch.code,
                  timelimit: options.timeLimit.code,
                  page: options.page,
                )
                .timeout(_timeout);

            if (controller.isCancelled) return;

            if (results != null && results.isNotEmpty) {
              // Add results
              controller.addResults(
                SearchResultChunk(
                  results: results,
                  engine: engine.name,
                  fetchDuration: stopwatch.elapsed,
                  totalResultsSoFar: resultsFound + results.length,
                ),
              );

              resultsFound += results.length;
              seenProviders.add(engine.provider);
            }

            completedEngines.add(engine.name);
          } catch (e) {
            if (!controller.isCancelled) {
              controller.addError(engine.name, e.toString());
              failedEngines.add(engine.name);
            }
          } finally {
            if (!controller.isCancelled) {
              controller.updateProgress(
                SearchProgress(
                  enginesQueried:
                      completedEngines.length + failedEngines.length,
                  totalEngines: workersStarted,
                  resultsFound: resultsFound,
                  completedEngines: completedEngines,
                  failedEngines: failedEngines,
                ),
              );
            }
          }
        })();

        futures.add(future);
      }

      await Future.wait(futures);

      if (!controller.isCancelled) {
        controller.complete(
          SearchProgress(
            enginesQueried: workersStarted,
            totalEngines: workersStarted,
            resultsFound: resultsFound,
            completedEngines: completedEngines,
            failedEngines: failedEngines,
            status: 'Completed',
          ),
        );
      }
    } catch (e) {
      if (!controller.isCancelled) {
        controller.addError('system', e.toString());
        controller.cancel(); // Or complete with error?
      }
    }
  }

  /// Get all available search engines for a category.
  List<String> getAvailableEnginesFor(String category) =>
      engines[category]?.keys.toList() ?? [];

  /// Get cache statistics (if caching is enabled).
  CacheStats? get cacheStats => _cache?.stats;

  /// Clear the result cache.
  void clearCache() => _cache?.clear();

  /// Close all HTTP clients.
  void close() {
    for (final engine in _enginesCache.values) {
      engine.close();
    }
    _enginesCache.clear();
    _instantAnswerService?.close();
    _rateLimiter.reset();
  }
}
