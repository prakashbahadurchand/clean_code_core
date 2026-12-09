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

  Future<void> fetchFeatures() async {
    await executeResult(call: () => _repository.fetchFeatures());
  }
}
