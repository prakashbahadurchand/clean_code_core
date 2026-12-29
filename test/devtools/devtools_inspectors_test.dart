import 'package:clean_code_core/devtools.dart';
import 'package:clean_code_core/src/loggers/loggers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final graphql = DevtoolsGraphqlController.instance;

  DevtoolsGraphqlEntry entry(
    String id, {
    String type = 'Query',
    bool hasError = false,
    bool done = true,
  }) => DevtoolsGraphqlEntry(
    id: id,
    startedAt: DateTime(2026),
    completedAt: done ? DateTime(2026) : null,
    operationType: type,
    operationName: 'Op$id',
    query: 'query Op$id(\$id: ID!) { user(id: \$id) @live { name } }',
    variables: const {'id': 1},
    hasError: hasError,
    errorMessage: hasError ? 'Boom' : null,
    responseBody: '{"name": "Ada"}',
    duration: done ? const Duration(milliseconds: 120) : null,
    responseCount: done ? 1 : 0,
  );

  Future<void> pump(WidgetTester tester, Widget child, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  setUp(graphql.clear);

  const narrow = Size(360, 700);
  const wide = Size(1000, 700);

  testWidgets('GraphQL inspector filters operations', (tester) async {
    await pump(tester, const DevtoolsGraphqlInspectorTabView(), narrow);
    expect(find.text('No GraphQL operations yet'), findsOneWidget);

    graphql
      ..add(entry('A'))
      ..add(entry('B', type: 'Mutation', hasError: true));
    await tester.pumpAndSettle();
    expect(find.text('OpA'), findsOneWidget);
    expect(find.text('2 operations · 1 failed · avg 120 ms'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Errors'));
    await tester.pumpAndSettle();
    expect(find.text('OpA'), findsNothing);
    expect(find.text('OpB'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nothing');
    await tester.pumpAndSettle();
    expect(find.text('No operations match the filters'), findsOneWidget);
  });

  testWidgets('details sheet follows a pending operation', (tester) async {
    await pump(tester, const DevtoolsGraphqlInspectorTabView(), narrow);
    final pending = entry('A', done: false).copyWith(responseBody: '');
    graphql.add(pending);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OpA'));
    await tester.pumpAndSettle();
    expect(find.text('Pending…'), findsWidgets);

    graphql.update('A', entry('A'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ada', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide layout shows details beside the list', (tester) async {
    await pump(tester, const DevtoolsGraphqlInspectorTabView(), wide);
    graphql.add(entry('A', hasError: true));
    await tester.pumpAndSettle();
    expect(find.text('Select an operation'), findsOneWidget);

    await tester.tap(find.text('OpA'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Boom'), findsWidgets);

    await tester.tap(find.text('Request'));
    await tester.pumpAndSettle();
    expect(find.text('Document'), findsOneWidget);
    expect(find.text('Variables'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a request started during build is safe', (tester) async {
    await pump(
      tester,
      Column(
        children: [
          const Expanded(child: DevtoolsGraphqlInspectorTabView()),
          Builder(
            builder: (_) {
              if (graphql.entries.isEmpty) graphql.add(entry('A'));
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      narrow,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('OpA'), findsOneWidget);
  });

  testWidgets('copied cURL is quoted for the shell', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    final network = DevtoolsNetworkInspectorController.instance;
    addTearDown(network.clear);
    network.add(
      DevtoolsNetEntry(
        id: '1',
        startedAt: DateTime(2026),
        method: 'post',
        baseUrl: '',
        path: '/x',
        uri: Uri.parse('https://x.dev/x?a=1&b=2'),
        queryParameters: const {},
        requestHeaders: const {'X-Name': "O'Neil"},
        requestContentType: null,
        requestBody: 'say "hi"',
        requestExtra: const {},
      ),
    );
    await pump(
      tester,
      const DevtoolsRetrofitNetworkingInspectorTabView(),
      wide,
    );
    await tester.tap(find.byTooltip('Copy cURL (latest)'));
    await tester.pump();
    expect(
      copied,
      r"curl -X POST 'https://x.dev/x?a=1&b=2'"
      r" -H 'X-Name: O'\''Neil' --data 'say "
      '"hi"\'',
    );
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  test('hookFlutterLogger mirrors logs into the Logger tab', () {
    final logger = DevtoolsLogger.instance..clear();
    addTearDown(() => FlutterLogger.onLog = null);
    logger.hookFlutterLogger();
    logWarn('careful', tag: 'T');
    final logged = logger.entries.value.single;
    expect(logged.level, DevtoolsLogLevel.warn);
    expect(logged.message, 'careful');
    expect(logged.tag, 'T');
  });
}
