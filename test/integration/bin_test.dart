@Tags(['integration'])
library;

import 'package:ddgs/ddgs.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Full integration suite',
    () async {
      print('🔍 DDGS Integration Tests\n');
      print('=' * 60);

      final ddgs = DDGS();

      try {
        // Test 1: Basic text search
        print('\n✅ Test 1: Basic Text Search');
        print('-' * 60);
        await testBasicTextSearch(ddgs);

        // Test 2: Text search with options
        print('\n✅ Test 2: Text Search with Different Regions');
        print('-' * 60);
        await testSearchByRegion(ddgs);

        // Test 3: Typed text search
        print('\n✅ Test 3: Typed Text Search (Strongly-Typed Results)');
        print('-' * 60);
        await testTypedSearch(ddgs);

        // Test 4: Image search
        print('\n✅ Test 4: Image Search');
        print('-' * 60);
        await testImageSearch(ddgs);

        // Test 5: Video search
        print('\n✅ Test 5: Video Search');
        print('-' * 60);
        await testVideoSearch(ddgs);

        // Test 6: News search
        print('\n✅ Test 6: News Search');
        print('-' * 60);
        await testNewsSearch(ddgs);

        // Test 7: Time-limited search
        print('\n✅ Test 7: Time-Limited Search (Last 24 Hours)');
        print('-' * 60);
        await testTimeLimitedSearch(ddgs);

        // Test 8: Safe search levels
        print('\n✅ Test 8: Safe Search Levels');
        print('-' * 60);
        await testSafeSearch(ddgs);

        // Test 9: Pagination
        print('\n✅ Test 9: Pagination');
        print('-' * 60);
        await testPagination(ddgs);

        // Test 10: Instant answers
        print('\n✅ Test 10: Instant Answers');
        print('-' * 60);
        await testInstantAnswers(ddgs);

        // Test 11: Suggestions
        print('\n✅ Test 11: Search Suggestions');
        print('-' * 60);
        await testSuggestions(ddgs);

        // Test 12: Spelling correction
        print('\n✅ Test 12: Spelling Correction');
        print('-' * 60);
        await testSpellingCorrection(ddgs);

        // Test 13: Batch search
        print('\n✅ Test 13: Batch Search (Multiple Queries)');
        print('-' * 60);
        await testBatchSearch(ddgs);

        // Test 14: Cache functionality
        print('\n✅ Test 14: Cache Functionality');
        print('-' * 60);
        await testCache(ddgs);

        // Test 15: Error handling
        print('\n✅ Test 15: Error Handling');
        print('-' * 60);
        await testErrorHandling(ddgs);

        print('\n${'=' * 60}');
        print('✨ All integration tests completed successfully!');
      } catch (e) {
        print('\n❌ Error during tests: $e');
        rethrow;
      } finally {
        ddgs.close();
      }
    },
    skip: 'Live integration tests - run with --run-skipped',
    timeout: const Timeout(Duration(minutes: 3)),
  );
}

Future<void> testBasicTextSearch(DDGS ddgs) async {
  print('Searching for: "Dart programming language"');
  final results = await ddgs.text('Dart programming language', maxResults: 3);

  expect(results, isNotEmpty, reason: 'Basic text search must return results');
  expect(results.length, inInclusiveRange(1, 3));

  final seenHrefs = <String>{};
  print('Found ${results.length} results:\n');
  for (var i = 0; i < results.length; i++) {
    final result = results[i];
    final title = result['title'] as String;
    final href = result['href'] as String;
    final body = result['body'] as String;

    expect(title, isNotEmpty, reason: 'Result title must not be empty');
    expect(href, isNotEmpty, reason: 'Result URL must not be empty');
    expect(Uri.parse(href).hasScheme, isTrue,
        reason: 'Result URL must be a valid URI');
    expect(seenHrefs.contains(href), isFalse,
        reason: 'Duplicate URL detected: $href');
    seenHrefs.add(href);

    print('  ${i + 1}. $title');
    print('     URL: $href');
    final summary = body.length > 80 ? body.substring(0, 80) : body;
    print('     Summary: $summary...\n');
  }
}

Future<void> testSearchByRegion(DDGS ddgs) async {
  print('Testing searches in different regions:\n');

  final regions = [
    ('us-en', 'United States', 'weather forecast United States NOAA'),
    ('uk-en', 'United Kingdom', 'weather forecast UK Met Office'),
    ('de-de', 'Germany', 'Wettervorhersage Deutschland DWD'),
  ];

  for (final (code, name, query) in regions) {
    print('Region: $name ($code) - query: "$query"');
    final results = await ddgs.text(
      query,
      region: code,
      maxResults: 1,
    );
    expect(results, isNotEmpty,
        reason: 'Region $name must return at least 1 result');
    final title = results.first['title'] as String;
    final href = results.first['href'] as String;
    expect(title, isNotEmpty);
    expect(href, isNotEmpty);
    print('  ✓ Got result: $title -> $href\n');
  }
}

Future<void> testTypedSearch(DDGS ddgs) async {
  print('Searching for: "Flutter mobile development"');

  final results = await ddgs.textTyped(
    'Flutter mobile development',
    options: const SearchOptions(maxResults: 2),
  );

  expect(results, isNotEmpty, reason: 'Typed search must return results');
  print('Found ${results.length} typed results:\n');
  for (var i = 0; i < results.length; i++) {
    final result = results[i];
    expect(result.title, isNotEmpty);
    expect(result.href, isNotEmpty);
    expect(result.body, isNotEmpty);
    print('  ${i + 1}. Title: ${result.title}');
    print('     Type: ${result.runtimeType}');
    print('     URL: ${result.href}');
    final bodyPreview =
        result.body.length > 60 ? result.body.substring(0, 60) : result.body;
    print('     Body: $bodyPreview...\n');
  }
}

Future<void> testImageSearch(DDGS ddgs) async {
  print('Searching for images: "sunset landscape"');

  final results = await ddgs.imagesTyped(
    'sunset landscape',
    options: const SearchOptions(maxResults: 3),
  );

  expect(results, isNotEmpty, reason: 'Image search must return results');
  print('Found ${results.length} image results:\n');
  for (var i = 0; i < results.length && i < 3; i++) {
    final result = results[i];
    expect(result.title, isNotEmpty);
    expect(result.imageUrl, isNotEmpty);
    final uri = Uri.tryParse(result.imageUrl);
    expect(uri != null && uri.hasScheme, isTrue,
        reason: 'Image URL must be valid');

    print('  ${i + 1}. Title: ${result.title}');
    print('     Image URL: ${result.imageUrl}');
    if (result.width != null && result.height != null) {
      print('     Dimensions: ${result.width}x${result.height}');
      print(
        '     Orientation: ${result.isLandscape ? 'Landscape' : result.isPortrait ? 'Portrait' : 'Square'}',
      );
    }
    print('     Source: ${result.sourceUrl}\n');
  }
}

Future<void> testVideoSearch(DDGS ddgs) async {
  print('Searching for videos: "Dart tutorial"');

  final results = await ddgs.videosTyped(
    'Dart tutorial',
    options: const SearchOptions(maxResults: 2),
  );

  expect(results, isNotEmpty, reason: 'Video search must return results');
  print('Found ${results.length} video results:\n');
  for (var i = 0; i < results.length && i < 2; i++) {
    final result = results[i];
    expect(result.title, isNotEmpty);
    expect(result.embedUrl, isNotEmpty);
    expect(result.embedUrl.startsWith('https://'), isTrue,
        reason: 'Embed URL must start with https://');
    print('  ${i + 1}. Title: ${result.title}');
    print('     Publisher: ${result.publisher ?? 'Unknown'}');
    print(
      '     Duration: ${result.formattedDuration.isNotEmpty ? result.formattedDuration : 'N/A'}',
    );
    print('     Embed URL: ${result.embedUrl}\n');
  }
}

Future<void> testNewsSearch(DDGS ddgs) async {
  print('Searching for news: "technology news"');

  final results = await ddgs.newsTyped(
    'technology news',
    options: const SearchOptions(maxResults: 2),
  );

  expect(results, isNotEmpty, reason: 'News search must return results');
  print('Found ${results.length} news results:\n');
  for (var i = 0; i < results.length && i < 2; i++) {
    final result = results[i];
    expect(result.title, isNotEmpty);
    expect(result.url, isNotEmpty);
    expect(result.publishedDate, isNotNull);
    print('  ${i + 1}. Title: ${result.title}');
    print('     Source: ${result.source ?? 'Unknown'}');
    print('     Date: ${result.publishedDate ?? 'N/A'}');
    if (result.isRecent) {
      print('     ⏰ This is recent news (within 24 hours)');
    }
    print('     Time: ${result.relativeTime}');
    print('     URL: ${result.url}\n');
  }
}

Future<void> testTimeLimitedSearch(DDGS ddgs) async {
  print('Searching for: "AI news" (last 24 hours only)\n');

  final results = await ddgs.text(
    'AI news',
    timelimit: 'd',
    maxResults: 2,
  );

  expect(results, isNotEmpty,
      reason: 'Time-limited search must return results');
  print('Found ${results.length} results from the last 24 hours:\n');
  for (var i = 0; i < results.length && i < 2; i++) {
    final result = results[i];
    expect(result['title'], isNotEmpty);
    expect(result['href'], isNotEmpty);
    print('  ${i + 1}. ${result['title']}');
    print('     URL: ${result['href']}\n');
  }
}

Future<void> testSafeSearch(DDGS ddgs) async {
  print('Testing different safe search levels:\n');

  const levels = [
    ('moderate', 'Moderate (Default)'),
    ('on', 'Strict'),
    ('off', 'Off'),
  ];

  for (final (code, name) in levels) {
    print('Safe Search: $name ($code)');
    final results = await ddgs.text(
      'Flutter programming tutorial',
      safesearch: code,
      maxResults: 1,
    );
    expect(results, isNotEmpty, reason: 'SafeSearch $code must return results');
    print('  ✓ Got result: ${results.first['title']}\n');
  }
}

Future<void> testPagination(DDGS ddgs) async {
  print('Testing pagination:\n');

  final pageResults = <int, List<Map<String, dynamic>>>{};
  for (var page = 1; page <= 3; page++) {
    print('Page $page:');
    final results = await ddgs.text(
      'programming',
      maxResults: 2,
      page: page,
    );

    expect(results, isNotEmpty, reason: 'Page $page must not be empty');
    pageResults[page] = results;

    for (var i = 0; i < results.length && i < 2; i++) {
      print('  ${i + 1}. ${results[i]['title']} (${results[i]['href']})');
    }
    print('');
  }

  // Verify that page 1 and page 2 contain different results
  final page1First = pageResults[1]!.first['href'];
  final page2First = pageResults[2]!.first['href'];
  expect(page1First != page2First, isTrue,
      reason: 'Pagination must advance to different results across pages');
}

Future<void> testInstantAnswers(DDGS ddgs) async {
  print('Testing instant answers for various queries:\n');

  final queries = ['What is Python?', 'Capital of France', '2+2'];

  for (final query in queries) {
    print('Query: "$query"');
    final answer = await ddgs.instantAnswer(query);

    expect(answer, isNotNull,
        reason: 'Query "$query" must return an instant answer');
    expect(answer!.hasContent, isTrue,
        reason: 'Instant answer must have content');
    expect(answer.answer, isNotEmpty);
    print('  Answer: ${answer.answer}');
    print('  Source: ${answer.source}');
    print('  Type: ${answer.type.name}\n');
  }
}

Future<void> testSuggestions(DDGS ddgs) async {
  print('Getting search suggestions for: "dart"\n');

  final suggestions = await ddgs.suggestions('dart');
  expect(suggestions, isNotEmpty, reason: 'Suggestions must not be empty');

  print('Found ${suggestions.length} suggestions:\n');
  for (var i = 0; i < suggestions.length; i++) {
    final suggestion = suggestions[i];
    expect(suggestion.suggestion, isNotEmpty);
    print('  ${i + 1}. ${suggestion.suggestion}');
    if (suggestion.category != null) {
      print('     Category: ${suggestion.category}');
    }
  }
}

Future<void> testSpellingCorrection(DDGS ddgs) async {
  print('Testing spelling correction:\n');

  final queries = ['pyton', 'fluttr', 'javascrip'];

  for (final query in queries) {
    print('Query: "$query"');
    final correction = await ddgs.spellingCorrection(query);

    if (correction != null) {
      print('  Suggested: "$correction"\n');
    } else {
      print('  No correction suggested\n');
    }
  }
}

Future<void> testBatchSearch(DDGS ddgs) async {
  print('Performing batch search with multiple queries:\n');

  final queries = ['Dart', 'Flutter', 'Python'];

  final results = await ddgs.batchSearch(
    queries,
    options: const SearchOptions(maxResults: 1),
  );

  expect(results.keys, containsAll(queries),
      reason: 'Batch search must contain all query keys');

  for (final query in queries) {
    final queryResults = results[query] ?? [];
    expect(queryResults, isNotEmpty,
        reason: 'Batch query "$query" must return results');
    print('Query: "$query"');
    print('  First result: ${queryResults.first['title']}');
    print('');
  }
}

Future<void> testCache(DDGS ddgs) async {
  print('Testing cache functionality:\n');

  final cachedDdgs = DDGS(cacheConfig: CacheConfig.memory);
  const options = SearchOptions(maxResults: 2);

  try {
    print('1st search (from network):');
    final start = DateTime.now();
    final results1 = await cachedDdgs.searchWithOptions(
      'flutter',
      category: 'text',
      options: options,
    );
    final duration1 = DateTime.now().difference(start);
    expect(results1, isNotEmpty, reason: '1st search must return results');
    print(
        '   Found ${results1.length} results in ${duration1.inMilliseconds}ms');

    print('2nd search (from cache):');
    final start2 = DateTime.now();
    final results2 = await cachedDdgs.searchWithOptions(
      'flutter',
      category: 'text',
      options: options,
    );
    final duration2 = DateTime.now().difference(start2);
    expect(results2, isNotEmpty,
        reason: '2nd search must return results from cache');
    expect(results2.length, equals(results1.length));
    print(
        '   Found ${results2.length} results in ${duration2.inMilliseconds}ms');

    final stats = cachedDdgs.cacheStats;
    expect(stats, isNotNull);
    expect(stats!.entries, greaterThan(0),
        reason: 'Cache must have entries stored');
    print('\nCache Statistics:');
    print('   Entries: ${stats.entries}');
    print('   Max entries: ${stats.maxEntries}');
    print('   Utilization: ${stats.utilizationPercent.toStringAsFixed(1)}%');
  } finally {
    cachedDdgs.close();
  }
}

Future<void> testErrorHandling(DDGS ddgs) async {
  print('Testing error handling:\n');

  print('Test 1: Empty query');
  try {
    await ddgs.text('');
    fail('Should have thrown DDGSException');
  } catch (e) {
    expect(e, isA<DDGSException>(),
        reason: 'Empty query must throw DDGSException');
    print('  ✓ Correctly caught: $e\n');
  }

  print('Test 2: Check available engines for text search');
  final engines = ddgs.getAvailableEnginesFor('text');
  expect(engines, isNotEmpty, reason: 'Must have available text engines');
  print('  ✓ Found ${engines.length} engines: ${engines.join(", ")}\n');

  print('Test 3: Search with auto backend (should work)');
  final results = await ddgs.text('test', maxResults: 1);
  expect(results, isNotEmpty, reason: 'Auto backend must find results');
  print('  ✓ Auto backend found results: ${results.first['title']}\n');
}
