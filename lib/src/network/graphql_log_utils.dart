import 'package:gql_exec/gql_exec.dart' show GraphQLError;
import 'package:gql_link/gql_link.dart' show LinkException, ServerException;

final RegExp _sensitivePattern = RegExp(
  r'password|passcode|secret|token|authorization|credential|cookie|api_?-?key'
  r'|^(otp|pin|cvv)$',
  caseSensitive: false,
);

/// Copies JSON-like [value], replacing the values of sensitive keys.
///
/// [extraKeys] are additional, case-insensitive key names to redact.
Object? redactSensitive(Object? value, {Set<String> extraKeys = const {}}) {
  bool isSensitive(String key) =>
      _sensitivePattern.hasMatch(key) ||
      extraKeys.any((k) => k.toLowerCase() == key.toLowerCase());

  Object? redact(Object? value) => switch (value) {
    Map<Object?, Object?>() => {
      for (final MapEntry(:key, :value) in value.entries)
        '$key': value != null && isSensitive('$key') ? '***' : redact(value),
    },
    Iterable<Object?>() => value.map(redact).toList(),
    _ => value,
  };

  return redact(value);
}

/// The parts of [errors] worth logging, as JSON.
List<Map<String, Object?>> graphQLErrorsToJson(List<GraphQLError> errors) => [
  for (final error in errors)
    {
      'message': error.message,
      'code': ?error.extensions?['code'],
      'path': ?error.path,
    },
];

/// Describes [error] without `LinkException.toString()`, which can print the
/// full request including its auth headers.
String describeLinkError(Object error) {
  if (error is! LinkException) return error.toString();

  final buffer = StringBuffer(error.runtimeType);
  if (error is ServerException) {
    if (error.statusCode != null) {
      buffer.write(' (status ${error.statusCode})');
    }
    for (final e in error.parsedResponse?.errors ?? const <GraphQLError>[]) {
      final code = e.extensions?['code'];
      buffer.write('\n${e.message}${code == null ? '' : ' ($code)'}');
    }
  }
  final cause = error.originalException;
  if (cause != null) buffer.write('\nCause: ${describeLinkError(cause)}');
  return buffer.toString();
}
