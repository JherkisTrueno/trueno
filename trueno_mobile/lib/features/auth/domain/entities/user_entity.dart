/// Entidad de dominio que representa un usuario autenticado.
class UserEntity {
  final int id;
  final String username;
  final String nombre;
  final String? telefono;
  final String? telegramChatId;
  final String rol;
  final bool activo;
  final bool verificado;
  final DateTime fechaCreacion;

  const UserEntity({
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

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserEntity &&
        other.id == id &&
        other.username == username &&
        other.nombre == nombre &&
        other.telefono == telefono &&
        other.telegramChatId == telegramChatId &&
        other.rol == rol &&
        other.activo == activo &&
        other.verificado == verificado &&
        other.fechaCreacion == fechaCreacion;
  }

  @override
  int get hashCode =>
      id.hashCode ^
      username.hashCode ^
      nombre.hashCode ^
      telefono.hashCode ^
      telegramChatId.hashCode ^
      rol.hashCode ^
      activo.hashCode ^
      verificado.hashCode ^
      fechaCreacion.hashCode;

  /// Crea una copia con campos modificados
  UserEntity copyWith({
    int? id,
    String? username,
    String? nombre,
    String? telefono,
    String? telegramChatId,
    String? rol,
    bool? activo,
    bool? verificado,
    DateTime? fechaCreacion,
  }) {
    return UserEntity(
      id: id ?? this.id,
      username: username ?? this.username,
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
      telegramChatId: telegramChatId ?? this.telegramChatId,
      rol: rol ?? this.rol,
      activo: activo ?? this.activo,
      verificado: verificado ?? this.verificado,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }

  @override
  String toString() {
    return 'UserEntity(id: $id, username: $username, nombre: $nombre, rol: $rol)';
  }
}
