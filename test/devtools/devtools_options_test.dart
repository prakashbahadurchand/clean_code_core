import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('options registered after load get their saved value', () async {
    SharedPreferences.setMockInitialValues({'devtools_option_flag': true});
    final store = DevtoolsCustomOptionsStore.instance;
    addTearDown(store.clear);
    await store.load();
    store.register(const DevtoolsCustomOption(key: 'flag', label: 'Flag'));
    expect(store.valueOf('flag'), isTrue);
  });
}
