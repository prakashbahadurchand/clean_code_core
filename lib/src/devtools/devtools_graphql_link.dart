import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:gql/ast.dart' show OperationDefinitionNode, OperationType;
import 'package:gql/language.dart' show printNode;
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart';
import 'package:rxdart/rxdart.dart';

import '../network/graphql_log_utils.dart';
import 'devtools_logger_tabview.dart';

/// A single captured GraphQL operation entry.
@immutable
class DevtoolsGraphqlEntry {
  final String id;
  final DateTime startedAt;

  /// When the operation finished; `null` while it is in flight.
  final DateTime? completedAt;
  final String operationType;
  final String operationName;
  final String? query;
  final Map<String, dynamic> variables;
  final bool hasError;
  final String? errorMessage;

  /// `extensions['code']` of the first GraphQL error.
  final String? errorCode;

  /// Latest response as indented JSON.
  final String? responseBody;

  /// Time until the latest response.
  final Duration? duration;
  final int? statusCode;
  final Map<String, dynamic> requestHeaders;
  final Map<String, dynamic> responseHeaders;

  /// Number of responses received; more than one for subscriptions.
  final int responseCount;

  /// Whether the caller stopped listening before any response arrived.
  final bool isCancelled;

  const DevtoolsGraphqlEntry({
    required this.id,
    required this.startedAt,
    this.completedAt,
    required this.operationType,
    required this.operationName,
    this.query,
    this.variables = const {},
    this.hasError = false,
    this.errorMessage,
    this.errorCode,
    this.responseBody,
    this.duration,
    this.statusCode,
    this.requestHeaders = const {},
    this.responseHeaders = const {},
    this.responseCount = 0,
    this.isCancelled = false,
  });

  /// Whether the operation is still running.
  bool get inFlight => completedAt == null;

  /// The request as the JSON body a GraphQL server accepts.
  String get requestJson =>
      const JsonEncoder.withIndent('  ', _asText).convert({
        'operationName': operationName,
        'query': query ?? '',
        'variables': variables,
      });

  static Object? _asText(Object? value) => value.toString();

  DevtoolsGraphqlEntry copyWith({
    DateTime? completedAt,
    bool? hasError,
    String? errorMessage,
    String? errorCode,
    String? responseBody,
    Duration? duration,
    int? statusCode,
    Map<String, dynamic>? responseHeaders,
    int? responseCount,
    bool? isCancelled,
  }) {
    return DevtoolsGraphqlEntry(
      id: id,
      startedAt: startedAt,
      completedAt: completedAt ?? this.completedAt,
      operationType: operationType,
      operationName: operationName,
      query: query,
      variables: variables,
      hasError: hasError ?? this.hasError,
      errorMessage: errorMessage ?? this.errorMessage,
      errorCode: errorCode ?? this.errorCode,
      responseBody: responseBody ?? this.responseBody,
      duration: duration ?? this.duration,
      statusCode: statusCode ?? this.statusCode,
      requestHeaders: requestHeaders,
      responseHeaders: responseHeaders ?? this.responseHeaders,
      responseCount: responseCount ?? this.responseCount,
      isCancelled: isCancelled ?? this.isCancelled,
    );
  }
}

/// Global controller holding captured GraphQL operations.
class DevtoolsGraphqlController extends ChangeNotifier {
  DevtoolsGraphqlController._();

  static final DevtoolsGraphqlController instance =
      DevtoolsGraphqlController._();

  final List<DevtoolsGraphqlEntry> _entries = [];
  List<DevtoolsGraphqlEntry> get entries => List.unmodifiable(_entries);

  int maxEntries = 250;
  bool paused = false;
  bool _notifyScheduled = false;

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  void setPaused(bool value) {
    paused = value;
    notifyListeners();
  }

  void add(DevtoolsGraphqlEntry entry) {
    if (paused) return;
    _entries.insert(0, entry);
    if (_entries.length > maxEntries) {
      _entries.removeRange(maxEntries, _entries.length);
    }
    _scheduleNotify();
  }

  void update(String id, DevtoolsGraphqlEntry entry) {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _entries[idx] = entry;
    _scheduleNotify();
  }

  /// Widgets may start a request while building, when notifying is illegal, so
  /// captures notify in a microtask.
  void _scheduleNotify() {
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    scheduleMicrotask(() {
      _notifyScheduled = false;
      notifyListeners();
    });
  }
}

/// A [Link] wrapper that captures GraphQL operations for the inspector.
///
/// Insert it just before the terminating (HTTP/WS) link, so it also sees the
/// headers added by earlier links:
/// ```dart
/// final link = Link.from([
///   authLink,
///   DevtoolsGraphqlLink(enabled: appEnv.isDev),
///   HttpLink('https://your-api/graphql'),
/// ]);
/// ```
///
/// Passwords, tokens and other sensitive values are redacted before they are
/// stored. Responses and errors are passed through untouched.
class DevtoolsGraphqlLink extends Link {
  DevtoolsGraphqlLink({
    DevtoolsGraphqlController? controller,
    this.enabled = true,
    this.maxBodyChars = 25000,
    this.sensitiveKeys = const {},
    this.logToLoggerTab = true,
  }) : controller = controller ?? DevtoolsGraphqlController.instance;

  final DevtoolsGraphqlController controller;
  final bool enabled;
  final int maxBodyChars;

  /// Extra, case-insensitive field names to redact.
  final Set<String> sensitiveKeys;

  /// Whether to add a one-line summary of each result to the Logger tab.
  final bool logToLoggerTab;

  int _counter = 0;

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    final incoming = forward ?? const PassthroughLink().request;
    if (!enabled) return incoming(request);

    final now = DateTime.now();
    final operation = request.operation;
    final type = _operationType(operation);
    final isSubscription = type == OperationType.subscription;

    var entry = DevtoolsGraphqlEntry(
      id: 'gql_${now.microsecondsSinceEpoch}_${_counter++}',
      startedAt: now,
      operationType: switch (type) {
        OperationType.query => 'Query',
        OperationType.mutation => 'Mutation',
        OperationType.subscription => 'Subscription',
        null => 'Operation',
      },
      operationName: _operationName(operation),
      query: _truncate(printNode(operation.document)),
      variables: _redactMap(request.variables),
      requestHeaders: _redactMap(
        request.context.entry<HttpLinkHeaders>()?.headers,
      ),
    );
    controller.add(entry);

    final stopwatch = Stopwatch()..start();

    void record(DevtoolsGraphqlEntry next) {
      entry = next;
      controller.update(next.id, next);
    }

    void onResult({
      List<GraphQLError> errors = const [],
      String? errorMessage,
      String? responseBody,
      HttpLinkResponseContext? http,
      int? statusCode,
    }) {
      // Built from scratch, not with copyWith: a subscription's good event must
      // clear the error of the previous one.
      record(
        DevtoolsGraphqlEntry(
          id: entry.id,
          startedAt: entry.startedAt,
          completedAt: isSubscription ? null : DateTime.now(),
          operationType: entry.operationType,
          operationName: entry.operationName,
          query: entry.query,
          variables: entry.variables,
          requestHeaders: entry.requestHeaders,
          hasError: errorMessage != null,
          errorMessage: errorMessage,
          errorCode: errors.firstOrNull?.extensions?['code']?.toString(),
          responseBody: responseBody,
          responseHeaders: _redactMap(http?.headers),
          statusCode: http?.statusCode ?? statusCode,
          responseCount: entry.responseCount + 1,
          duration: stopwatch.elapsed,
        ),
      );
      _logSummary(entry);
    }

    void onEnd() {
      if (!entry.inFlight) return;
      record(
        entry.copyWith(
          completedAt: DateTime.now(),
          isCancelled: entry.responseCount == 0,
        ),
      );
    }

    return incoming(request)
        .doOnData((response) {
          final errors = response.errors ?? const [];
          onResult(
            errors: errors,
            errorMessage: errors.isEmpty
                ? null
                : errors.map((e) => e.message).join('\n'),
            responseBody: _responseToJson(response),
            http: response.context.entry<HttpLinkResponseContext>(),
          );
        })
        .doOnError((error, _) {
          final server = error is ServerException ? error : null;
          final parsed = server?.parsedResponse;
          onResult(
            errors: parsed?.errors ?? const [],
            errorMessage: describeLinkError(error),
            responseBody: parsed == null ? null : _responseToJson(parsed),
            statusCode: server?.statusCode,
          );
        })
        .doOnDone(onEnd)
        .doOnCancel(onEnd);
  }

  void _logSummary(DevtoolsGraphqlEntry entry) {
    if (!logToLoggerTab) return;
    final summary =
        '${entry.operationType} ${entry.operationName} '
        '(${entry.duration?.inMilliseconds}ms)';
    if (entry.hasError) {
      DevtoolsLogger.instance.e(
        summary,
        tag: 'GraphQL',
        error: entry.errorMessage,
      );
    } else {
      DevtoolsLogger.instance.d(summary, tag: 'GraphQL');
    }
  }

  Map<String, dynamic> _redactMap(Map<String, dynamic>? value) =>
      redactSensitive(value ?? const {}, extraKeys: sensitiveKeys)!
          as Map<String, dynamic>;

  String? _responseToJson(Response response) {
    final errors = response.errors ?? const [];
    if (response.data == null && errors.isEmpty) return null;
    return _truncate(
      JsonEncoder.withIndent('  ', (value) => value.toString()).convert({
        'data': redactSensitive(response.data, extraKeys: sensitiveKeys),
        if (errors.isNotEmpty) 'errors': graphQLErrorsToJson(errors),
      }),
    );
  }

  String _truncate(String value) => value.length <= maxBodyChars
      ? value
      : '${value.substring(0, maxBodyChars)}\n… (truncated)';

  static Iterable<OperationDefinitionNode> _definitions(Operation operation) =>
      operation.document.definitions.whereType<OperationDefinitionNode>().where(
        (d) =>
            operation.operationName == null ||
            d.name?.value == operation.operationName,
      );

  static OperationType? _operationType(Operation operation) =>
      _definitions(operation).firstOrNull?.type;

  static String _operationName(Operation operation) =>
      operation.operationName ??
      _definitions(operation).firstOrNull?.name?.value ??
      'Anonymous';
}

/// Internal passthrough used when no forward link is supplied.
class PassthroughLink extends Link {
  const PassthroughLink();

  @override
  Stream<Response> request(Request request, [NextLink? forward]) {
    if (forward != null) return forward(request);
    return Stream.value(
      const Response(
        errors: [GraphQLError(message: 'No terminating link provided')],
        response: <String, dynamic>{},
      ),
    );
  }
}
