import 'package:dio/dio.dart';
import 'package:trueno_mobile/features/dashboard/domain/entities/dashboard_entity.dart';

/// Datasource remoto del dashboard (API FastAPI).
abstract class DashboardRemoteDataSource {
  Future<DashboardEntity> obtenerDashboard();
  Future<CashShiftEntity?> obtenerEstadoCaja();
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final Dio dio;
  DashboardRemoteDataSourceImpl(this.dio);

  @override
  Future<DashboardEntity> obtenerDashboard() async {
    final response = await dio.get('/reportes/dashboard');
    final data = response.data as Map<String, dynamic>;

    final hoy = data['hoy'] as Map<String, dynamic>? ?? {};
    final semana = data['ultima_semana'] as Map<String, dynamic>? ?? {};
    final mes = data['ultimo_mes'] as Map<String, dynamic>? ?? {};
    final alertas = data['alertas'] as Map<String, dynamic>? ?? {};

    return DashboardEntity(
      ventasHoy: (hoy['total'] as num?)?.toDouble() ?? 0,
      ventasHoyCantidad: (hoy['ventas'] as num?)?.toInt() ?? 0,
      ventasUltimaSemana: (semana['total'] as num?)?.toDouble() ?? 0,
      ventasUltimaSemanaCantidad: (semana['ventas'] as num?)?.toInt() ?? 0,
      ventasUltimoMes: (mes['total'] as num?)?.toDouble() ?? 0,
      ventasUltimoMesCantidad: (mes['ventas'] as num?)?.toInt() ?? 0,
      promedioDiario: (mes['promedio_diario'] as num?)?.toDouble() ?? 0,
      productosStockBajo: (alertas['productos_stock_bajo'] as num?)?.toInt() ?? 0,
      productosVentasSinStock: (alertas['productos_ventas_sin_stock'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<CashShiftEntity?> obtenerEstadoCaja() async {
    final response = await dio.get('/caja/estado');
    final data = response.data as Map<String, dynamic>;

    final abierta = data['abierta'] as bool? ?? false;
    if (!abierta) return null;

    final turno = data['turno'] as Map<String, dynamic>? ?? {};
    return CashShiftEntity(
      id: (turno['id'] as num?)?.toInt() ?? 0,
      fechaApertura: DateTime.parse(turno['fecha_apertura'] as String),
      montoInicial: (turno['monto_inicial'] as num?)?.toDouble() ?? 0,
      ingresosEfectivo: (turno['ingresos_efectivo'] as num?)?.toDouble() ?? 0,
      ingresosQr: (turno['ingresos_qr'] as num?)?.toDouble() ?? 0,
      retirosEfectivo: (turno['retiros_efectivo'] as num?)?.toDouble() ?? 0,
      totalEsperadoCaja: (turno['total_esperado_caja'] as num?)?.toDouble() ?? 0,
    );
  }
}
