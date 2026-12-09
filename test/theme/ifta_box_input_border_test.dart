import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IftaBoxInputBorder & AppSizes', () {
    test(
      'IftaBoxInputBorder reports isOutline == false and scales cleanly',
      () {
        const border = IftaBoxInputBorder();
        expect(border.isOutline, isFalse);

        final copied = border.copyWith(
          borderRadius: const BorderRadius.all(Radius.circular(16)),
        );
        expect(
          copied.borderRadius,
          const BorderRadius.all(Radius.circular(16)),
        );

        final scaled = border.scale(0.5);
        expect(scaled.borderRadius, const BorderRadius.all(Radius.circular(6)));
      },
    );

    test('AppSizes constants are ordered consistently', () {
      expect(AppSizes.xs < AppSizes.sm, isTrue);
      expect(AppSizes.sm < AppSizes.md, isTrue);
      expect(AppSizes.md < AppSizes.lg, isTrue);
      expect(AppSizes.lg < AppSizes.xl, isTrue);
      expect(AppSizes.xl < AppSizes.xxl, isTrue);
    });
  });
}
