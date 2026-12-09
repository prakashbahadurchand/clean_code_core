import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/dashboard/data/datasources/dashboard_local_data_source.dart';
import 'package:clean_code_core_example/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/dashboard_feed_item_model.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/dashboard_stats_model.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/sample_item_model.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/sample_user_model.dart';
import 'package:clean_code_core_example/features/dashboard/domain/repositories/dashboard_repository.dart';

@LazySingleton(as: DashboardRepository)
class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardLocalDataSource _localDataSource;
  final DashboardRemoteDataSource _remoteDataSource;

  const DashboardRepositoryImpl(this._localDataSource, this._remoteDataSource);

  @override
  FutureResult<DashboardStatsModel> getStats() {
    return Result.fromAsync(call: () => _localDataSource.getCachedStats());
  }

  @override
  FutureResult<List<DashboardFeedItemModel>> getHighlights() {
    return Result.fromAsync(call: () => _remoteDataSource.getHighlights());
  }

  @override
  FutureResult<List<String>> fetchFeatures() {
    return Result.fromAsync(
      call: () => _remoteDataSource.fetchSampleFeatures(),
    );
  }

  @override
  FutureResult<List<SampleUser>> fetchUsersPage({
    int page = 1,
    int pageSize = 10,
  }) {
    return Result.fromAsync(
      call: () =>
          _remoteDataSource.fetchUsersPage(page: page, pageSize: pageSize),
    );
  }

  @override
  FutureResult<SampleItemModel> submitForm({
    required String title,
    required String description,
  }) {
    return Result.fromAsync(
      call: () =>
          _remoteDataSource.submitForm(title: title, description: description),
    );
  }

  @override
  FutureResult<void> clearCache() {
    return Result.fromAsync(call: () => _localDataSource.clearCache());
  }
}
