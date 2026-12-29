import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('string lists survive being reloaded from disk', () async {
    SharedPreferences.setMockInitialValues({
      'tags': <Object?>['a', 'b'],
    });
    await BasePrefs.init();
    expect(BasePrefs.getOrSet<List<String>>('tags', null, []), ['a', 'b']);
    expect(BasePrefs.getKeyType('tags'), 'List<String>');
    expect(BasePrefs.getAllocatedSize(), 2);
  });
}
