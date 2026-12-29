import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

/// Resolves what a tap does: [onTap] wins, otherwise [route] is opened with
/// AutoRoute. Returns `null` when there is nothing to do.
VoidCallback? resolveAdminTap(
  BuildContext context, {
  VoidCallback? onTap,
  PageRouteInfo? route,
}) {
  if (onTap != null) return onTap;
  if (route == null) return null;
  final router = context.router;
  return () => router.navigate(route);
}
