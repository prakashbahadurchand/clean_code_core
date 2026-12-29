import 'package:clean_code_core_example/core/di/injection.dart';
import 'package:clean_code_core_example/features/dashboard/data/datasources/dashboard_local_data_source.dart';
import 'package:clean_code_core_example/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:clean_code_core_example/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:clean_code_core_example/features/dashboard/presentation/blocs/sample_fetch_cubit.dart';
import 'package:clean_code_core_example/features/dashboard/presentation/blocs/sample_form_cubit.dart';
import 'package:clean_code_core_example/features/dashboard/presentation/blocs/sample_paging_cubit.dart';
import 'package:clean_code_core_example/features/dashboard/presentation/widgets/dashboard_second_tab_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the form tab opens and validates', (tester) async {
    final repository = DashboardRepositoryImpl(
      const DashboardLocalDataSource(),
      DashboardRemoteDataSource(),
    );
    getIt
      ..registerFactory(() => SampleFetchCubit(repository))
      ..registerFactory(() => SampleFormCubit(repository))
      ..registerFactory(() => SamplePagingCubit(repository));
    addTearDown(getIt.reset);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: DashboardSecondTabView())),
    );
    await tester.tap(find.text('Formz BLoC'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Submit Form'));
    await tester.pump();
    expect(find.text('Full Name is required'), findsWidgets);
  });
}
