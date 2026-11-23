import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/court_models.dart';

class CourtsRepository {
  final Dio _dio;

  CourtsRepository(this._dio);

  Future<List<CourtSummary>> fetchNearbyCourts({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/courts/nearby',
      queryParameters: {
        'lat': lat,
        'lng': lng,
        'radiusKm': radiusKm,
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to fetch nearby courts');
    }

    final list = body['data'] as List<dynamic>;
    return list
        .map((item) => CourtSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<CourtDetail> fetchCourtDetails(String courtId) async {
    final response = await _dio.get<Map<String, dynamic>>('/courts/$courtId');
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to load court details');
    }

    return CourtDetail.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<CourtSummary> createCourt({
    required String name,
    String? description,
    required double latitude,
    required double longitude,
    required int hoopCount,
    required String surfaceType,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/courts',
      data: {
        'name': name,
        if (description != null && description.isNotEmpty)
          'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'hoopCount': hoopCount,
        'surfaceType': surfaceType,
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to create court');
    }

    return CourtSummary.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<List<Map<String, dynamic>>> fetchMyTeams() async {
    final response = await _dio.get<Map<String, dynamic>>('/teams/my-teams');
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to fetch teams');
    }
    final list = body['data'] as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> scheduleMatch({
    required String courtId,
    String? hostTeamId,
    required String format,
    required DateTime scheduledAt,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/matches',
      data: {
        'courtId': courtId,
        if (hostTeamId != null && hostTeamId.isNotEmpty) 'hostTeamId': hostTeamId,
        'format': format,
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to schedule match');
    }
  }

  Future<void> acceptMatch({
    required String matchId,
    String? guestTeamId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/matches/$matchId/accept',
      data: {
        if (guestTeamId != null && guestTeamId.isNotEmpty)
          'guestTeamId': guestTeamId,
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to accept match');
    }
  }

  Future<void> joinMatchSolo(String matchId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/matches/$matchId/join-solo',
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to join pickup run');
    }
  }

  Future<void> completeMatch({
    required String matchId,
    required int hostScore,
    required int guestScore,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/matches/$matchId/complete',
      data: {
        'hostScore': hostScore,
        'guestScore': guestScore,
      },
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to record score');
    }
  }

  Future<void> confirmMatchScore(String matchId) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/matches/$matchId/confirm-score',
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to confirm score',
      );
    }
  }

  Future<void> cancelMatch(String matchId) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/matches/$matchId/cancel',
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to cancel match');
    }
  }

  Future<void> checkInToCourt(String courtId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/courts/$courtId/check-in',
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to check in');
    }
  }

  Future<void> checkOutFromCourt(String courtId) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      '/courts/$courtId/check-in',
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to check out');
    }
  }

  Future<void> updateCourtConditions({
    required String courtId,
    required bool hasLighting,
    required bool hasNets,
    required int surfaceQuality,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/courts/$courtId/conditions',
      data: {
        'hasLighting': hasLighting,
        'hasNets': hasNets,
        'surfaceQuality': surfaceQuality,
      },
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to update court conditions',
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchMatchMessages(String matchId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/matches/$matchId/messages',
    );
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to load match chat',
      );
    }
    return (body['data'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> sendMatchMessage({
    required String matchId,
    required String content,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/matches/$matchId/messages',
      data: {'content': content},
    );
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to send message',
      );
    }
    return body['data'] as Map<String, dynamic>;
  }
}

final courtsRepositoryProvider = Provider<CourtsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return CourtsRepository(dio);
});
