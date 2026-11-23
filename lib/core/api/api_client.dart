import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../settings/settings.dart';

const defaultApiBase = 'https://menged-tvxa.onrender.com';

/// A message from the trip engine: {id, type, priority, text, params, sent_at}.
class ApiMessage {
  ApiMessage({
    required this.id,
    required this.type,
    required this.priority,
    required this.text,
    this.params = const {},
    this.sentAt,
  });
  final int id;
  final String type, priority, text;
  final Map<String, dynamic> params;
  final DateTime? sentAt;
  factory ApiMessage.fromJson(Map<String, dynamic> j) => ApiMessage(
    id: (j['id'] as num).toInt(),
    type: j['type'] as String? ?? 'update',
    priority: j['priority'] as String? ?? 'normal',
    text: j['text'] as String? ?? '',
    params: (j['params'] as Map?)?.cast<String, dynamic>() ?? const {},
    sentAt: DateTime.tryParse(j['sent_at'] as String? ?? '')?.toLocal(),
  );
}

class ApiPlace {
  const ApiPlace({
    required this.name,
    required this.lat,
    required this.lon,
    this.detail = '',
    this.kind,
    this.meters,
  });
  final String name, detail;
  final double lat, lon;
  final String? kind;
  final int? meters;
  factory ApiPlace.fromJson(Map<String, dynamic> j) => ApiPlace(
    name: j['name'] as String? ?? '',
    lat: (j['lat'] as num).toDouble(),
    lon: (j['lon'] as num).toDouble(),
    detail: j['detail'] as String? ?? '',
    kind: j['kind'] as String?,
    meters: (j['meters'] as num?)?.toInt(),
  );
}

class ApiTrip {
  const ApiTrip(this.json);
  final Map<String, dynamic> json;
  int get id => (json['id'] as num).toInt();
  String get status => json['status'] as String? ?? 'active';
  String get destName => json['dest_name'] as String? ?? '';
  String? get startName => json['start_name'] as String?;
  double? get distanceM => (json['distance_m'] as num?)?.toDouble();
  double? get distanceLeftM => (json['distance_left_m'] as num?)?.toDouble();
  double? get timeLeftS => (json['time_left_s'] as num?)?.toDouble();
  double? get durationS => (json['duration_s'] as num?)?.toDouble();
  String get mode => json['mode'] as String? ?? 'commute';
  String? get tourId => json['tour_id'] as String?;
  String? get currentStreet => json['current_street'] as String?;
}

final apiProvider = Provider<ApiClient>((ref) {
  final prefs = ref.read(preferencesProvider);
  return ApiClient(
    tokenLoader: () => prefs.getString('menged.token'),
    tokenSaver: (t) => prefs.setString('menged.token', t),
  );
});

/// Client for the Menged /v1 REST API (see Menged/app/adapters/api/routes.py).
/// Override the base URL with --dart-define=API_BASE_URL=https://…
class ApiClient {
  ApiClient({required this.tokenLoader, required this.tokenSaver})
    : dio = Dio(
        BaseOptions(
          baseUrl: const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: defaultApiBase,
          ),
          // Render free tier cold-starts can take ~50s.
          connectTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
  final Dio dio;
  final String? Function() tokenLoader;
  final Future<bool> Function(String) tokenSaver;
  Future<void>? _auth;

  static String lang(String language) => language == 'Amharic' ? 'am' : 'en';
  static String alert(String level) => level.toLowerCase();

  /// GET /health — also wakes a sleeping server.
  Future<bool> health() async {
    try {
      final r = await dio.get<dynamic>('/health');
      return r.data is Map && r.data['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Ensures a bearer token, registering the device (POST /v1/devices) once.
  Future<void> ensureAuth({String language = 'English'}) =>
      _auth ??= _doAuth(language).catchError((Object e) {
        _auth = null;
        throw e;
      });

  Future<void> _doAuth(String language) async {
    var token = tokenLoader();
    if (token == null || token.isEmpty) {
      final r = await dio.post<Map<String, dynamic>>(
        '/v1/devices',
        data: {'device_token': null, 'language': lang(language)},
      );
      token = r.data!['token'] as String;
      await tokenSaver(token);
    }
    dio.options.headers['Authorization'] = 'Bearer $token';
  }

  Future<T> _authed<T>(Future<T> Function() call) async {
    await ensureAuth();
    try {
      return await call();
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      await tokenSaver(''); // token revoked (e.g. DB reset): re-register once
      _auth = null;
      await ensureAuth();
      return call();
    }
  }

  /// GET /v1/places/search?q=
  Future<List<ApiPlace>> search(String q) => _authed(() async {
    final r = await dio.get<List<dynamic>>(
      '/v1/places/search',
      queryParameters: {'q': q},
    );
    return r.data!
        .map((e) => ApiPlace.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  /// GET /v1/places/nearby?lat=&lon=&kind=
  Future<List<ApiPlace>> nearby(
    double lat,
    double lon, {
    String kind = 'restaurant',
  }) => _authed(() async {
    final r = await dio.get<List<dynamic>>(
      '/v1/places/nearby',
      queryParameters: {'lat': lat, 'lon': lon, 'kind': kind},
    );
    return r.data!
        .map((e) => ApiPlace.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  /// GET /v1/where?lat=&lon=
  Future<String> where(double lat, double lon) => _authed(() async {
    final r = await dio.get<Map<String, dynamic>>(
      '/v1/where',
      queryParameters: {'lat': lat, 'lon': lon},
    );
    return r.data!['text'] as String;
  });

  /// POST /v1/trips — destination picked from search, or free text query.
  Future<ApiTrip> createTrip({
    ApiPlace? destination,
    String? query,
    double? startLat,
    double? startLon,
    String? mode,
    String? tourId,
  }) => _authed(() async {
    final r = await dio.post<Map<String, dynamic>>(
      '/v1/trips',
      // Routing can be slow on a cold server.
      options: Options(receiveTimeout: const Duration(seconds: 90)),
      data: {
        if (destination != null)
          'destination': {
            'lat': destination.lat,
            'lon': destination.lon,
            'name': destination.name,
          },
        if (destination == null && tourId == null) 'destination_query': query,
        'mode': ?mode,
        'tour_id': ?tourId,
        if (startLat != null && startLon != null)
          'start': {'lat': startLat, 'lon': startLon},
      },
    );
    return ApiTrip(r.data!);
  });

  /// GET /v1/trips/{id}
  Future<ApiTrip> trip(int id) => _authed(
    () async =>
        ApiTrip((await dio.get<Map<String, dynamic>>('/v1/trips/$id')).data!),
  );

  /// POST /v1/trips/{id}/locations — returns updated trip + new messages.
  Future<(ApiTrip, List<ApiMessage>)> sendLocations(
    int id,
    List<Map<String, dynamic>> points,
  ) => _authed(() async {
    final r = await dio.post<Map<String, dynamic>>(
      '/v1/trips/$id/locations',
      data: {'points': points},
    );
    return (
      ApiTrip(r.data!['trip'] as Map<String, dynamic>),
      (r.data!['messages'] as List)
          .map((e) => ApiMessage.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  });

  /// GET /v1/trips/{id}/messages?since=
  Future<List<ApiMessage>> messages(int id, {int since = 0}) =>
      _authed(() async {
        final r = await dio.get<List<dynamic>>(
          '/v1/trips/$id/messages',
          queryParameters: {'since': since},
        );
        return r.data!
            .map((e) => ApiMessage.fromJson(e as Map<String, dynamic>))
            .toList();
      });

  /// POST /v1/trips/{id}/end
  Future<ApiTrip> endTrip(int id) => _authed(
    () async => ApiTrip(
      (await dio.post<Map<String, dynamic>>('/v1/trips/$id/end')).data!,
    ),
  );

  /// GET /v1/me/settings
  Future<Map<String, dynamic>> getSettings() => _authed(
    () async => (await dio.get<Map<String, dynamic>>('/v1/me/settings')).data!,
  );

  /// PUT /v1/me/settings
  Future<void> putSettings(AppSettings s) => _authed(
    () => dio.put<dynamic>(
      '/v1/me/settings',
      data: {
        'language': lang(s.language),
        'voice_on': s.voice,
        'alert_level': alert(s.alertLevel),
        'default_mode': s.mode,
      },
    ),
  );

  /// GET /v1/tours — ready-made walking tours.
  Future<List<Tour>> tours() => _authed(() async {
    final r = await dio.get<List<dynamic>>('/v1/tours');
    return r.data!
        .map((e) => Tour.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  /// POST /v1/tours/{id}/simulate — demo walk through the real engine, no GPS.
  Future<ApiTrip> simulateTour(String id, {double speedup = 10}) => _authed(
    () async => ApiTrip(
      (await dio.post<Map<String, dynamic>>(
        '/v1/tours/$id/simulate',
        queryParameters: {'speedup': speedup},
        options: Options(receiveTimeout: const Duration(seconds: 90)),
      )).data!,
    ),
  );

  /// GET /v1/trips/{trip}/places/{place}/story — "Tell me more".
  Future<PlaceStory> story(int tripId, int placeId) => _authed(
    () async => PlaceStory.fromJson(
      (await dio.get<Map<String, dynamic>>(
        '/v1/trips/$tripId/places/$placeId/story',
      )).data!,
    ),
  );

  /// GET /v1/what?lat=&lon=&heading= — "What is this?".
  Future<WhatResult> what(double lat, double lon, {double? heading}) =>
      _authed(() async {
        final r = await dio.get<Map<String, dynamic>>(
          '/v1/what',
          queryParameters: {'lat': lat, 'lon': lon, 'heading': ?heading},
        );
        return WhatResult.fromJson(r.data!);
      });
}

class TourStop {
  const TourStop(this.id, this.name, this.lat, this.lon, this.story);
  final String id, name, story;
  final double lat, lon;
}

class Tour {
  const Tour({
    required this.id,
    required this.title,
    required this.summary,
    required this.stops,
    required this.distanceM,
    required this.minutes,
  });
  final String id, title, summary;
  final List<TourStop> stops;
  final double distanceM;
  final int minutes;
  factory Tour.fromJson(Map<String, dynamic> j) => Tour(
    id: j['id'] as String,
    title: j['title'] as String,
    summary: j['summary'] as String? ?? '',
    stops: [
      for (final s in (j['stops'] as List).cast<Map<String, dynamic>>())
        TourStop(
          s['id'] as String,
          s['name'] as String,
          (s['lat'] as num).toDouble(),
          (s['lon'] as num).toDouble(),
          s['story'] as String? ?? '',
        ),
    ],
    distanceM: (j['distance_m'] as num).toDouble(),
    minutes: (j['minutes'] as num).toInt(),
  );
}

class PlaceStory {
  const PlaceStory(this.place, this.short, this.long, this.source, this.url);
  final String place, short, long, source, url;
  bool get fromWikipedia => source == 'wikipedia';
  factory PlaceStory.fromJson(Map<String, dynamic> j) => PlaceStory(
    j['place'] as String,
    j['short'] as String,
    j['long'] as String,
    j['source'] as String? ?? 'menged',
    j['source_url'] as String? ?? '',
  );
}

class WhatResult {
  const WhatResult(this.text, this.name, this.source, this.url, this.distance);
  final String text;
  final String? name, source;
  final String url;
  final double? distance;
  factory WhatResult.fromJson(Map<String, dynamic> j) => WhatResult(
    j['text'] as String,
    j['name'] as String?,
    j['source'] as String?,
    j['source_url'] as String? ?? '',
    (j['distance_m'] as num?)?.toDouble(),
  );
}
