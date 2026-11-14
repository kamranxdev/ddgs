/// Real OpenStreetMap Nominatim maps and places search implementation.
library;

import '../base_search_engine.dart';
import '../results.dart';
import '../utils.dart';

/// Nominatim/OpenStreetMap Maps and Places search engine.
class DuckDuckGoMapsEngine extends BaseSearchEngine<MapsResult> {
  DuckDuckGoMapsEngine({super.proxy, super.timeout, super.verify});

  @override
  String get name => 'maps';

  @override
  String get category => 'maps';

  @override
  String get provider => 'openstreetmap';

  @override
  double get priority => 1.5;

  @override
  String get searchUrl => 'https://nominatim.openstreetmap.org/search';

  @override
  String get searchMethod => 'GET';

  @override
  Map<String, String> get searchHeaders => {
        'User-Agent': 'DDGS-Dart/0.3.3 (https://github.com/kamranxdev/ddgs)',
      };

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
  }) =>
      {
        'q': query,
        'format': 'json',
        'addressdetails': '1',
        'limit': '15',
      };

  @override
  List<MapsResult> extractResults(String htmlText) {
    final results = <MapsResult>[];

    try {
      final items = jsonDecode(htmlText);
      if (items is! List) return results;

      for (final item in items) {
        if (item is! Map<String, dynamic>) continue;

        final name = item['name']?.toString() ?? '';
        final displayName = item['display_name']?.toString() ?? '';
        final lat = double.tryParse(item['lat']?.toString() ?? '');
        final lon = double.tryParse(item['lon']?.toString() ?? '');
        final osmType = item['osm_type']?.toString() ?? '';
        final osmId = item['osm_id']?.toString() ?? '';
        final url = osmType.isNotEmpty && osmId.isNotEmpty
            ? 'https://www.openstreetmap.org/$osmType/$osmId'
            : '';
        final placeType =
            item['type']?.toString() ?? item['class']?.toString() ?? '';

        final title =
            name.isNotEmpty ? name : displayName.split(',').first.trim();

        if (title.isNotEmpty || displayName.isNotEmpty) {
          results.add(
            MapsResult(
              title: title,
              href: url,
              address: displayName,
              latitude: lat,
              longitude: lon,
              description: placeType,
              source: 'OpenStreetMap',
            ),
          );
        }
      }
    } catch (_) {
      // Return empty list on parse error
    }

    return results;
  }
}
