import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/team_models.dart';

class TeamsRepository {
  final Dio _dio;

  TeamsRepository(this._dio);

  Future<List<SquadTeam>> fetchMyTeams() async {
    final response = await _dio.get<Map<String, dynamic>>('/teams/my-teams');
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to load teams');
    }

    final list = body['data'] as List<dynamic>;
    return list
        .map((item) => SquadTeam.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> joinTeamByCode({
    required String inviteCode,
    required int jerseyNumber,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/teams/join',
      data: {
        'inviteCode': inviteCode.trim().toUpperCase(),
        'jerseyNumber': jerseyNumber,
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to join team');
    }
  }

  Future<List<ScheduledMatchSummary>> fetchMyUpcomingMatches() async {
    final response = await _dio.get<Map<String, dynamic>>('/matches/my-matches');
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to load scheduled matches',
      );
    }

    final list = body['data'] as List<dynamic>;
    return list
        .map((item) => ScheduledMatchSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<LeaderboardTeam>> fetchLeaderboard() async {
    final response = await _dio.get<Map<String, dynamic>>('/teams/leaderboard');
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to load leaderboard',
      );
    }

    final list = body['data'] as List<dynamic>;
    return list
        .map((item) => LeaderboardTeam.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

final teamsRepositoryProvider = Provider<TeamsRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return TeamsRepository(dio);
});
