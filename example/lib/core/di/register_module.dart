import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_prakash_ads/flutter_prakash_ads.dart'
    hide NetworkInfo, NetworkInfoImpl;
import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/config/config.dart';
import 'package:clean_code_core_example/core/di/injection.dart';
import 'package:clean_code_core_example/features/auth/presentation/blocs/auth_cubit.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

@module
abstract class RegisterModule {
  @lazySingleton
  Dio dio(AppEnv env, AuthInterceptor authInterceptor) =>
      Dio(
          BaseOptions(
            baseUrl: env.apiBaseUrl,
            connectTimeout: Duration(seconds: env.apiTimeoutSeconds),
            receiveTimeout: Duration(seconds: env.apiTimeoutSeconds),
            headers: {'Accept': 'application/json'},
          ),
        )
        ..interceptors.addAll([
          authInterceptor,
          DevtoolsNetworkInspectorInterceptor(
            controller: DevtoolsNetworkInspectorController.instance,
            enabled: env.isDev,
          ),
        ]);

  @lazySingleton
  DioClient dioClient(Dio dio) => DioClient(dio);

  @lazySingleton
  InternetConnection provideInternetConnection() => InternetConnection();

  @lazySingleton
  NetworkInfo provideNetworkInfo() => NetworkInfoImpl();

  @preResolve
  Future<SharedPreferences> get sharedPreferences =>
      SharedPreferences.getInstance();

  @lazySingleton
  AdsService provideAdsService() => AdsServiceImpl();

  @lazySingleton
  AppOpenAdManager provideAppOpenAdManager() => AppOpenAdManager.instance;

  @lazySingleton
  FlutterSecureStorage get flutterSecureStorage => const FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  @lazySingleton
  SecureStorage provideCleanCodeSecureStorage() =>
      const CleanCodeSecureStorage();

  @lazySingleton
  AuthInterceptor authInterceptor(SecureStorage storage) => AuthInterceptor(
    storage,
    // Resolved on use: the session ends when the server rejects it.
    onUnauthorized: () => getIt<AuthCubit>().logout(),
  );

  @lazySingleton
  AccountSwitcherService accountSwitcherService(SecureStorage storage) =>
      AccountSwitcherService(storage);

  @lazySingleton
  PermissionService permissionService() => const PermissionService();

  @lazySingleton
  ImagePickerService imagePickerService(PermissionService permissions) =>
      ImagePickerService(permissions);

  @lazySingleton
  FilePickerService filePickerService() => const FilePickerService();

  @lazySingleton
  LocalNotificationService localNotificationService() =>
      LocalNotificationService();

  @lazySingleton
  ThemeCubit themeCubit(SharedPreferences prefs) => ThemeCubit(prefs);

  @lazySingleton
  LocaleCubit localeCubit(SharedPreferences prefs) => LocaleCubit(
    prefs,
    defaultLocale: const Locale('en', 'US'),
    supportedLocales: const [
      Locale('en', 'US'), // English
      Locale('hi', 'IN'), // India
      Locale('ne', 'NP'), // Nepali
    ],
  );
}
