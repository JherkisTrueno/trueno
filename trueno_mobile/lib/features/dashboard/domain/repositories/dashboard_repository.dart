import 'package:trueno_mobile/features/dashboard/domain/entities/dashboard_entity.dart';

/// Contrato del repositorio del dashboard.
abstract class DashboardRepository {
  Future<DashboardEntity> obtenerDashboard();
  Future<CashShiftEntity?> obtenerEstadoCaja();
}
