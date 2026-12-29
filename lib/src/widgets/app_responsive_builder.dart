import 'package:material_ui/material_ui.dart';

/// Breakpoint-driven responsive layout builder (`mobile` < 600, `tablet` >= 600,
/// `desktop` >= 1024).
class AppResponsiveBuilder extends StatelessWidget {
  /// Creates an [AppResponsiveBuilder].
  const AppResponsiveBuilder({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1024 && desktop != null) return desktop!;
    if (width >= 600 && tablet != null) return tablet!;
    return mobile;
  }
}
