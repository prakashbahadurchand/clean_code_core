import 'package:flutter_test/flutter_test.dart';
import 'package:clean_code_core_example/features/splash/data/datasources/splash_local_data_source.dart';
import 'package:clean_code_core_example/features/splash/data/repositories/splash_repository.dart';
import 'package:clean_code_core_example/features/splash/presentation/blocs/splash_cubit.dart';
import 'package:clean_code_core_example/features/splash/presentation/blocs/splash_state.dart';
import 'package:clean_code_core_example/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_token_model.dart';
import 'package:clean_code_core_example/features/auth/data/models/auth_user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'in_memory_secure_storage.dart';

void main() {
  late AuthLocalDataSource authLocalDataSource;
  late SplashLocalDataSource localDataSource;
  late SplashRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    authLocalDataSource = AuthLocalDataSource(prefs, InMemorySecureStorage());
    localDataSource = SplashLocalDataSource(prefs, authLocalDataSource);
    repository = SplashRepository(localDataSource);
  });

  group('SplashCubit', () {
    test('initial state is SplashInitial', () {
      final cubit = SplashCubit(repository);
      expect(cubit.state, isA<SplashInitial>());
      cubit.close();
    });

    test('initialize loads initModel and emits SplashSuccess', () async {
      final cubit = SplashCubit(repository);
      await cubit.initialize();

      expect(cubit.state, isA<SplashSuccess>());
      final state = cubit.state as SplashSuccess;
      expect(state.initModel.isOnboardingCompleted, isFalse);
      expect(state.initModel.isAuthenticated, isFalse);
      cubit.close();
    });

    test('a saved session survives a restart', () async {
      await authLocalDataSource.saveSession(
        token: const AuthTokenModel(accessToken: 'a', refreshToken: 'r'),
        user: AuthUserModel(
          id: '1',
          email: 'a@b.co',
          name: 'A',
          createdAt: DateTime(2026),
        ),
      );
      final cubit = SplashCubit(repository);
      await cubit.initialize();

      final state = cubit.state as SplashSuccess;
      expect(state.initModel.isAuthenticated, isTrue);
      cubit.close();
    });
  });
}
