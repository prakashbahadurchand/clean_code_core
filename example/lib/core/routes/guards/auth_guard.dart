import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/core/di/injection.dart';
import 'package:clean_code_core_example/core/routes/app_router.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

/// Example authentication route guard demonstrating [CleanCodeRouteGuard].
class ExampleAuthGuard extends CleanCodeRouteGuard {
  const ExampleAuthGuard();

  @override
  Future<bool> canNavigate(NavigationResolver resolver) async =>
      getIt<AuthRepository>().isAuthenticated;

  @override
  void onUnauthorized(NavigationResolver resolver, StackRouter router) {
    // Redirect unauthorized users to Login screen
    resolver.redirectUntil(const LoginRoute());
  }
}
