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

/// Answers each request with the next of [_statuses].
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._statuses);
  final List<int> _statuses;
  final List<Object?> tokens = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    tokens.add(options.headers['Authorization']);
    return ResponseBody.fromString('ok', _statuses.removeAt(0));
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('AuthInterceptor refresh', () {
    const key = CleanCodeStorageKeys.accessToken;
    late _InMemorySecureStorage storage;
    late int refreshes;
    late int unauthorized;

    setUp(() async {
      storage = _InMemorySecureStorage();
      await storage.write(key, 'old');
      refreshes = 0;
      unauthorized = 0;
    });

    (Dio, _FakeAdapter) client({
      required List<int> first,
      List<int> retry = const [],
      Future<String?> Function()? refresh,
    }) {
      final retryAdapter = _FakeAdapter([...retry]);
      final dio = Dio()..httpClientAdapter = _FakeAdapter([...first]);
      dio.interceptors.add(
        AuthInterceptor(
          storage,
          retryDio: Dio()..httpClientAdapter = retryAdapter,
          onUnauthorized: () async => unauthorized++,
          onRefreshToken: (_) {
            refreshes++;
            return refresh?.call() ?? Future.value('new');
          },
        ),
      );
      return (dio, retryAdapter);
    }

    test('refreshes once for concurrent 401s', () async {
      final (dio, retry) = client(first: [401, 401], retry: [200, 200]);
      await Future.wait([
        dio.get<void>('https://x.dev/a'),
        dio.get<void>('https://x.dev/b'),
      ]);
      expect(refreshes, 1);
      expect(retry.tokens, ['Bearer new', 'Bearer new']);
    });

    test('keeps the new token when the retry fails', () async {
      final (dio, _) = client(first: [401], retry: [500]);
      await expectLater(
        dio.get<void>('https://x.dev'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            500,
          ),
        ),
      );
      expect(await storage.read(key), 'new');
      expect(unauthorized, 0);
    });

    test('clears the session when the new token is rejected', () async {
      final (dio, _) = client(first: [401], retry: [401]);
      await expectLater(dio.get<void>('https://x.dev'), throwsException);
      expect(await storage.read(key), isNull);
      expect(unauthorized, 1);
    });

    test('stays signed in when the refresh fails offline', () async {
      final (dio, _) = client(
        first: [401],
        refresh: () async => throw const NetworkException(),
      );
      await expectLater(dio.get<void>('https://x.dev'), throwsException);
      expect(await storage.read(key), 'old');
      expect(unauthorized, 0);
    });

    test('clears the session when the refresh is rejected', () async {
      final (dio, _) = client(
        first: [401],
        refresh: () async => throw const AuthException(),
      );
      await expectLater(dio.get<void>('https://x.dev'), throwsException);
      expect(await storage.read(key), isNull);
      expect(unauthorized, 1);
    });
  });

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
