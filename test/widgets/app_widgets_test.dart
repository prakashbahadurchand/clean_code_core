import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  group('Reusable App* Widgets', () {
    testWidgets('AppButton renders label, icon, and loading state', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              AppButton(
                label: 'Save',
                icon: Icons.save,
                onPressed: () => tapped = true,
              ),
              const AppButton(
                label: 'Loading',
                isLoading: true,
                onPressed: null,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Save'), findsOneWidget);
      expect(find.byIcon(Icons.save), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.text('Save'));
      expect(tapped, isTrue);
    });

    testWidgets('AppCard, AppAvatar, AppKeyValueRow, AppSectionHeader render', (
      tester,
    ) async {
      var cardTapped = false;
      var actionTapped = false;
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              AppSectionHeader(
                title: 'Account',
                actionLabel: 'Edit',
                onAction: () => actionTapped = true,
              ),
              AppCard(
                onTap: () => cardTapped = true,
                child: const Column(
                  children: [
                    AppAvatar(initials: 'prakash', showOnlineBadge: true),
                    AppKeyValueRow(label: 'Role', value: 'Admin'),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Account'), findsOneWidget);
      expect(find.text('P'), findsOneWidget);
      expect(find.text('Role'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      expect(actionTapped, isTrue);

      await tester.tap(find.text('Admin'));
      expect(cardTapped, isTrue);
    });

    testWidgets('AppEmptyState & AppErrorView render and trigger callbacks', (
      tester,
    ) async {
      var retried = false;
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              const AppEmptyState(
                icon: Icons.inbox,
                title: 'Empty',
                subtitle: 'Nothing here',
              ),
              AppErrorView(
                message: 'Failed to load',
                onRetry: () => retried = true,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Empty'), findsOneWidget);
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    });

    testWidgets('showAppConfirmDialog returns true on confirm', (tester) async {
      bool? confirmed;
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                confirmed = await showAppConfirmDialog(
                  context,
                  title: 'Delete?',
                  message: 'Are you sure?',
                  isDestructive: true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Delete?'), findsOneWidget);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
    });
  });
}
