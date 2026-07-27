import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Production URL. For local emulator dev use: 'http://10.0.2.2:3001/api'
const _kApiBase = 'https://tasklog-je8z.onrender.com/api';

const _storage = FlutterSecureStorage();

Dio _buildDio() {
  final dio = Dio(BaseOptions(
    baseUrl: _kApiBase,
    connectTimeout: const Duration(seconds: 75),
    receiveTimeout: const Duration(seconds: 75),
    headers: {'Content-Type': 'application/json'},
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await _storage.read(key: 'ft_token');
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    },
    onError: (error, handler) async {
      if (error.response?.statusCode == 401) {
        await _storage.deleteAll();
      }
      handler.next(error);
    },
  ));

  return dio;
}

final _dio = _buildDio();

class ApiClient {
  // ── Auth ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> login(
      String username, String password) async {
    final res = await _dio.post('/auth/login',
        data: {'username': username, 'password': password});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> register(
      String name, String username, String email, String password) async {
    final res = await _dio.post('/auth/register', data: {
      'name': name,
      'username': username,
      'email': email,
      'password': password,
    });
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> me() async {
    final res = await _dio.get('/auth/me');
    return res.data as Map<String, dynamic>;
  }

  // ── Projects ──────────────────────────────────────────────────────
  static Future<List<dynamic>> getProjects() async {
    final res = await _dio.get('/projects');
    return res.data as List<dynamic>;
  }

  static Future<Map<String, dynamic>> createProject(
      String name, String color) async {
    final res =
        await _dio.post('/projects', data: {'name': name, 'color': color});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> updateProject(
      int id, String name, String color) async {
    final res = await _dio
        .put('/projects/$id', data: {'name': name, 'color': color});
    return res.data as Map<String, dynamic>;
  }

  static Future<void> deleteProject(int id) async {
    await _dio.delete('/projects/$id');
  }

  static Future<void> archiveProject(int id) async {
    await _dio.patch('/projects/$id/archive');
  }

  static Future<Map<String, dynamic>> unarchiveProject(int id) async {
    final res = await _dio.patch('/projects/$id/unarchive');
    return res.data as Map<String, dynamic>;
  }

  // ── Tasks ─────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> createTask(
      Map<String, dynamic> data) async {
    final res = await _dio.post('/tasks', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> updateTask(
      int id, Map<String, dynamic> data) async {
    final res = await _dio.put('/tasks/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> toggleTask(int id) async {
    final res = await _dio.patch('/tasks/$id/toggle');
    return res.data as Map<String, dynamic>;
  }

  static Future<void> deleteTask(int id) async {
    await _dio.delete('/tasks/$id');
  }

  // ── Comments ──────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> createComment(
      Map<String, dynamic> data) async {
    final res = await _dio.post('/comments', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> updateComment(
      int id, String text, DateTime? createdAt) async {
    final data = <String, dynamic>{'text': text};
    if (createdAt != null) {
      data['created_at'] = createdAt.toIso8601String();
    }
    final res = await _dio.put('/comments/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<void> deleteComment(int id) async {
    await _dio.delete('/comments/$id');
  }

  // ── Project Notes ─────────────────────────────────────────────────
  static Future<Map<String, dynamic>> createProjectNote(
      Map<String, dynamic> data) async {
    final res = await _dio.post('/project-notes', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> updateProjectNote(
      int id, String text, DateTime? createdAt) async {
    final data = <String, dynamic>{'text': text};
    if (createdAt != null) {
      data['created_at'] = createdAt.toIso8601String();
    }
    final res = await _dio.put('/project-notes/$id', data: data);
    return res.data as Map<String, dynamic>;
  }

  static Future<void> deleteProjectNote(int id) async {
    await _dio.delete('/project-notes/$id');
  }

  // ── Members ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> addMember(
      int projectId, int userId) async {
    final res = await _dio.post('/projects/$projectId/members',
        data: {'user_id': userId});
    return res.data as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> removeMember(
      int projectId, int userId) async {
    final res = await _dio.delete('/projects/$projectId/members/$userId');
    return res.data as Map<String, dynamic>;
  }

  // ── Users search ──────────────────────────────────────────────────
  static Future<List<dynamic>> searchUsers(String q) async {
    final res = await _dio.get('/users/search',
        queryParameters: {'q': q});
    return res.data as List<dynamic>;
  }

  static bool isNetworkError(Object e) {
    if (e is DioException) {
      return e.type == DioExceptionType.connectionError ||
          isTimeoutError(e);
    }
    return false;
  }

  static bool isTimeoutError(Object e) {
    if (e is DioException) {
      return e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout;
    }
    return false;
  }

  static String parseError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        return data['error'] as String? ?? 'Error de servidor';
      }
      if (isTimeoutError(e)) {
        return 'El servidor tardó demasiado. Intentá de nuevo.';
      }
      return 'Error de conexión';
    }
    return e.toString();
  }
}
