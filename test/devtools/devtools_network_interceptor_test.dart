import 'dart:convert';
import 'dart:typed_data';

import 'package:clean_code_core/devtools.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  RequestOptions? sent;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent = options;
    return ResponseBody.fromString(
      '{"access_token":"s3cret","name":"Ada"}',
      200,
      headers: {
        'content-type': ['application/json'],
        'set-cookie': ['sid=s3cret'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Login {
  Map<String, Object?> toJson() => {'user': 'ada', 'password': 's3cret'};
}

void main() {
  final controller = DevtoolsNetworkInspectorController.instance;
  late _Adapter adapter;
  late Dio dio;

  setUp(() {
    controller.clear();
    adapter = _Adapter();
    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(
        DevtoolsNetworkInspectorInterceptor(
          controller: controller,
          sensitiveKeys: {'SSN'},
        ),
      );
  });

  String stored() {
    final e = controller.entries.single;
    return [
      e.id,
      e.uri,
      e.path,
      jsonEncode(e.queryParameters),
      jsonEncode(e.requestHeaders),
      jsonEncode(e.requestBody),
      jsonEncode(e.requestExtra),
      jsonEncode(e.responseHeaders),
      jsonEncode(e.responseBody),
    ].join('\n');
  }

  final bodies = <String, Object Function()>{
    'map': () => {
      'user': 'ada',
      'nested': [
        {'password': 's3cret', 'ssn': 's3cret'},
      ],
    },
    'model': _Login.new,
    'JSON text': () => '{"user":"ada","password":"s3cret"}',
    'form text': () => 'user=ada&password=s3cret',
    'form data': () => FormData.fromMap({'user': 'ada', 'password': 's3cret'}),
  };

  for (final MapEntry(key: name, value: body) in bodies.entries) {
    test('redacts a $name body everywhere but in the request', () async {
      final data = body();
      final response = await dio.post<Map<String, dynamic>>(
        '/login?api_key=s3cret&q=a%20b',
        data: data,
        queryParameters: {'token': 's3cret', 'page': 1},
        options: Options(
          headers: {'X-Api-Key': 's3cret', 'X-App': 'demo'},
          extra: {'refresh_token': 's3cret'},
        ),
      );

      expect(stored(), isNot(contains('s3cret')));
      expect(stored(), allOf(contains('ada'), contains('Ada')));
      expect(stored(), allOf(contains('demo'), contains('q=a%20b')));
      expect(controller.entries.single.isSuccess, isTrue);

      expect(response.data!['access_token'], 's3cret');
      expect(adapter.sent!.data, same(data));
      expect(adapter.sent!.uri.queryParameters['token'], 's3cret');
      expect(adapter.sent!.headers['X-Api-Key'], 's3cret');
    });
  }
}
