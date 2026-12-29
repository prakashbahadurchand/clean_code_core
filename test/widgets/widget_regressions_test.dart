import 'dart:async';

import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:material_ui/material_ui.dart';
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

  testWidgets('the loading overlay blocks back until hidden', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: LoadingOverlay.navigatorKey,
        home: const Text('home'),
      ),
    );
    final navigator = LoadingOverlay.navigatorKey.currentState!;
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Text('details')),
      ),
    );
    await tester.pumpAndSettle();

    // Without the endless spinner, so that a pop would run to its end.
    LoadingOverlay.show(widget: const SizedBox());
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('details'), findsOneWidget);

    LoadingOverlay.hide();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);

    // The route may be gone before the overlay is hidden.
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const Text('details')),
      ),
    );
    await tester.pumpAndSettle();
    LoadingOverlay.show();
    navigator.pop();
    await tester.pump(const Duration(seconds: 1));
    LoadingOverlay.hide();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a desktop toast can be swiped away to the right', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: Toast.scaffoldMessengerKey,
        home: const Scaffold(),
      ),
    );
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pump();
    Toast.info('Saved');
    await tester.pumpAndSettle();
    await tester.drag(find.text('Saved'), const Offset(900, 0));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('ReactiveSwitch shows its error', (tester) async {
    await tester.pumpWidget(
      _app(
        ReactiveSwitch(
          field: Field<bool>(
            value: false,
            isDirty: true,
            validators: [
              (value, [_]) => value == true ? null : 'Accept the terms',
            ],
          ),
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Accept the terms'), findsOneWidget);
  });

  testWidgets('a long list scrolls inside the bottom sheet', (tester) async {
    Future<void> open(WidgetBuilder builder) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showAppBottomSheet<void>(context, builder: builder),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('row 0'), findsOneWidget);
      Navigator.of(tester.element(find.text('row 0'))).pop();
      await tester.pumpAndSettle();
    }

    Widget list() => ListView.builder(
      itemCount: 100,
      itemBuilder: (_, i) => ListTile(title: Text('row $i')),
    );
    await open((_) => list());
    await open((_) => Expanded(child: list()));
  });
}
