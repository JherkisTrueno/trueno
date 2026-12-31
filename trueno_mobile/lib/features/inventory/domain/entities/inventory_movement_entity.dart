class InventoryMovementEntity {
  final int id;
  final int productoId;
  final String nombreProducto;
  final String codigoProducto;
  final String tipo;
  final String motivo;
  final int cantidad;
  final String? referenciaId;
  final String? usuarioNombre;
  final DateTime fecha;

  InventoryMovementEntity({
    required this.id, required this.productoId, required this.nombreProducto,
    required this.codigoProducto, required this.tipo, required this.motivo,
    required this.cantidad, this.referenciaId, this.usuarioNombre, required this.fecha,
  });
}
