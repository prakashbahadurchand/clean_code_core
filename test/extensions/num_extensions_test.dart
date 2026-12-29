import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NumLayoutX & NumPairLayoutX', () {
    test(
      'creates SizedBox, EdgeInsets, BorderRadius, and Duration helpers',
      () {
        expect(16.height.height, 16);
        expect(24.width.width, 24);
        expect(12.size.width, 12);
        expect(12.size.height, 12);
        expect(8.padAll, const EdgeInsets.all(8));
        expect(
          (16, 8).padSymmetric,
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        );
        expect((10, 20).box.width, 10);
        expect(12.borderRadius, BorderRadius.circular(12));
        expect(300.ms, const Duration(milliseconds: 300));
        expect(5.seconds, const Duration(seconds: 5));
        expect(2.minutes, const Duration(minutes: 2));
      },
    );

    test('compact formats thousands, millions, and billions', () {
      expect(999.compact, '999');
      expect(1250.compact, '1.3K');
      expect(3400000.compact, '3.4M');
      expect(2500000000.compact, '2.5B');
      expect((-1500).compact, '-1.5K');
      expect(999.99.compact, '999.99');
      expect(999949.compact, '999.9K');
      expect(999950.compact, '1.0M');
      expect(999999999.compact, '1.0B');
    });
  });
}
