import 'package:trueno_mobile/features/auth/domain/entities/user_entity.dart';

/// Modelo de datos para serialización/deserialización JSON del usuario.
class UserModel {
  final int id;
  final String username;
  final String nombre;
  final String? telefono;
  final String? telegramChatId;
  final String rol;
  final bool activo;
  final bool verificado;
  final DateTime fechaCreacion;

  UserModel({
    required this.id,
    required this.username,
    required this.nombre,
    this.telefono,
    this.telegramChatId,
    required this.rol,
    required this.activo,
    required this.verificado,
    required this.fechaCreacion,
  });

  /// Crea un UserModel desde un mapa JSON (respuesta de la API).
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      username: json['username'] as String,
      nombre: json['nombre'] as String,
      telefono: json['telefono'] as String?,
      telegramChatId: json['telegram_chat_id'] as String?,
      rol: json['rol'] as String,
      activo: json['activo'] as bool,
      verificado: json['verificado'] as bool,
      fechaCreacion: DateTime.parse(json['fecha_creacion'] as String),
    );
  }

  /// Convierte el modelo a entidad de dominio.
  UserEntity toEntity() {
    return UserEntity(
      id: id,
      username: username,
      nombre: nombre,
      telefono: telefono,
      telegramChatId: telegramChatId,
      rol: rol,
      activo: activo,
      verificado: verificado,
      fechaCreacion: fechaCreacion,
    );
  }

  /// Crea un UserModel desde una entidad de dominio.
  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      id: entity.id,
      username: entity.username,
      nombre: entity.nombre,
      telefono: entity.telefono,
      telegramChatId: entity.telegramChatId,
      rol: entity.rol,
      activo: entity.activo,
      verificado: entity.verificado,
      fechaCreacion: entity.fechaCreacion,
    );
  }

  /// Convierte el modelo a mapa JSON.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'nombre': nombre,
      'telefono': telefono,
      'telegram_chat_id': telegramChatId,
      'rol': rol,
      'activo': activo,
      'verificado': verificado,
      'fecha_creacion': fechaCreacion.toIso8601String(),
    };
  }
}
