import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_user_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/change_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/forgot_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/login_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/register_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/reset_password_request_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/verify_email_request_model.dart';

abstract interface class AuthRepository {
  bool get isAuthenticated;

  AuthUserModel? get currentUser;

  FutureResult<AuthUserModel> login(LoginRequestModel request);

  FutureResult<AuthUserModel> register(RegisterRequestModel request);

  FutureResult<String> forgotPassword(ForgotPasswordRequestModel request);

  FutureResult<bool> verifyEmail(VerifyEmailRequestModel request);

  FutureResult<bool> resetPassword(ResetPasswordRequestModel request);

  FutureResult<bool> changePassword(ChangePasswordRequestModel request);

  FutureResult<void> logout();
}
