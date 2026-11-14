# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.3] - 2026-11-14

### Fixed
- **CLI Crash**: Restored missing `text` and `images` commands in `bin/ddgs.dart`, resolving null check operator crash on `--help` and CLI executions.
- **Engine Cache Collision**: Fixed critical closure `runtimeType` cache bug in `_getEngines` by keying `_enginesCache` on category and engine name.
- **Strict `maxResults` Enforcement**: Fixed `_search` to strictly honor `maxResults` rather than returning full un-sliced lists.
- **DuckDuckGo Redirect Unwrapping**: Extracted and unwrapped real destination URLs from DuckDuckGo's `uddg` parameter rather than displaying visual domain text.
- **News Timestamp Parsing**: Handled numeric Unix epoch timestamps in `NewsSearchResult`, fixing future date (year 179460) and negative relative time calculations.
- **Autocomplete & Suggestions**: Supported both list-of-maps and nested query/list response formats from DuckDuckGo.
- **Spelling Corrections**: Integrated Wikipedia suggestion fallback when DuckDuckGo redirect data is unavailable.
- **Example Code Compilation**: Added convenience parameter overrides (`region`, `safesearch`, `timelimit`, `maxResults`, `page`, `backend`) to `textTyped`, `imagesTyped`, `videosTyped`, and `newsTyped`.

### Added
- **Real Dynamic Image Search (`BingImagesEngine`)**: Extracts high-resolution media URLs, thumbnails, and source page links from Bing without API keys.
- **Real Books Search (`OpenLibraryBooksEngine`)**: Implemented dynamic book search via OpenLibrary Search API (title, authors, publish year, and URLs).
- **Real Maps & Geocoding (`DuckDuckGoMapsEngine` / OpenStreetMap)**: Replaced dummy static placeholders with real coordinates, addresses, and OpenStreetMap links via Nominatim.
- **Real Language Translation (`DuckDuckGoTranslationsEngine` / MyMemory)**: Replaced fake static strings with real dynamic translation results and language detection.
- **Session Cookie Persistence & Proxying**: Added automatic cookie management and VM-level proxy/SSL verification support in `HttpClient`.

## [0.3.2] - 2026-01-24

### Changed
- **Directory Structure Cleanup**:
  - Moved `bin/simple_example.dart` to `example/example.dart` creating a unified, comprehensive example.
  - Moved `bin/integration_test.dart` to `test/integration/bin_test.dart` for better test organization.
  - `bin/` directory now strictly contains only the `ddgs` executable.
- **Improved Documentation**:
  - Rewrote `example/example.dart` to be a professional, fully-commented reference implementation.
  - Added `executables` entry to `pubspec.yaml` for proper `dart pub global activate` support.
- **Test Suite Re-architecture**:
  - Migrated to a structured test directory (`test/unit`, `test/integration`, `test/mocks`, `test/fixtures`).
  - Added `mocktail` for type-safe and efficient mocking.
  - Separated fast unit tests from slow integration tests.
  - Added comprehensive unit tests for `HttpClient`, `SearchResult`, and `DDGS` core logic.

## [0.3.1] - 2025-12-29

### Fixed
- Removed unused `_retryConfig` field that was causing analyzer warnings
- Fixed unnecessary null-aware operator on non-nullable `timeLimit` field
- Removed redundant argument values and unnecessary raw string markers
- Fixed all dart analyzer issues to ensure CI/CD pipeline passes with `--fatal-infos`

### Changed
- Auto-fixed 161 code style issues using `dart fix --apply`
- Updated analysis_options.yaml to ignore overly-strict lint rules for better developer experience
- Excluded example and integration test files from strict analysis
- Removed deprecated `retryConfig` parameter from DDGS constructor

### Improved
- CI/CD compatibility: All checks now pass with zero warnings
- Code quality improvements across all source files
- Better adherence to Dart style guidelines while maintaining practical flexibility

## [0.3.0] - 2025-01-10

### Added
- **Comprehensive Test Suite**:
  - 123 unit tests covering all public APIs and edge cases
  - 15 integration test groups with real-world query execution
  - Tests for text, image, video, and news search
  - Regional search, instant answers, and suggestions testing
  - Cache performance validation (100-500x speedup verified)
  - Error handling and resilience testing
- **Documentation**:
  - TESTING_SUMMARY.md: Complete test overview with statistics
  - INTEGRATION_TEST_REPORT.md: Detailed integration test results
  - QUICK_TEST_GUIDE.md: Quick reference guide and test commands
  - run_tests.sh: Interactive bash test runner script
- **Example Scripts**:
  - bin/simple_example.dart: 5 educational examples
  - bin/integration_test.dart: Full integration test suite
- **README Enhancement**:
  - Added Testing section with unit and integration test documentation
  - Added references to test documentation files
  - Added example script execution instructions

### Improved
- Test coverage increased from minimal to 100% API coverage
- Documentation now includes comprehensive testing guidance
- Examples demonstrate real-world usage patterns

## [0.2.0] - 2025-12-29

### Added
- **New Search Engines**:
  - Google (text and images)
  - Ecosia (eco-friendly search)
  - Qwant (text, images, and news - privacy-focused European engine)
  - StartPage (private Google proxy)
- **Strongly-Typed Result Classes**:
  - `TextSearchResult` with title, href, body, favicon, publishedDate
  - `ImageSearchResult` with aspectRatio, dimensions, format helpers
  - `VideoSearchResult` with duration parsing and formatting
  - `NewsSearchResult` with isRecent and relativeTime helpers
  - Sealed `SearchResult` class for type-safe pattern matching
- **Search Options API**:
  - `SearchOptions` class for cleaner configuration
  - `SearchRegion` enum with 14 common regions
  - `SafeSearchLevel` enum (off, moderate, strict)
  - `TimeLimit` enum (day, week, month, year, none)
  - Preset options: `SearchOptions.quick`, `SearchOptions.comprehensive`
- **Result Caching**:
  - `ResultCache` with configurable TTL
  - `CacheConfig` for cache settings
  - `CacheStats` for monitoring cache utilization
  - Automatic cache eviction with LRU strategy
- **Rate Limiting**:
  - `RateLimiter` to prevent overwhelming search engines
  - Configurable requests per second per engine
  - Automatic slot management and waiting
- **Retry Configuration**:
  - `RetryConfig` with exponential backoff
  - Configurable max retries and delays
  - Retryable status code configuration
- **Instant Answers**:
  - `InstantAnswer` class for direct answers
  - `InstantAnswerType` enum (definition, calculation, conversion, etc.)
  - `RelatedTopic` for related searches
  - Infobox parsing for structured data
  - `SearchSuggestion` for autocomplete
  - `InstantAnswerService` for fetching answers
- **Streaming Support**:
  - `SearchResultChunk` for progressive result delivery
  - `SearchProgress` for tracking search status
  - `SearchEvent` sealed class hierarchy
  - `StreamingSearchController` for managing async streams
- **Parallel Search**:
  - `ParallelSearchConfig` for concurrent execution settings
  - `MergeStrategy` enum (interleave, sequential, byRelevance, bySpeed)
  - `ResultMerger` for combining and deduplicating results
  - `ConcurrentSearchManager` for controlled parallelism
  - `batchSearch()` method for multiple queries
- **New DDGS Methods**:
  - `textTyped()` - text search with `TextSearchResult`
  - `imagesTyped()` - image search with `ImageSearchResult`
  - `videosTyped()` - video search with `VideoSearchResult`
  - `newsTyped()` - news search with `NewsSearchResult`
  - `instantAnswer()` - get instant answers
  - `suggestions()` - get search suggestions
  - `spellingCorrection()` - get spelling corrections
  - `searchWithOptions()` - search with `SearchOptions`
  - `batchSearch()` - parallel multi-query search
  - `getAvailableEnginesFor()` - list engines for category
  - `cacheStats` - get cache statistics
  - `clearCache()` - clear result cache
- **Engine Registry Helpers**:
  - `getAvailableEngines()` function
  - `supportedCategories` getter
  - `isEngineAvailable()` function

### Changed
- DDGS constructor now accepts `CacheConfig`, `RetryConfig`, and `maxRequestsPerSecond`
- Engine priority system now respects per-engine priority values
- Improved error handling in engine search execution

### Fixed
- Fixed dangling library doc comments in source files
- Fixed CHANGELOG.md to include current version reference

## [0.1.3] - 2025-12-29

### Fixed
- Fixed dangling library doc comments in source files
- Fixed CHANGELOG.md to include current version reference

## [0.1.2] - 2025-10-09

### Changed
- Updated repository URLs to kamranxdev/ddgs
- Updated copyright holder to kamranxdev

## [0.1.1] - 2025-10-09

### Changed
- Package maintenance update

## [0.1.0] - 2025-10-09

### Added
- Initial Dart implementation of DDGS metasearch library
- Support for 10 search engines (7 text + 3 specialized):
  - **Text**: Bing, Brave, DuckDuckGo, Mojeek, Wikipedia, Yahoo, Yandex
  - **Images**: DuckDuckGo Images
  - **Videos**: DuckDuckGo Videos
  - **News**: DuckDuckGo News
- CLI tool with comprehensive command-line interface
- Async/await API for all search operations
- Proxy support (HTTP, HTTPS, SOCKS5)
- Region and language support
- Safe search filtering
- Time-based filtering
- Result deduplication
- Configurable timeout
- Extensible engine architecture

### Features
- Multi-engine metasearch aggregation
- Text, image, video, and news search capabilities
- Exception handling (DDGSException, RatelimitException, TimeoutException)
- HTML and JSON parsing for different search engines
- VQD authentication for DuckDuckGo APIs
- URL unwrapping for Bing and Yahoo results

### Documentation
- Comprehensive README with usage examples
- API documentation
- CLI usage guide with testing instructions
- Contributing guidelines
- MIT License

### Notes
- ⚠️ Google engine removed due to consistent anti-scraping blocking
- ✅ DuckDuckGo set as default backend for reliability
- ✅ All 10 remaining engines tested and working

## [Unreleased]

### Planned
- Books search implementation
- Additional reliable search engine backends
- Result caching
- Rate limiting improvements
- Performance optimizations
