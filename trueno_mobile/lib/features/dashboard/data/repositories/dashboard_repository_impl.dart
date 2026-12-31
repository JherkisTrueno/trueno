import 'package:trueno_mobile/features/dashboard/data/datasources/dashboard_remote_datasource.dart';
import 'package:trueno_mobile/features/dashboard/domain/entities/dashboard_entity.dart';
import 'package:trueno_mobile/features/dashboard/domain/repositories/dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardRemoteDataSource remote;
  DashboardRepositoryImpl({required this.remote});

  @override
  Future<DashboardEntity> obtenerDashboard() async {
    return await remote.obtenerDashboard();
  }

  @override
  Future<CashShiftEntity?> obtenerEstadoCaja() async {
    return await remote.obtenerEstadoCaja();
  }
}
