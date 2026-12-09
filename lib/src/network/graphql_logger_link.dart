import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:gql/language.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart';

/// Pretty-prints every GraphQL operation flowing through the [Link] chain:
/// the document, request variables, and response data/errors, tagged with
/// the round-trip duration. Logs in debug and profile builds only.
class GraphQLLoggerLink extends Link {
  /// Creates a [GraphQLLoggerLink].
  const GraphQLLoggerLink();

  static const String _dividerTilde =
      '~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~';
  static const String _dividerDotted =
      '......................................................................';

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    final String operationName =
        request.operation.operationName ?? 'UnknownOperation';
    final int colorSeed = request.hashCode;

    if (kDebugMode || kProfileMode) {
      dev.log(
        '\n$_dividerTilde\n${_colorHeader('📤 Request: $operationName 📤', colorSeed)}\n$_dividerTilde\n'
        'Document: \n${printNode(request.operation.document)}\n$_dividerDotted\n'
        'Variables: \n${_prettyJson(request.variables)}\n$_dividerDotted\n',
        name: '#',
      );
    }

    final DateTime startTime = DateTime.now();

    return forward!(request)
        .map((Response response) {
          final String duration = DateTime.now()
              .difference(startTime)
              .inMilliseconds
              .toString();

          if (kDebugMode || kProfileMode) {
            if (response.errors != null && response.errors!.isNotEmpty) {
              dev.log(
                '\n$_dividerTilde\n'
                '${_colorHeader('❌ Error: $operationName (${duration}ms) ❌', colorSeed)}\n$_dividerTilde\n'
                'Data: \n${_prettyJson(response.data)}\n$_dividerDotted\n'
                'Errors: \n${_prettyJson(response.errors!.map((GraphQLError e) => e.message).toList())}\n$_dividerDotted\n',
                name: '#',
              );
            } else {
              dev.log(
                '\n$_dividerTilde\n'
                '${_colorHeader('✅ Response: $operationName (${duration}ms) ✅', colorSeed)}\n$_dividerTilde\n'
                'Data: \n${_prettyJson(response.data)}\n$_dividerDotted\n',
                name: '#',
              );
            }
          }

          return response;
        })
        .handleError((Object error, StackTrace stackTrace) {
          if (kDebugMode || kProfileMode) {
            final String duration = DateTime.now()
                .difference(startTime)
                .inMilliseconds
                .toString();

            dev.log(
              '\n$_dividerTilde\n'
              '${_colorHeader('💥 Exception: $operationName (${duration}ms) 💥', colorSeed)}\n$_dividerTilde\n'
              'Error: $error\n$_dividerDotted\n',
              name: '#',
            );
          }

          Error.throwWithStackTrace(error, stackTrace);
        });
  }

  static String _colorHeader(String text, int seed) {
    final int colorCode = 91 + (seed.abs() % 6);
    return '\x1B[${colorCode}m$text\x1B[0m';
  }

  static String _prettyJson(Object? jsonObject) {
    if (jsonObject == null) {
      return '\x1B[33mnull\x1B[0m';
    }

    try {
      String jsonString = const JsonEncoder.withIndent(
        '  ',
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
    } catch (_) {
      return jsonObject.toString();
    }
  }
}
