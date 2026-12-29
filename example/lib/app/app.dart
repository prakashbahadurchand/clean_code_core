import 'package:material_ui/material_ui.dart';
import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/config/config.dart';
import 'package:clean_code_core_example/core/core.dart';
import 'package:clean_code_core_example/features/auth/presentation/blocs/auth_cubit.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _appRouter = getIt<AppRouter>();

  @override
  void initState() {
    super.initState();
    LoadingOverlay.navigatorKey = _appRouter.navigatorKey;
  }

  @override
  Widget build(BuildContext context) {
    final appEnv = getIt<AppEnv>();

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ThemeCubit>()),
        BlocProvider(create: (_) => getIt<LocaleCubit>()),
        BlocProvider(create: (_) => getIt<AdsCubit>()),
        BlocProvider(create: (_) => getIt<AuthCubit>()),
      ],
      child: BlocSelector<ThemeCubit, ThemeMode, ThemeMode>(
        selector: (state) => state,
        builder: (context, themeMode) {
          return BlocSelector<LocaleCubit, Locale, Locale>(
            selector: (state) => state,
            builder: (context, locale) {
              return MaterialApp.router(
                title: appEnv.appName,
                scaffoldMessengerKey: Toast.scaffoldMessengerKey,
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: themeMode,
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                routerConfig: _appRouter.config(),
                builder: (context, child) {
                  // flutter_prakash_ads still uses the Material library of the SDK.
                  // ignore: deprecated_member_use
                  return MaterialUiCompatibilityBridge(
                    child: DevtoolsFloatingDock(
                      enabled: appEnv.isDev,
                      navigatorKey: _appRouter.navigatorKey,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
