import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/dashboard_analytics_model.dart';
import '../../data/repositories/dashboard_repository.dart';
import 'dashboard_state.dart';

export 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepository dashboardRepository;
  DashboardPeriodType _currentPeriod = DashboardPeriodType.allTime;
  DateTime? _customStart;
  DateTime? _customEnd;
  String _selectedBranchId = 'all';

  DashboardCubit(this.dashboardRepository) : super(DashboardInitial());

  DashboardPeriodType get currentPeriod => _currentPeriod;
  DateTime? get customStart => _customStart;
  DateTime? get customEnd => _customEnd;
  String get selectedBranchId => _selectedBranchId;

  Future<void> loadDashboard({
    DashboardPeriodType? period,
    DateTime? customStart,
    DateTime? customEnd,
    String? branchId,
    bool forceRefresh = false,
  }) async {
    if (period != null) _currentPeriod = period;
    if (customStart != null) _customStart = customStart;
    if (customEnd != null) _customEnd = customEnd;
    if (branchId != null) _selectedBranchId = branchId;

    emit(DashboardLoading());
    try {
      final data = await dashboardRepository.getDashboardAnalytics(
        periodType: _currentPeriod,
        customStartDate: _customStart,
        customEndDate: _customEnd,
        branchId: _selectedBranchId,
        forceRefresh: forceRefresh,
      );
      emit(DashboardLoaded(data));
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }

  Future<void> refreshDashboard() => loadDashboard(forceRefresh: true);

  Future<void> changePeriod(
    DashboardPeriodType period, {
    DateTime? customStart,
    DateTime? customEnd,
  }) async {
    _currentPeriod = period;
    _customStart = customStart;
    _customEnd = customEnd;

    emit(DashboardLoading());
    try {
      final data = await dashboardRepository.getDashboardAnalytics(
        periodType: _currentPeriod,
        customStartDate: _customStart,
        customEndDate: _customEnd,
        branchId: _selectedBranchId,
      );
      emit(DashboardLoaded(data));
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }

  Future<void> changeBranch(String branchId) async {
    _selectedBranchId = branchId;
    await loadDashboard();
  }
}
