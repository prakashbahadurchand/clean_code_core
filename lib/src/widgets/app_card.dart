import 'package:material_ui/material_ui.dart';

import '../theme/app_sizes.dart';

/// Material 3 card with consistent padding and optional tap ripple.
class AppCard extends StatelessWidget {
  /// Creates an [AppCard].
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSizes.md),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    // The ink has to be inside the card, or its surface hides the ripple.
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: onTap == null ? null : Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
