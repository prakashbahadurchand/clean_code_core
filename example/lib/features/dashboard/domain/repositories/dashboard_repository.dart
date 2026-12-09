import 'package:clean_code_core/clean_code_core.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/dashboard_feed_item_model.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/dashboard_stats_model.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/sample_item_model.dart';
import 'package:clean_code_core_example/features/dashboard/data/models/sample_user_model.dart';

abstract interface class DashboardRepository {
  FutureResult<DashboardStatsModel> getStats();

  FutureResult<List<DashboardFeedItemModel>> getHighlights();

  FutureResult<List<String>> fetchFeatures();

  FutureResult<List<SampleUser>> fetchUsersPage({
    int page = 1,
    int pageSize = 10,
  });

  FutureResult<SampleItemModel> submitForm({
    required String title,
    required String description,
  });

  FutureResult<void> clearCache();
}
