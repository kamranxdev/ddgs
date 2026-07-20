/// Engine registry.
library;

import '../base_search_engine.dart';
import '../http_client.dart';
import 'bing.dart';
import 'brave.dart';
import 'duckduckgo.dart';
import 'duckduckgo_images.dart';
import 'duckduckgo_news.dart';
import 'duckduckgo_videos.dart';
import 'duckduckgo_maps.dart';
import 'duckduckgo_translations.dart';
import 'ecosia.dart';
import 'google.dart';
import 'mojeek.dart';
import 'qwant.dart';
import 'startpage.dart';
import 'wikipedia.dart';
import 'yahoo.dart';
import 'yandex.dart';

/// Registry of all available search engines.
///
/// Organized by category (text, images, videos, news, books).
final Map<
    String,
    Map<
        String,
        BaseSearchEngine Function({
          String? proxy,
          Duration? timeout,
          bool verify,
          HttpClient? httpClient,
        })>> engines = {
  'text': {
    'bing': ({proxy, timeout, verify = true, httpClient}) =>
        BingEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'brave': ({proxy, timeout, verify = true, httpClient}) =>
        BraveEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'duckduckgo': ({proxy, timeout, verify = true, httpClient}) =>
        DuckDuckGoEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'ecosia': ({proxy, timeout, verify = true, httpClient}) =>
        EcosiaEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'google': ({proxy, timeout, verify = true, httpClient}) =>
        GoogleEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'mojeek': ({proxy, timeout, verify = true, httpClient}) =>
        MojeekEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'qwant': ({proxy, timeout, verify = true, httpClient}) =>
        QwantEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'startpage': ({proxy, timeout, verify = true, httpClient}) =>
        StartPageEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'wikipedia': ({proxy, timeout, verify = true, httpClient}) =>
        WikipediaEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'yahoo': ({proxy, timeout, verify = true, httpClient}) =>
        YahooEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'yandex': ({proxy, timeout, verify = true, httpClient}) =>
        YandexEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
  },
  'images': {
    'duckduckgo': ({proxy, timeout, verify = true, httpClient}) =>
        DuckDuckGoImagesEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'google': ({proxy, timeout, verify = true, httpClient}) =>
        GoogleImagesEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'qwant': ({proxy, timeout, verify = true, httpClient}) =>
        QwantImagesEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
  },
  'videos': {
    'duckduckgo': ({proxy, timeout, verify = true, httpClient}) =>
        DuckDuckGoVideosEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
  },
  'news': {
    'duckduckgo': ({proxy, timeout, verify = true, httpClient}) =>
        DuckDuckGoNewsEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
    'qwant': ({proxy, timeout, verify = true, httpClient}) =>
        QwantNewsEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
  },
  'books': {},
  'maps': {
    'duckduckgo': ({proxy, timeout, verify = true, httpClient}) =>
        DuckDuckGoMapsEngine(proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
  },
  'translations': {
    'duckduckgo': ({proxy, timeout, verify = true, httpClient}) =>
        DuckDuckGoTranslationsEngine(
            proxy: proxy, timeout: timeout, verify: verify, httpClient: httpClient),
  },
};

/// Get list of all available engines for a category.
List<String> getAvailableEngines(String category) =>
    engines[category]?.keys.toList() ?? [];

/// Get all supported categories.
List<String> get supportedCategories => engines.keys.toList();

/// Check if an engine is available for a category.
bool isEngineAvailable(String category, String engine) =>
    engines[category]?.containsKey(engine) ?? false;
