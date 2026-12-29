import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('prompt dialog survives its exit animation', (tester) async {
    String? result;
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await showAppPromptDialog(context, title: 'Name'),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' Ann ');
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(result, 'Ann');
    expect(tester.takeException(), isNull);
  });

  testWidgets('debug banner keeps right-to-left apps right-to-left', (
    tester,
  ) async {
    late TextDirection direction;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: DebugBanner(
          flavor: AppFlavor.dev,
          child: Builder(
            builder: (context) {
              direction = Directionality.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(direction, TextDirection.rtl);
  });

  testWidgets('avatar falls back to initials when the image fails', (
    tester,
  ) async {
    // Test HTTP clients answer every request with a 400.
    await tester.pumpWidget(
      _app(const AppAvatar(imageUrl: 'https://a.co/x.png', initials: 'Bo')),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('long titles and labels do not overflow', (tester) async {
    final long = 'long ' * 60;
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            AppSectionHeader(title: long, actionLabel: 'All', onAction: () {}),
            AppKeyValueRow(label: long, value: long),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a missing document asset shows the error builder', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        FilePreviewContainer(
          filePath: 'assets/missing.pdf',
          fileType: FileType.pdf,
          sourceType: FileSourceType.asset,
          showAppBar: false,
          errorWidgetBuilder: (_, _) => const Text('broken'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('broken'), findsOneWidget);
  });
}
