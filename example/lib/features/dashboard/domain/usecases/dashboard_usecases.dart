import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/sample_item_model.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/sample_user_model.dart';
import 'package:clean_code_core_example/features/dashboard/domain/repositories/dashboard_repository.dart';

@injectable
class FetchDashboardFeaturesUseCase implements UseCase<List<String>, NoParams> {
  final DashboardRepository _repository;

  const FetchDashboardFeaturesUseCase(this._repository);

  @override
  FutureResult<List<String>> call(NoParams params) =>
      _repository.fetchFeatures();
}

@injectable
class FetchUsersPageUseCase
    implements UseCase<List<SampleUser>, ({int page, int pageSize})> {
  final DashboardRepository _repository;

  const FetchUsersPageUseCase(this._repository);

  @override
  FutureResult<List<SampleUser>> call(({int page, int pageSize}) params) =>
      _repository.fetchUsersPage(page: params.page, pageSize: params.pageSize);
}

@injectable
class SubmitSampleFormUseCase
    implements UseCase<SampleItemModel, ({String title, String description})> {
  final DashboardRepository _repository;

  const SubmitSampleFormUseCase(this._repository);

  @override
  FutureResult<SampleItemModel> call(
    ({String title, String description}) params,
  ) => _repository.submitForm(
    title: params.title,
    description: params.description,
  );
}

@injectable
class ClearDashboardCacheUseCase implements UseCase<void, NoParams> {
  final DashboardRepository _repository;

  const ClearDashboardCacheUseCase(this._repository);

  @override
  FutureResult<void> call(NoParams params) => _repository.clearCache();
}
