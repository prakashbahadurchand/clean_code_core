import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_user_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';
import 'package:clean_code_core_example/features/auth/domain/usecases/logout_usecase.dart';
import 'package:clean_code_core_example/features/auth/presentation/blocs/auth_state.dart';

@lazySingleton
class AuthCubit extends BaseCubit<AuthState> {
  final AuthRepository _repository;
  final LogoutUseCase _logoutUseCase;

  AuthCubit(this._repository, this._logoutUseCase) : super(const AuthInitial());

  @postConstruct
  void init() {
    checkAuthStatus();
  }

  void checkAuthStatus() {
    if (_repository.isAuthenticated) {
      final user = _repository.currentUser;
      if (user != null) {
        safeEmit(Authenticated(user));
        return;
      }
    }
    safeEmit(const Unauthenticated());
  }

  void setAuthenticatedUser(AuthUserModel user) {
    safeEmit(Authenticated(user));
  }

  Future<void> logout() async {
    safeEmit(const AuthLoading());
    await _logoutUseCase(const NoParams());
    safeEmit(const Unauthenticated());
    emitEffect(const ShowToastEffect('Logged out successfully.'));
  }
}
