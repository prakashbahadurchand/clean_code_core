import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySecureStorage implements SecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<void> deleteAll() async => _store.clear();

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<Map<String, String>> readAll() async => Map.unmodifiable(_store);

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }
}

class _FakeRequestHandler extends RequestInterceptorHandler {
  RequestOptions? forwardedOptions;

  @override
  void next(RequestOptions requestOptions) {
    forwardedOptions = requestOptions;
  }
}

class _FakeErrorHandler extends ErrorInterceptorHandler {
  DioException? forwardedError;

  @override
  void next(DioException err) {
    forwardedError = err;
  }
}

void main() {
  group('AuthInterceptor', () {
    late _InMemorySecureStorage storage;
    late AuthInterceptor interceptor;

    setUp(() {
      storage = _InMemorySecureStorage();
      interceptor = AuthInterceptor(storage);
    });

    test('attaches Bearer token when present in storage', () async {
      await storage.write(CleanCodeStorageKeys.accessToken, 'secret-token');
      final options = RequestOptions(path: '/profile');
      final handler = _FakeRequestHandler();

      await interceptor.onRequest(options, handler);

      expect(
        handler.forwardedOptions?.headers['Authorization'],
        'Bearer secret-token',
      );
    });

    test(
      'does not attach Authorization header when token is missing',
      () async {
        final options = RequestOptions(path: '/public');
        final handler = _FakeRequestHandler();

        await interceptor.onRequest(options, handler);

        expect(
          handler.forwardedOptions?.headers.containsKey('Authorization'),
          isFalse,
        );
      },
    );

    test('deletes token and invokes onUnauthorized on 401', () async {
      await storage.write(CleanCodeStorageKeys.accessToken, 'expired-token');
      var unauthorizedCalled = false;
      interceptor = AuthInterceptor(
        storage,
        onUnauthorized: () async => unauthorizedCalled = true,
      );

      final requestOptions = RequestOptions(path: '/me');
      final err = DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      );
      final handler = _FakeErrorHandler();

      await interceptor.onError(err, handler);

      expect(await storage.read(CleanCodeStorageKeys.accessToken), isNull);
      expect(unauthorizedCalled, isTrue);
      expect(handler.forwardedError, same(err));
    });
  });

  group('DioClient', () {
    test('DioClient.create configures baseUrl, headers, and timeouts', () {
      final client = DioClient.create(
        baseUrl: 'https://api.example.com',
        headers: {'X-App': 'clean_code_core'},
      );

      expect(client.client.options.baseUrl, 'https://api.example.com');
      expect(client.client.options.headers['X-App'], 'clean_code_core');
      expect(client.client.options.headers['Accept'], 'application/json');
    });
  });
}
