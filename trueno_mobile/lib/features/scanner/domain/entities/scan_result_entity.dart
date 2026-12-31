/// Entidad de dominio que representa el resultado de un escaneo.
class ScanResultEntity {
  final String codigo;
  final String formato;
  final DateTime fechaEscaneo;

  const ScanResultEntity({
    required this.codigo,
    required this.formato,
    required this.fechaEscaneo,
  });

  @override
  String toString() {
    return 'ScanResult(codigo: $codigo, formato: $formato)';
  }
}
