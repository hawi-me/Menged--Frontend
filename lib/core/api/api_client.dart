import 'package:dio/dio.dart';

/// A backend message: {type, params, text}. The app may render type/params natively;
/// `text` is always present and is what gets shown and spoken.
class TripMessage {
  TripMessage({
    required this.id,
    required this.type,
    required this.text,
    this.params = const {},
    this.createdAt,
  });
  final String id, type, text;
  final Map<String, dynamic> params;
  final String? createdAt;
  factory TripMessage.fromJson(Map<String, dynamic> j) => TripMessage(
    id: '${j['id']}',
    type: j['type'] as String? ?? 'update',
    text: j['text'] as String? ?? '',
    params: (j['params'] as Map?)?.cast<String, dynamic>() ?? const {},
    createdAt: j['created_at'] as String?,
  );
}

/// Talks to the Menged /v1 REST adapter. Configure with --dart-define=API_BASE_URL=https://…
/// Auth: POST /v1/devices returns an api_token; every other call sends it as a Bearer token.
class ApiClient {
  ApiClient()
    : dio = Dio(
        BaseOptions(
          baseUrl: const String.fromEnvironment('API_BASE_URL'),
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
  final Dio dio;
  bool get configured => dio.options.baseUrl.isNotEmpty;
  void setToken(String token) =>
      dio.options.headers['Authorization'] = 'Bearer $token';

  /// Registers this device; returns the api_token (also installed on the client).
  Future<String> registerDevice({
    String? fcmToken,
    required String language,
    required bool voice,
  }) async {
    final r = await dio.post<Map<String, dynamic>>(
      '/v1/devices',
      data: {'device_token': fcmToken, 'language': language, 'voice_on': voice},
    );
    final token = r.data!['api_token'] as String;
    setToken(token);
    return token;
  }

  /// Destination only: the first location point becomes the start of the trip.
  Future<Map<String, dynamic>> createTrip({
    required String destination,
    double? lat,
    double? lng,
  }) async => (await dio.post<Map<String, dynamic>>(
    '/v1/trips',
    data: {'destination': destination, 'dest_lat': ?lat, 'dest_lng': ?lng},
  )).data!;

  Future<void> sendLocations(
    String id,
    List<Map<String, dynamic>> points,
  ) async => dio.post('/v1/trips/$id/locations', data: {'locations': points});

  /// Fetches messages newer than [since] (the last message id or timestamp already seen).
  Future<List<TripMessage>> messages(String id, {String? since}) async {
    final r = await dio.get<dynamic>(
      '/v1/trips/$id/messages',
      queryParameters: {'since': ?since},
    );
    final list = r.data is List
        ? r.data as List
        : (r.data['messages'] as List? ?? const []);
    return list
        .map((e) => TripMessage.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<dynamic> nearby(double lat, double lng) async =>
      (await dio.get<dynamic>(
        '/v1/places/nearby',
        queryParameters: {
          'latitude': lat,
          'longitude': lng,
          'category': 'restaurant',
          'limit': 5,
        },
      )).data;
  Future<void> endTrip(String id) async => dio.post('/v1/trips/$id/end');
  Future<dynamic> getSettings() async =>
      (await dio.get<dynamic>('/v1/me/settings')).data;
  Future<void> putSettings(Map<String, dynamic> settings) async =>
      dio.put('/v1/me/settings', data: settings);
}
