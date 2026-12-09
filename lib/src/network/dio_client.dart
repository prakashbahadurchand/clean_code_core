import 'package:dio/dio.dart';

/// Lightweight, configurable wrapper around [Dio] for dependency injection.
class DioClient {
  /// Wraps an existing [Dio] instance.
  const DioClient(this._dio);

  /// Creates a configured [DioClient] with standard timeouts and interceptors.
  factory DioClient.create({
    required String baseUrl,
    Duration connectTimeout = const Duration(seconds: 30),
    Duration receiveTimeout = const Duration(seconds: 30),
    Duration sendTimeout = const Duration(seconds: 30),
    Map<String, dynamic>? headers,
    List<Interceptor> interceptors = const [],
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        sendTimeout: sendTimeout,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          ...?headers,
        },
      ),
    );
    if (interceptors.isNotEmpty) {
      dio.interceptors.addAll(interceptors);
    }
    return DioClient(dio);
  }

  final Dio _dio;

  /// Underlying [Dio] client instance.
  Dio get client => _dio;
}
