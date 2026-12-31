import 'package:dio/dio.dart';

/// Modelo de alerta de stock.
class StockAlertModel {
  final int id;
  final String codigo;
  final String nombre;
  final int stock;
  final int stockMinimo;
  final int ventasSinStock;
  final String prioridad;
  final bool necesitaReponer;

  StockAlertModel({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.stock,
    required this.stockMinimo,
    this.ventasSinStock = 0,
    this.prioridad = 'baja',
    this.necesitaReponer = false,
  });

  factory StockAlertModel.fromJson(Map<String, dynamic> json) {
    return StockAlertModel(
      id: json['id'] as int,
      codigo: json['codigo'] as String,
      nombre: json['nombre'] as String,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      stockMinimo: (json['stock_minimo'] as num?)?.toInt() ?? 0,
      ventasSinStock: (json['ventas_sin_stock'] as num?)?.toInt() ?? 0,
      prioridad: json['prioridad'] as String? ?? 'baja',
      necesitaReponer: json['necesita_reponer'] as bool? ?? false,
    );
  }
}

/// Datasource remoto de alertas (API FastAPI).
abstract class AlertsRemoteDataSource {
  Future<List<StockAlertModel>> obtenerStockBajo();
  Future<List<StockAlertModel>> obtenerVentasSinStock();
  Future<List<StockAlertModel>> obtenerProductosPorReponer();
}

class AlertsRemoteDataSourceImpl implements AlertsRemoteDataSource {
  final Dio dio;
  AlertsRemoteDataSourceImpl(this.dio);

  @override
  Future<List<StockAlertModel>> obtenerStockBajo() async {
    final response = await dio.get('/alertas/stock-bajo');
    final data = response.data as Map<String, dynamic>;
    final productos = data['productos'] as List<dynamic>? ?? [];
    return productos.map((j) => StockAlertModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<StockAlertModel>> obtenerVentasSinStock() async {
    final response = await dio.get('/alertas/ventas-sin-stock');
    final data = response.data as Map<String, dynamic>;
    final productos = data['productos'] as List<dynamic>? ?? [];
    return productos.map((j) => StockAlertModel.fromJson(j as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<StockAlertModel>> obtenerProductosPorReponer() async {
    final response = await dio.get('/alertas/productos-por-reponer');
    final data = response.data as Map<String, dynamic>;
    final productos = data['productos'] as List<dynamic>? ?? [];
    return productos.map((j) => StockAlertModel.fromJson(j as Map<String, dynamic>)).toList();
  }
}
