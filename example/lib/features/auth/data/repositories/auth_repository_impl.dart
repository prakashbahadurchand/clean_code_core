import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:clean_code_core_example/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_user_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/change_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/forgot_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/login_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/register_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/reset_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/verify_email_request_model.dart';
import 'package:clean_code_core_example/features/auth/domain/repositories/auth_repository.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource _localDataSource;
  final AuthRemoteDataSource _remoteDataSource;

  const AuthRepositoryImpl(this._localDataSource, this._remoteDataSource);

  @override
  bool get isAuthenticated => _localDataSource.hasValidSession();

  @override
  AuthUserModel? get currentUser => _localDataSource.getCachedUser();

  @override
  FutureResult<AuthUserModel> login(LoginRequestModel request) {
    return Result.fromAsync(
      call: () async {
        final result = await _remoteDataSource.login(request);
        await _localDataSource.saveSession(
          token: result.token,
          user: result.user,
        );
        return result.user;
      },
    );
  }

  @override
  FutureResult<AuthUserModel> register(RegisterRequestModel request) {
    return Result.fromAsync(
      call: () async {
        final result = await _remoteDataSource.register(request);
        await _localDataSource.saveSession(
          token: result.token,
          user: result.user,
        );
        return result.user;
      },
    );
  }

  @override
  FutureResult<String> forgotPassword(ForgotPasswordRequestModel request) {
    return Result.fromAsync(
      call: () => _remoteDataSource.forgotPassword(request),
    );
  }

  @override
  FutureResult<bool> verifyEmail(VerifyEmailRequestModel request) {
    return Result.fromAsync(call: () => _remoteDataSource.verifyEmail(request));
  }

  @override
  FutureResult<bool> resetPassword(ResetPasswordRequestModel request) {
    return Result.fromAsync(
      call: () => _remoteDataSource.resetPassword(request),
    );
  }

  @override
  FutureResult<bool> changePassword(ChangePasswordRequestModel request) {
    return Result.fromAsync(
      call: () => _remoteDataSource.changePassword(request),
    );
  }

  @override
  FutureResult<void> logout() {
    return Result.fromAsync(call: () => _localDataSource.clearSession());
  }
}
