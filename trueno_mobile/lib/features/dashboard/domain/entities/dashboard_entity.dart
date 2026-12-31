/// Entidad de dominio con el resumen del dashboard.
class DashboardEntity {
  final double ventasHoy;
  final int ventasHoyCantidad;
  final double ventasUltimaSemana;
  final int ventasUltimaSemanaCantidad;
  final double ventasUltimoMes;
  final int ventasUltimoMesCantidad;
  final double promedioDiario;
  final int productosStockBajo;
  final int productosVentasSinStock;

  const DashboardEntity({
    required this.ventasHoy,
    required this.ventasHoyCantidad,
    required this.ventasUltimaSemana,
    required this.ventasUltimaSemanaCantidad,
    required this.ventasUltimoMes,
    required this.ventasUltimoMesCantidad,
    required this.promedioDiario,
    required this.productosStockBajo,
    required this.productosVentasSinStock,
  });

  /// Crea una entidad vacía (valores en cero).
  factory DashboardEntity.vacio() {
    return const DashboardEntity(
      ventasHoy: 0,
      ventasHoyCantidad: 0,
      ventasUltimaSemana: 0,
      ventasUltimaSemanaCantidad: 0,
      ventasUltimoMes: 0,
      ventasUltimoMesCantidad: 0,
      promedioDiario: 0,
      productosStockBajo: 0,
      productosVentasSinStock: 0,
    );
  }
}

/// Entidad de dominio con el estado de la caja.
class CashShiftEntity {
  final int id;
  final DateTime fechaApertura;
  final double montoInicial;
  final double ingresosEfectivo;
  final double ingresosQr;
  final double retirosEfectivo;
  final double totalEsperadoCaja;

  const CashShiftEntity({
    required this.id,
    required this.fechaApertura,
    required this.montoInicial,
    required this.ingresosEfectivo,
    required this.ingresosQr,
    required this.retirosEfectivo,
    required this.totalEsperadoCaja,
  });
}
