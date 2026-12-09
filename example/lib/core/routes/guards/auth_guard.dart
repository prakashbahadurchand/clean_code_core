import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/core/di/injection.dart';
import 'package:clean_code_core_example/core/routes/app_router.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

/// Example authentication route guard demonstrating [CleanCodeRouteGuard].
class ExampleAuthGuard extends CleanCodeRouteGuard {
  final bool isAuthenticated;

  const ExampleAuthGuard({this.isAuthenticated = true});

  @override
  Future<bool> canNavigate(NavigationResolver resolver) async {
    // In production apps, inspect auth state or session token from repository/storage
    if (!isAuthenticated) return false;

    // Check DI if configured
    try {
      final authRepo = getIt<AuthRepository>();
      return authRepo.isAuthenticated;
    } catch (_) {
      return true;
    }
  }

  @override
  void onUnauthorized(NavigationResolver resolver, StackRouter router) {
    // Redirect unauthorized users to Login screen
    resolver.redirectUntil(const LoginRoute());
  }
}
