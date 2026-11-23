import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../domain/auth_user.dart';

class AuthRepository {
  final Dio _dio;

  AuthRepository(this._dio);

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'email': email,
        'password': password,
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Login failed');
    }

    final data = body['data'] as Map<String, dynamic>;
    return AuthResult(
      user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
      token: data['token'] as String,
    );
  }

  Future<AuthResult> register({
    required String email,
    required String username,
    required String password,
    String? position,
    int? heightCm,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/register',
      data: {
        'email': email,
        'username': username,
        'password': password,
        if (position != null) 'position': position,
        if (heightCm != null) 'heightCm': heightCm,
      },
    );

    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Registration failed');
    }

    final data = body['data'] as Map<String, dynamic>;
    return AuthResult(
      user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
      token: data['token'] as String,
    );
  }

  Future<AuthUser> fetchMe() async {
    final response = await _dio.get<Map<String, dynamic>>('/users/me');
    final body = response.data;
    if (body == null || body['success'] != true || body['data'] == null) {
      throw ApiException((body?['error'] as String?) ?? 'Failed to load profile');
    }

    return AuthUser.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> deleteMyAccount() async {
    final response = await _dio.delete<Map<String, dynamic>>('/users/me');
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to delete account',
      );
    }
  }

  Future<String?> requestPasswordReset({required String email}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/forgot-password',
      data: {'email': email.trim()},
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to request password reset',
      );
    }
    final data = body['data'] as Map<String, dynamic>?;
    return data?['devResetCode'] as String?;
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/reset-password',
      data: {
        'email': email.trim(),
        'code': code.trim(),
        'newPassword': newPassword,
      },
    );
    final body = response.data;
    if (body == null || body['success'] != true) {
      throw ApiException(
        (body?['error'] as String?) ?? 'Failed to reset password',
      );
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthRepository(dio);
});
