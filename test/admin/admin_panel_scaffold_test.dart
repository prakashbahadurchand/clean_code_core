import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const _items = [
  AdminNavItem.header(label: 'Main'),
  AdminNavItem(label: 'Secret', icon: Icons.lock, roles: ['admin']),
  AdminNavItem(label: 'Orders', icon: Icons.list),
  AdminNavItem(label: 'Users', icon: Icons.person),
];

void main() {
  Future<List<int>> pump(
    WidgetTester tester, {
    required double width,
    List<String>? roles,
    int selectedIndex = 3,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final selected = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: AdminPanelScaffold(
          selectedIndex: selectedIndex,
          onDestinationSelected: selected.add,
          items: _items,
          currentUserRoles: roles,
          body: Builder(builder: (context) => Text('w ${context.screenWidth}')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return selected;
  }

  testWidgets('role filtering keeps indexes into items', (tester) async {
    final selected = await pump(tester, width: 1600, roles: ['staff']);
    expect(find.text('Secret'), findsNothing);
    await tester.tap(find.text('Orders'));
    expect(selected, [2]);
  });

  testWidgets('a user without roles sees no restricted item', (tester) async {
    await pump(tester, width: 1600, roles: []);
    expect(find.text('Secret'), findsNothing);
    expect(find.text('Orders'), findsOneWidget);
  });

  testWidgets('bottom bar highlights the active item past a header', (
    tester,
  ) async {
    final selected = await pump(tester, width: 400);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 2);
    await tester.tap(find.byIcon(Icons.list));
    expect(selected, [2]);
  });

  testWidgets('a table is as wide as its card, not the screen', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: DataTableCard(child: SizedBox(height: 10, key: Key('t'))),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const Key('t'))).width, lessThan(301));
  });
}
