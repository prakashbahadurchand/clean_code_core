import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/dashboard/domain/repositories/dashboard_repository.dart';

@injectable
class SampleFetchCubit extends BaseUiCubit<List<String>> {
  final DashboardRepository _repository;

  SampleFetchCubit(this._repository);

  @postConstruct
  void init() {
    fetchFeatures();
  }

  Future<void> fetchFeatures() =>
      executeResult(call: _repository.fetchFeatures);

  /// Pull-to-refresh: the list stays visible meanwhile.
  Future<void> refresh() =>
      executeResult(call: _repository.fetchFeatures, keepDataOnLoading: true);
}
