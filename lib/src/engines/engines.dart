/// Engine registry.
library;

import '../base_search_engine.dart';
import 'bing.dart';
import 'bing_images.dart';
import 'bing_news.dart';
import 'bing_videos.dart';
import 'brave.dart';
import 'duckduckgo.dart';
import 'duckduckgo_images.dart';
import 'duckduckgo_maps.dart';
import 'duckduckgo_news.dart';
import 'duckduckgo_translations.dart';
import 'duckduckgo_videos.dart';
import 'ecosia.dart';
import 'google.dart';
import 'mojeek.dart';
import 'openlibrary.dart';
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
        })>> engines = {
  'text': {
    'bing': ({proxy, timeout, verify = true}) =>
        BingEngine(proxy: proxy, timeout: timeout, verify: verify),
    'brave': ({proxy, timeout, verify = true}) =>
        BraveEngine(proxy: proxy, timeout: timeout, verify: verify),
    'duckduckgo': ({proxy, timeout, verify = true}) =>
        DuckDuckGoEngine(proxy: proxy, timeout: timeout, verify: verify),
    'ecosia': ({proxy, timeout, verify = true}) =>
        EcosiaEngine(proxy: proxy, timeout: timeout, verify: verify),
    'google': ({proxy, timeout, verify = true}) =>
        GoogleEngine(proxy: proxy, timeout: timeout, verify: verify),
    'mojeek': ({proxy, timeout, verify = true}) =>
        MojeekEngine(proxy: proxy, timeout: timeout, verify: verify),
    'qwant': ({proxy, timeout, verify = true}) =>
        QwantEngine(proxy: proxy, timeout: timeout, verify: verify),
    'startpage': ({proxy, timeout, verify = true}) =>
        StartPageEngine(proxy: proxy, timeout: timeout, verify: verify),
    'wikipedia': ({proxy, timeout, verify = true}) =>
        WikipediaEngine(proxy: proxy, timeout: timeout, verify: verify),
    'yahoo': ({proxy, timeout, verify = true}) =>
        YahooEngine(proxy: proxy, timeout: timeout, verify: verify),
    'yandex': ({proxy, timeout, verify = true}) =>
        YandexEngine(proxy: proxy, timeout: timeout, verify: verify),
  },
  'images': {
    'bing': ({proxy, timeout, verify = true}) =>
        BingImagesEngine(proxy: proxy, timeout: timeout, verify: verify),
    'duckduckgo': ({proxy, timeout, verify = true}) =>
        DuckDuckGoImagesEngine(proxy: proxy, timeout: timeout, verify: verify),
    'google': ({proxy, timeout, verify = true}) =>
        GoogleImagesEngine(proxy: proxy, timeout: timeout, verify: verify),
    'qwant': ({proxy, timeout, verify = true}) =>
        QwantImagesEngine(proxy: proxy, timeout: timeout, verify: verify),
  },
  'videos': {
    'bing': ({proxy, timeout, verify = true}) =>
        BingVideosEngine(proxy: proxy, timeout: timeout, verify: verify),
    'duckduckgo': ({proxy, timeout, verify = true}) =>
        DuckDuckGoVideosEngine(proxy: proxy, timeout: timeout, verify: verify),
  },
  'news': {
    'bing': ({proxy, timeout, verify = true}) =>
        BingNewsEngine(proxy: proxy, timeout: timeout, verify: verify),
    'duckduckgo': ({proxy, timeout, verify = true}) =>
        DuckDuckGoNewsEngine(proxy: proxy, timeout: timeout, verify: verify),
    'qwant': ({proxy, timeout, verify = true}) =>
        QwantNewsEngine(proxy: proxy, timeout: timeout, verify: verify),
  },
  'books': {
    'openlibrary': ({proxy, timeout, verify = true}) =>
        OpenLibraryBooksEngine(proxy: proxy, timeout: timeout, verify: verify),
    'duckduckgo': ({proxy, timeout, verify = true}) =>
        OpenLibraryBooksEngine(proxy: proxy, timeout: timeout, verify: verify),
  },
  'maps': {
    'openstreetmap': ({proxy, timeout, verify = true}) =>
        DuckDuckGoMapsEngine(proxy: proxy, timeout: timeout, verify: verify),
    'duckduckgo': ({proxy, timeout, verify = true}) =>
        DuckDuckGoMapsEngine(proxy: proxy, timeout: timeout, verify: verify),
  },
  'translations': {
    'mymemory': ({proxy, timeout, verify = true}) =>
        DuckDuckGoTranslationsEngine(
          proxy: proxy,
          timeout: timeout,
          verify: verify,
        ),
    'duckduckgo': ({proxy, timeout, verify = true}) =>
        DuckDuckGoTranslationsEngine(
          proxy: proxy,
          timeout: timeout,
          verify: verify,
        ),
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
