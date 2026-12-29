import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:gql/language.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart';

import 'graphql_log_utils.dart';

/// Pretty-prints every GraphQL operation flowing through the [Link] chain:
/// the document, request variables, and response data/errors, tagged with
/// the round-trip duration. Logs in debug builds only, unless [enabled] is set.
///
/// Values of sensitive keys (passwords, tokens, secrets, one-time codes) are
/// redacted from variables and data, and request headers are never printed.
/// Values written inline in the document are not redacted: use variables.
class GraphQLLoggerLink extends Link {
  /// Creates a [GraphQLLoggerLink].
  ///
  /// [sensitiveKeys] are extra, case-insensitive field names to redact.
  /// [onLog] replaces the default `dart:developer` log.
  const GraphQLLoggerLink({
    this.sensitiveKeys = const {},
    this.enabled = kDebugMode,
    this.onLog = _developerLog,
  });

  /// Extra field names whose values are redacted.
  final Set<String> sensitiveKeys;

  /// Receives each formatted log entry.
  final void Function(String message) onLog;

  /// Whether to log at all; by default only in debug builds.
  final bool enabled;

  static const String _dividerTilde =
      '~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~';
  static const String _dividerDotted =
      '......................................................................';

  static void _developerLog(String message) => dev.log(message, name: '#');

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    if (forward == null) {
      throw StateError('GraphQLLoggerLink must be followed by another link');
    }
    if (!enabled) return forward(request);

    final String name = request.operation.operationName ?? 'UnknownOperation';
    final int colorSeed = name.hashCode;
    final Stopwatch stopwatch = Stopwatch()..start();
    String elapsed() => '(${stopwatch.elapsedMilliseconds}ms)';

    _log('📤 Request: $name 📤', colorSeed, {
      'Document': printNode(request.operation.document),
      'Variables': _prettyJson(_redact(request.variables)),
    });

    return forward(request)
        .map((Response response) {
          final List<GraphQLError> errors = response.errors ?? const [];
          final String data = _prettyJson(_redact(response.data));

          if (errors.isEmpty) {
            _log('✅ Response: $name ${elapsed()} ✅', colorSeed, {'Data': data});
          } else {
            _log('❌ Error: $name ${elapsed()} ❌', colorSeed, {
              'Data': data,
              'Errors': _prettyJson(graphQLErrorsToJson(errors)),
            });
          }
          return response;
        })
        .handleError((Object error, StackTrace stackTrace) {
          _log('💥 Exception: $name ${elapsed()} 💥', colorSeed, {
            'Error': describeLinkError(error),
          });
          Error.throwWithStackTrace(error, stackTrace);
        });
  }

  void _log(String title, int colorSeed, Map<String, String> sections) {
    final StringBuffer buffer = StringBuffer(
      '\n$_dividerTilde\n${_colorHeader(title, colorSeed)}\n$_dividerTilde\n',
    );
    sections.forEach((String label, String body) {
      buffer.write('$label: \n$body\n$_dividerDotted\n');
    });
    onLog(buffer.toString());
  }

  Object? _redact(Object? value) =>
      redactSensitive(value, extraKeys: sensitiveKeys);

  static String _colorHeader(String text, int seed) {
    final int colorCode = 91 + (seed.abs() % 6);
    return '\x1B[${colorCode}m$text\x1B[0m';
  }

  static String _prettyJson(Object? jsonObject) {
    if (jsonObject == null) {
      return '\x1B[33mnull\x1B[0m';
    }

    // Uploads and custom scalars are not JSON-encodable: print them as text.
    String jsonString = JsonEncoder.withIndent(
      '  ',
      (Object? value) => value.toString(),
    ).convert(jsonObject);

    jsonString = jsonString.replaceAllMapped(
      RegExp(
        r'("([^"\\]*(\\.[^"\\]*)*)")|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?|\btrue\b|\bfalse\b|\bnull\b)',
      ),
      (Match match) => match.group(1) != null
          ? '\x1B[32m${match.group(1)}\x1B[0m'
          : '\x1B[33m${match.group(4)}\x1B[0m',
    );

    jsonString = jsonString.replaceAllMapped(
      RegExp(r'\x1B\[32m("([^"\\]*(\\.[^"\\]*)*)")\x1B\[0m(?=\s*:)'),
      (Match match) => '\x1B[36m${match.group(1)}\x1B[0m',
    );

    return jsonString.replaceAll(r'\n', '\n');
  }
}
