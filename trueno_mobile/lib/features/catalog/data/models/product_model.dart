import 'package:trueno_mobile/features/catalog/domain/entities/product_entity.dart';

/// Modelo de datos para serialización/deserialización JSON del producto.
class ProductModel {
  final int id;
  final String codigo;
  final String? codigoBarras;
  final String nombre;
  final String? descripcion;
  final String? categoria;
  final String? imagenUrl;
  final double precio1;
  final double? precio2;
  final double? precio3;
  final double? precio4;
  final int stock;
  final int stockBodega;
  final int stockMinimo;
  final int ventasSinStock;
  final String ubicacion;
  final bool activo;
  final List<int> alternativaIds;
  final DateTime fechaCreacion;
  final DateTime fechaEdicion;

  ProductModel({
    required this.id,
    required this.codigo,
    this.codigoBarras,
    required this.nombre,
    this.descripcion,
    this.categoria,
    this.imagenUrl,
    required this.precio1,
    this.precio2,
    this.precio3,
    this.precio4,
    required this.stock,
    required this.stockBodega,
    required this.stockMinimo,
    required this.ventasSinStock,
    required this.ubicacion,
    required this.activo,
    required this.alternativaIds,
    required this.fechaCreacion,
    required this.fechaEdicion,
  });

  /// Crea un ProductModel desde un mapa JSON (respuesta de la API).
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as int,
      codigo: json['codigo'] as String,
      codigoBarras: json['codigo_barras'] as String?,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      categoria: json['categoria'] as String?,
      imagenUrl: json['imagen_url'] as String?,
      precio1: (json['precio1'] as num).toDouble(),
      precio2: json['precio2'] != null
          ? (json['precio2'] as num).toDouble()
          : null,
      precio3: json['precio3'] != null
          ? (json['precio3'] as num).toDouble()
          : null,
      precio4: json['precio4'] != null
          ? (json['precio4'] as num).toDouble()
          : null,
      stock: json['stock'] as int,
      stockBodega: json['stock_bodega'] as int,
      stockMinimo: json['stock_minimo'] as int,
      ventasSinStock: json['ventas_sin_stock'] as int,
      ubicacion: json['ubicacion'] as String,
      activo: json['activo'] as bool,
      alternativaIds: (json['alternativa_ids'] as List<dynamic>?)
              ?.cast<int>()
              .toList() ??
          [],
      fechaCreacion: DateTime.parse(json['fecha_creacion'] as String),
      fechaEdicion: DateTime.parse(json['fecha_edicion'] as String),
    );
  }

  /// Convierte el modelo a entidad de dominio.
  ProductEntity toEntity() {
    return ProductEntity(
      id: id,
      codigo: codigo,
      codigoBarras: codigoBarras,
      nombre: nombre,
      descripcion: descripcion,
      categoria: categoria,
      imagenUrl: imagenUrl,
      precio1: precio1,
      precio2: precio2,
      precio3: precio3,
      precio4: precio4,
      stock: stock,
      stockBodega: stockBodega,
      stockMinimo: stockMinimo,
      ventasSinStock: ventasSinStock,
      ubicacion: ubicacion,
      activo: activo,
      alternativaIds: List<int>.from(alternativaIds),
      fechaCreacion: fechaCreacion,
      fechaEdicion: fechaEdicion,
    );
  }

  /// Crea un ProductModel desde una entidad de dominio.
  factory ProductModel.fromEntity(ProductEntity entity) {
    return ProductModel(
      id: entity.id,
      codigo: entity.codigo,
      codigoBarras: entity.codigoBarras,
      nombre: entity.nombre,
      descripcion: entity.descripcion,
      categoria: entity.categoria,
      imagenUrl: entity.imagenUrl,
      precio1: entity.precio1,
      precio2: entity.precio2,
      precio3: entity.precio3,
      precio4: entity.precio4,
      stock: entity.stock,
      stockBodega: entity.stockBodega,
      stockMinimo: entity.stockMinimo,
      ventasSinStock: entity.ventasSinStock,
      ubicacion: entity.ubicacion,
      activo: entity.activo,
      alternativaIds: List<int>.from(entity.alternativaIds),
      fechaCreacion: entity.fechaCreacion,
      fechaEdicion: entity.fechaEdicion,
    );
  }

  /// Convierte el modelo a mapa JSON.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'codigo': codigo,
      'codigo_barras': codigoBarras,
      'nombre': nombre,
      'descripcion': descripcion,
      'categoria': categoria,
      'imagen_url': imagenUrl,
      'precio1': precio1,
      'precio2': precio2,
      'precio3': precio3,
      'precio4': precio4,
      'stock': stock,
      'stock_bodega': stockBodega,
      'stock_minimo': stockMinimo,
      'ventas_sin_stock': ventasSinStock,
      'ubicacion': ubicacion,
      'activo': activo,
      'alternativa_ids': alternativaIds,
      'fecha_creacion': fechaCreacion.toIso8601String(),
      'fecha_edicion': fechaEdicion.toIso8601String(),
    };
  }
}
