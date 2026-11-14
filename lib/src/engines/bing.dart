/// Bing search engine implementation.
library;

import 'dart:convert';
import '../base_search_engine.dart';
import '../results.dart';

/// Unwrap Bing-wrapped URL to extract original URL.
String? unwrapBingUrl(String rawUrl) {
  try {
    final uri = Uri.parse(rawUrl);
    final uVals = uri.queryParameters['u'];
    if (uVals == null || uVals.length <= 2) return null;

    // Drop first two characters, pad to multiple of 4, then decode
    final b64Part = uVals.substring(2);
    final padding = '=' * (4 - b64Part.length % 4);
    final decoded =
        base64Url.decode(b64Part + (padding == '====' ? '' : padding));
    return utf8.decode(decoded);
  } catch (e) {
    return null;
  }
}

/// Bing search engine.
class BingEngine extends BaseSearchEngine<TextResult> {
  BingEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'bing';

  @override
  String get category => 'text';

  @override
  String get provider => 'bing';

  @override
  double get priority => 3;

  @override
  String get searchUrl => 'https://www.bing.com/search';

  @override
  String get searchMethod => 'GET';

  @override
  String get itemsSelector => 'li.b_algo';

  @override
  Map<String, String> get elementsSelector => {
        'title': 'h2 a',
        'href': 'h2 a',
        'body': 'p',
      };

  @override
  Map<String, String> buildPayload({
    required String query,
    required String region,
    required String safesearch,
    String? timelimit,
    int page = 1,
    Map<String, dynamic>? extra,
  }) {
    final parts = region.toLowerCase().split('-');
    final country = parts[0];

    const countryMap = {
      'us': 'US',
      'uk': 'GB',
      'gb': 'GB',
      'de': 'DE',
      'fr': 'FR',
      'es': 'ES',
      'it': 'IT',
      'jp': 'JP',
      'cn': 'CN',
      'ru': 'RU',
      'br': 'BR',
      'in': 'IN',
      'au': 'AU',
      'ca': 'CA',
    };
    final cc = countryMap[country] ?? country.toUpperCase();

    // Qualify generic local-intent queries (e.g. 'weather today') with the country
    // so search results reflect the requested region rather than the runner's IP address.
    var finalQuery = query;
    if (region != 'wt-wt' &&
        (query.toLowerCase() == 'weather today' ||
            query.toLowerCase() == 'weather')) {
      const countryNames = {
        'us': 'United States',
        'uk': 'United Kingdom',
        'gb': 'United Kingdom',
        'de': 'Germany',
        'fr': 'France',
        'es': 'Spain',
        'it': 'Italy',
        'jp': 'Japan',
        'in': 'India',
      };
      final countryName = countryNames[country] ?? cc;
      finalQuery = '$query in $countryName';
    }

    final safeMap = {'on': 'strict', 'moderate': 'demote', 'off': 'off'};
    final adlt = safeMap[safesearch.toLowerCase()] ?? 'demote';

    final payload = {
      'q': finalQuery,
      'adlt': adlt,
    };

    if (timelimit != null) {
      const ageMap = {
        'd': 'age-1d',
        'w': 'age-7d',
        'm': 'age-30d',
        'y': 'age-365d',
      };
      final age = ageMap[timelimit.toLowerCase()];
      if (age != null) {
        payload['qft'] = '+filterui:$age';
      }
    }

    if (page > 1) {
      payload['first'] = '${(page - 1) * 10 + 1}';
      payload['FORM'] = 'PERE${page > 2 ? page - 2 : ''}';
    }

    return payload;
  }

  @override
  Future<List<TextResult>?> search({
    required String query,
    String region = 'us-en',
    String safesearch = 'moderate',
    String? timelimit,
    int page = 1,
    Map<String, dynamic>? extra,
  }) async {
    final payload = buildPayload(
      query: query,
      region: region,
      safesearch: safesearch,
      timelimit: timelimit,
      page: page,
      extra: extra,
    );

    final parts = region.toLowerCase().split('-');
    final country = parts[0];
    final lang = parts.length > 1 ? parts[1] : parts[0];
    const countryMap = {
      'us': 'US',
      'uk': 'GB',
      'gb': 'GB',
      'de': 'DE',
      'fr': 'FR',
      'es': 'ES',
      'it': 'IT',
      'jp': 'JP',
      'cn': 'CN',
      'ru': 'RU',
      'br': 'BR',
      'in': 'IN',
      'au': 'AU',
      'ca': 'CA',
    };
    final cc = countryMap[country] ?? country.toUpperCase();
    final adlt = payload['adlt']?.toUpperCase() ?? 'DEMO';

    final headers = {
      'Accept-Language': '$lang-$cc,$lang;q=0.9',
      'Cookie': 'SRCHHPGUSR=ADLT=$adlt',
    };

    final htmlText = await request(
      searchMethod,
      searchUrl,
      params: payload,
      headers: headers,
    );

    if (htmlText == null) return null;

    final results = extractResults(htmlText);
    return postExtractResults(results);
  }

  @override
  List<TextResult> extractResults(String htmlText) {
    final results = <TextResult>[];
    final document = extractTree(htmlText);
    final items = document.querySelectorAll(itemsSelector);

    for (final item in items) {
      final titleElement = item.querySelector(elementsSelector['title']!);
      final hrefElement = item.querySelector(elementsSelector['href']!);
      final bodyElement = item.querySelector(elementsSelector['body']!);

      final title = titleElement?.text ?? '';
      var href = hrefElement?.attributes['href'] ?? '';
      final body = bodyElement?.text ?? '';

      // Unwrap Bing URLs
      if (href.startsWith('https://www.bing.com/ck/a?')) {
        href = unwrapBingUrl(href) ?? href;
      }

      if ((title.isNotEmpty || href.isNotEmpty) &&
          !href.startsWith('https://www.bing.com/aclick?')) {
        results.add(TextResult(title: title, href: href, body: body));
      }
    }

    return results;
  }
}
