import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/sample_user_model.dart';
import 'package:clean_code_core_example/features/dashboard/domain/repositories/dashboard_repository.dart';

@injectable
class SamplePagingCubit extends BasePagingCubit<SampleUser> {
  final DashboardRepository _repository;

  SamplePagingCubit(this._repository) : super(pageSize: 10);

  @override
  Future<Result<List<SampleUser>>> fetchPage(int page, int pageSize) {
    return _repository.fetchUsersPage(page: page, pageSize: pageSize);
  }
}
