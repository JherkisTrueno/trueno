import 'package:dio/dio.dart';

/// Modelo de retiro de caja.
class CashWithdrawalModel {
  final int id;
  final int turnoId;
  final String categoria;
  final double monto;
  final String motivo;
  final String usuarioNombre;
  final DateTime fecha;

  CashWithdrawalModel({
    required this.id,
    required this.turnoId,
    required this.categoria,
    required this.monto,
    required this.motivo,
    required this.usuarioNombre,
    required this.fecha,
  });

  factory CashWithdrawalModel.fromJson(Map<String, dynamic> json) {
    return CashWithdrawalModel(
      id: json['id'] as int,
      turnoId: (json['turno_id'] as num?)?.toInt() ?? 0,
      categoria: json['categoria'] as String? ?? 'otro',
      monto: (json['monto'] as num?)?.toDouble() ?? 0,
      motivo: json['motivo'] as String? ?? '',
      usuarioNombre: json['usuario_nombre'] as String? ?? '',
      fecha: DateTime.parse(json['fecha'] as String),
    );
  }
}

/// Datasource remoto de caja (API FastAPI).
abstract class CashRegisterRemoteDataSource {
  Future<bool> abrirCaja(double montoInicial);
  Future<void> cerrarCaja();
  Future<CashWithdrawalModel> registrarRetiro(double monto, String categoria, String motivo);
  Future<List<CashWithdrawalModel>> listarRetiros({DateTime? fechaDesde, DateTime? fechaHasta});
}

class CashRegisterRemoteDataSourceImpl implements CashRegisterRemoteDataSource {
  final Dio dio;
  CashRegisterRemoteDataSourceImpl(this.dio);

  @override
  Future<bool> abrirCaja(double montoInicial) async {
    await dio.post('/caja/abrir', data: {'monto_inicial': montoInicial});
    return true;
  }

  @override
  Future<void> cerrarCaja() async {
    await dio.post('/caja/cerrar');
  }

  @override
  Future<CashWithdrawalModel> registrarRetiro(double monto, String categoria, String motivo) async {
    final response = await dio.post('/caja/retiros', data: {
      'monto': monto,
      'categoria': categoria,
      'motivo': motivo,
    },);
    return CashWithdrawalModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<List<CashWithdrawalModel>> listarRetiros({DateTime? fechaDesde, DateTime? fechaHasta}) async {
    final response = await dio.get('/caja/retiros', queryParameters: {
      if (fechaDesde != null) 'fecha_desde': fechaDesde.toIso8601String().split('T')[0],
      if (fechaHasta != null) 'fecha_hasta': fechaHasta.toIso8601String().split('T')[0],
    },);
    final data = response.data as Map<String, dynamic>;
    final retiros = data['retiros'] as List<dynamic>? ?? [];
    return retiros.map((j) => CashWithdrawalModel.fromJson(j as Map<String, dynamic>)).toList();
  }
}
