import 'package:material_ui/material_ui.dart';

/// A 4-sided rounded [InputBorder] that reports [isOutline] as `false` so
/// Flutter's [InputDecorator] animates the floating label **inside** the box
/// (IFTA: In-Field Top-Aligned) instead of cutting a notch in the top border.
class IftaBoxInputBorder extends OutlineInputBorder {
  /// Creates an [IftaBoxInputBorder].
  const IftaBoxInputBorder({
    super.borderSide = const BorderSide(),
    super.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  @override
  bool get isOutline => false;

  @override
  IftaBoxInputBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) {
    return IftaBoxInputBorder(
      borderSide: borderSide ?? this.borderSide,
      borderRadius: borderRadius ?? this.borderRadius,
    );
  }

  @override
  IftaBoxInputBorder scale(double t) {
    return IftaBoxInputBorder(
      borderSide: borderSide.scale(t),
      borderRadius: borderRadius * t,
    );
  }
}
