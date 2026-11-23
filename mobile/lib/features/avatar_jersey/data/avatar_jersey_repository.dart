import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../auth/domain/auth_user.dart';
import '../domain/avatar_jersey_models.dart';

class AvatarJerseyRepository {
  final Dio _dio;

  AvatarJerseyRepository(this._dio);

  Future<AuthUser> updateMyAvatarAndStats({
    required AvatarConfig avatarConfig,
    required String position,
    required int heightCm,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/users/me/avatar',
      data: {
        'avatarConfig': avatarConfig.toJson(),
        'position': position,
        'heightCm': heightCm,
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to update avatar');
    }

    return AuthUser.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> createTeam({
    required String name,
    required String tag,
    required int captainJerseyNumber,
    required LogoConfig logoConfig,
    required JerseyConfig jerseyConfig,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/teams',
      data: {
        'name': name,
        'tag': tag.toUpperCase(),
        'captainJerseyNumber': captainJerseyNumber,
        'logoConfig': logoConfig.toJson(),
        'jerseyConfig': jerseyConfig.toJson(),
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to create team');
    }

    return body['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTeamDesign({
    required String teamId,
    required LogoConfig logoConfig,
    required JerseyConfig jerseyConfig,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/teams/$teamId/design',
      data: {
        'logoConfig': logoConfig.toJson(),
        'jerseyConfig': jerseyConfig.toJson(),
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to update team design',
      );
    }

    return body['data'] as Map<String, dynamic>;
  }
}

final avatarJerseyRepositoryProvider = Provider<AvatarJerseyRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return AvatarJerseyRepository(dio);
});
