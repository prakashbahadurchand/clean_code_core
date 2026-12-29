// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:clean_code_core/clean_code_core.dart' as _i44;
import 'package:dio/dio.dart' as _i361;
import 'package:flutter_prakash_ads/flutter_prakash_ads.dart' as _i499;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart'
    as _i161;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../config/config.dart' as _i658;
import '../../config/env/app_env.dart' as _i1056;
import '../../config/env/env_dev.dart' as _i25;
import '../../config/env/env_prod.dart' as _i719;
import '../../features/auth/data/datasources/auth_local_data_source.dart'
    as _i852;
import '../../features/auth/data/datasources/auth_remote_data_source.dart'
    as _i107;
import '../../features/auth/data/repositories/auth_repository_impl.dart'
    as _i153;
import '../../features/auth/domain/repositories/auth_repository.dart' as _i787;
import '../../features/auth/domain/usecases/change_password_usecase.dart'
    as _i788;
import '../../features/auth/domain/usecases/forgot_password_usecase.dart'
    as _i560;
import '../../features/auth/domain/usecases/login_usecase.dart' as _i188;
import '../../features/auth/domain/usecases/logout_usecase.dart' as _i48;
import '../../features/auth/domain/usecases/register_usecase.dart' as _i941;
import '../../features/auth/domain/usecases/reset_password_usecase.dart'
    as _i474;
import '../../features/auth/domain/usecases/verify_email_usecase.dart' as _i30;
import '../../features/auth/presentation/blocs/auth_cubit.dart' as _i67;
import '../../features/auth/presentation/blocs/change_password/change_password_cubit.dart'
    as _i65;
import '../../features/auth/presentation/blocs/email_verification/email_verification_cubit.dart'
    as _i301;
import '../../features/auth/presentation/blocs/forgot_password/forgot_password_cubit.dart'
    as _i257;
import '../../features/auth/presentation/blocs/login/login_cubit.dart' as _i389;
import '../../features/auth/presentation/blocs/register/register_cubit.dart'
    as _i459;
import '../../features/auth/presentation/blocs/reset_password/reset_password_cubit.dart'
    as _i700;
import '../../features/common/data/datasources/common_local_data_source.dart'
    as _i137;
import '../../features/common/data/repositories/common_repository.dart'
    as _i168;
import '../../features/common/presentation/blocs/feedback_cubit.dart' as _i521;
import '../../features/common/presentation/blocs/legal_cubit.dart' as _i627;
import '../../features/dashboard/data/datasources/dashboard_local_data_source.dart'
    as _i838;
import '../../features/dashboard/data/datasources/dashboard_remote_data_source.dart'
    as _i258;
import '../../features/dashboard/data/repositories/dashboard_repository_impl.dart'
    as _i509;
import '../../features/dashboard/domain/repositories/dashboard_repository.dart'
    as _i665;
import '../../features/dashboard/domain/usecases/dashboard_usecases.dart'
    as _i527;
import '../../features/dashboard/presentation/blocs/dashboard_cubit.dart'
    as _i726;
import '../../features/dashboard/presentation/blocs/sample_fetch_cubit.dart'
    as _i402;
import '../../features/dashboard/presentation/blocs/sample_form_cubit.dart'
    as _i702;
import '../../features/dashboard/presentation/blocs/sample_paging_cubit.dart'
    as _i403;
import '../../features/dashboard/presentation/blocs/sample_search_bloc.dart'
    as _i617;
import '../../features/onboarding/data/datasources/onboarding_local_data_source.dart'
    as _i870;
import '../../features/onboarding/data/repositories/onboarding_repository_impl.dart'
    as _i452;
import '../../features/onboarding/domain/repositories/onboarding_repository.dart'
    as _i430;
import '../../features/onboarding/domain/usecases/complete_onboarding_usecase.dart'
    as _i360;
import '../../features/onboarding/domain/usecases/get_onboarding_slides_usecase.dart'
    as _i85;
import '../../features/onboarding/presentation/blocs/onboarding_cubit.dart'
    as _i610;
import '../../features/settings/data/datasources/settings_local_data_source.dart'
    as _i599;
import '../../features/settings/data/repositories/settings_repository_impl.dart'
    as _i955;
import '../../features/settings/domain/repositories/settings_repository.dart'
    as _i674;
import '../../features/settings/domain/usecases/settings_usecases.dart'
    as _i279;
import '../../features/settings/presentation/blocs/settings_cubit.dart'
    as _i573;
import '../../features/splash/data/datasources/splash_local_data_source.dart'
    as _i240;
import '../../features/splash/data/repositories/splash_repository.dart'
    as _i120;
import '../../features/splash/presentation/blocs/splash_cubit.dart' as _i856;
import '../ads/cubit/ads_cubit.dart' as _i169;
import '../routes/app_router.dart' as _i629;
import 'register_module.dart' as _i291;

const String _dev = 'dev';
const String _prod = 'prod';

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.sharedPreferences,
      preResolve: true,
    );
    gh.factory<_i617.SampleSearchBloc>(() => _i617.SampleSearchBloc());
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.flutterSecureStorage,
    );
    gh.lazySingleton<_i161.InternetConnection>(
      () => registerModule.provideInternetConnection(),
    );
    gh.lazySingleton<_i44.NetworkInfo>(
      () => registerModule.provideNetworkInfo(),
    );
    gh.lazySingleton<_i499.AdsService>(
      () => registerModule.provideAdsService(),
    );
    gh.lazySingleton<_i499.AppOpenAdManager>(
      () => registerModule.provideAppOpenAdManager(),
    );
    gh.lazySingleton<_i44.SecureStorage>(
      () => registerModule.provideCleanCodeSecureStorage(),
    );
    gh.lazySingleton<_i44.PermissionService>(
      () => registerModule.permissionService(),
    );
    gh.lazySingleton<_i44.FilePickerService>(
      () => registerModule.filePickerService(),
    );
    gh.lazySingleton<_i44.LocalNotificationService>(
      () => registerModule.localNotificationService(),
    );
    gh.lazySingleton<_i629.AppRouter>(() => _i629.AppRouter());
    gh.lazySingleton<_i107.AuthRemoteDataSource>(
      () => const _i107.AuthRemoteDataSource(),
    );
    gh.lazySingleton<_i137.CommonLocalDataSource>(
      () => const _i137.CommonLocalDataSource(),
    );
    gh.lazySingleton<_i838.DashboardLocalDataSource>(
      () => const _i838.DashboardLocalDataSource(),
    );
    gh.lazySingleton<_i258.DashboardRemoteDataSource>(
      () => _i258.DashboardRemoteDataSource(),
    );
    gh.lazySingleton<_i665.DashboardRepository>(
      () => _i509.DashboardRepositoryImpl(
        gh<_i838.DashboardLocalDataSource>(),
        gh<_i258.DashboardRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i44.ImagePickerService>(
      () => registerModule.imagePickerService(gh<_i44.PermissionService>()),
    );
    gh.lazySingleton<_i1056.AppEnv>(() => _i25.DevEnv(), registerFor: {_dev});
    gh.lazySingleton<_i168.CommonRepository>(
      () => _i168.CommonRepository(gh<_i137.CommonLocalDataSource>()),
    );
    gh.factory<_i521.FeedbackCubit>(
      () => _i521.FeedbackCubit(gh<_i168.CommonRepository>()),
    );
    gh.factory<_i627.LegalCubit>(
      () => _i627.LegalCubit(gh<_i168.CommonRepository>()),
    );
    gh.lazySingleton<_i870.OnboardingLocalDataSource>(
      () => _i870.OnboardingLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i599.SettingsLocalDataSource>(
      () => _i599.SettingsLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i1056.AppEnv>(
      () => _i719.ProdEnv(),
      registerFor: {_prod},
    );
    gh.lazySingleton<_i44.AuthInterceptor>(
      () => registerModule.authInterceptor(gh<_i44.SecureStorage>()),
    );
    gh.lazySingleton<_i44.AccountSwitcherService>(
      () => registerModule.accountSwitcherService(gh<_i44.SecureStorage>()),
    );
    gh.lazySingleton<_i169.AdsCubit>(
      () => _i169.AdsCubit(adsService: gh<_i499.AdsService>()),
    );
    gh.factory<_i527.FetchDashboardFeaturesUseCase>(
      () =>
          _i527.FetchDashboardFeaturesUseCase(gh<_i665.DashboardRepository>()),
    );
    gh.factory<_i527.FetchUsersPageUseCase>(
      () => _i527.FetchUsersPageUseCase(gh<_i665.DashboardRepository>()),
    );
    gh.factory<_i527.SubmitSampleFormUseCase>(
      () => _i527.SubmitSampleFormUseCase(gh<_i665.DashboardRepository>()),
    );
    gh.factory<_i527.ClearDashboardCacheUseCase>(
      () => _i527.ClearDashboardCacheUseCase(gh<_i665.DashboardRepository>()),
    );
    gh.factory<_i402.SampleFetchCubit>(
      () => _i402.SampleFetchCubit(gh<_i665.DashboardRepository>())..init(),
    );
    gh.factory<_i702.SampleFormCubit>(
      () => _i702.SampleFormCubit(gh<_i665.DashboardRepository>()),
    );
    gh.factory<_i403.SamplePagingCubit>(
      () => _i403.SamplePagingCubit(gh<_i665.DashboardRepository>()),
    );
    gh.lazySingleton<_i852.AuthLocalDataSource>(
      () => _i852.AuthLocalDataSource(
        gh<_i460.SharedPreferences>(),
        gh<_i44.SecureStorage>(),
      ),
    );
    gh.lazySingleton<_i44.ThemeCubit>(
      () => registerModule.themeCubit(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i44.LocaleCubit>(
      () => registerModule.localeCubit(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i787.AuthRepository>(
      () => _i153.AuthRepositoryImpl(
        gh<_i852.AuthLocalDataSource>(),
        gh<_i107.AuthRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.dio(gh<_i658.AppEnv>(), gh<_i44.AuthInterceptor>()),
    );
    gh.lazySingleton<_i674.SettingsRepository>(
      () => _i955.SettingsRepositoryImpl(gh<_i599.SettingsLocalDataSource>()),
    );
    gh.lazySingleton<_i44.DioClient>(
      () => registerModule.dioClient(gh<_i361.Dio>()),
    );
    gh.lazySingleton<_i240.SplashLocalDataSource>(
      () => _i240.SplashLocalDataSource(
        gh<_i460.SharedPreferences>(),
        gh<_i852.AuthLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i430.OnboardingRepository>(
      () =>
          _i452.OnboardingRepositoryImpl(gh<_i870.OnboardingLocalDataSource>()),
    );
    gh.factory<_i726.DashboardCubit>(
      () => _i726.DashboardCubit(
        gh<_i665.DashboardRepository>(),
        gh<_i674.SettingsRepository>(),
      )..init(),
    );
    gh.factory<_i279.GetPreferencesUseCase>(
      () => _i279.GetPreferencesUseCase(gh<_i674.SettingsRepository>()),
    );
    gh.factory<_i279.SetBiometricsUseCase>(
      () => _i279.SetBiometricsUseCase(gh<_i674.SettingsRepository>()),
    );
    gh.factory<_i279.SetNotificationsUseCase>(
      () => _i279.SetNotificationsUseCase(gh<_i674.SettingsRepository>()),
    );
    gh.factory<_i279.SetAnalyticsUseCase>(
      () => _i279.SetAnalyticsUseCase(gh<_i674.SettingsRepository>()),
    );
    gh.factory<_i279.SetCrashlyticsUseCase>(
      () => _i279.SetCrashlyticsUseCase(gh<_i674.SettingsRepository>()),
    );
    gh.factory<_i573.SettingsCubit>(
      () => _i573.SettingsCubit(gh<_i674.SettingsRepository>())..init(),
    );
    gh.factory<_i788.ChangePasswordUseCase>(
      () => _i788.ChangePasswordUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i560.ForgotPasswordUseCase>(
      () => _i560.ForgotPasswordUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i188.LoginUseCase>(
      () => _i188.LoginUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i48.LogoutUseCase>(
      () => _i48.LogoutUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i941.RegisterUseCase>(
      () => _i941.RegisterUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i474.ResetPasswordUseCase>(
      () => _i474.ResetPasswordUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i30.VerifyEmailUseCase>(
      () => _i30.VerifyEmailUseCase(gh<_i787.AuthRepository>()),
    );
    gh.lazySingleton<_i67.AuthCubit>(
      () =>
          _i67.AuthCubit(gh<_i787.AuthRepository>(), gh<_i48.LogoutUseCase>())
            ..init(),
    );
    gh.lazySingleton<_i120.SplashRepository>(
      () => _i120.SplashRepository(gh<_i240.SplashLocalDataSource>()),
    );
    gh.factory<_i301.EmailVerificationCubit>(
      () => _i301.EmailVerificationCubit(
        gh<_i30.VerifyEmailUseCase>(),
        gh<_i560.ForgotPasswordUseCase>(),
      ),
    );
    gh.factory<_i389.LoginCubit>(
      () => _i389.LoginCubit(gh<_i188.LoginUseCase>()),
    );
    gh.factory<_i257.ForgotPasswordCubit>(
      () => _i257.ForgotPasswordCubit(gh<_i560.ForgotPasswordUseCase>()),
    );
    gh.factory<_i360.CompleteOnboardingUseCase>(
      () => _i360.CompleteOnboardingUseCase(gh<_i430.OnboardingRepository>()),
    );
    gh.factory<_i85.GetOnboardingSlidesUseCase>(
      () => _i85.GetOnboardingSlidesUseCase(gh<_i430.OnboardingRepository>()),
    );
    gh.factory<_i459.RegisterCubit>(
      () => _i459.RegisterCubit(gh<_i941.RegisterUseCase>()),
    );
    gh.factory<_i65.ChangePasswordCubit>(
      () => _i65.ChangePasswordCubit(gh<_i788.ChangePasswordUseCase>()),
    );
    gh.factory<_i700.ResetPasswordCubit>(
      () => _i700.ResetPasswordCubit(gh<_i474.ResetPasswordUseCase>()),
    );
    gh.factory<_i856.SplashCubit>(
      () => _i856.SplashCubit(gh<_i120.SplashRepository>()),
    );
    gh.factory<_i610.OnboardingCubit>(
      () => _i610.OnboardingCubit(
        gh<_i85.GetOnboardingSlidesUseCase>(),
        gh<_i360.CompleteOnboardingUseCase>(),
      )..init(),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
