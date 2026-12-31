from sqlalchemy import inspect, text
from sqlalchemy.engine import Engine


def asegurar_columnas_catalogo(engine: Engine):
    """
    Migración liviana y segura para entornos sin Alembic.
    Agrega columnas nuevas sin tocar datos existentes.
    """
    inspector = inspect(engine)
    tablas = inspector.get_table_names()
    if "productos" not in tablas:
        return

    columnas = {col["name"] for col in inspector.get_columns("productos")}
    pendientes = []

    if "codigo_barras" not in columnas:
        pendientes.append("ALTER TABLE productos ADD COLUMN codigo_barras VARCHAR(80)")

    if "categoria" not in columnas:
        pendientes.append("ALTER TABLE productos ADD COLUMN categoria VARCHAR(80)")

    if "imagen_url" not in columnas:
        pendientes.append("ALTER TABLE productos ADD COLUMN imagen_url TEXT")

    if "stock_bodega" not in columnas:
        pendientes.append("ALTER TABLE productos ADD COLUMN stock_bodega INTEGER NOT NULL DEFAULT 0")

    with engine.begin() as conn:
        for sentencia in pendientes:
            conn.execute(text(sentencia))

        # Columnas de usuarios y auditoría (migración segura e idempotente)
        extra_cols = {
            "usuarios": [
                ("telefono", "VARCHAR(40)"),
                ("telegram_chat_id", "VARCHAR(60)"),
                ("verificado", "BOOLEAN NOT NULL DEFAULT FALSE"),
                ("codigo_verificacion", "VARCHAR(10)"),
                ("codigo_expira_en", "TIMESTAMP"),
            ],
            "ventas": [
                ("usuario_id", "INTEGER"),
                ("usuario_nombre", "VARCHAR(60)"),
            ],
            "movimientos_inventario": [
                ("usuario_id", "INTEGER"),
                ("usuario_nombre", "VARCHAR(60)"),
            ],
            "movimientos_caja": [
                ("usuario_id", "INTEGER"),
                ("usuario_nombre", "VARCHAR(60)"),
            ],
        }
        for tabla, cols in extra_cols.items():
            if tabla not in tablas:
                continue
            existentes = {col["name"] for col in inspector.get_columns(tabla)}
            for col_name, col_type in cols:
                if col_name not in existentes:
                    conn.execute(text(f"ALTER TABLE {tabla} ADD COLUMN {col_name} {col_type}"))

        # PostgreSQL: asegurar nuevo valor del enum de movimientos
        if engine.dialect.name == "postgresql":
            conn.execute(text("""
                DO $$
                BEGIN
                    IF NOT EXISTS (
                        SELECT 1
                        FROM pg_enum e
                        JOIN pg_type t ON t.oid = e.enumtypid
                        WHERE t.typname = 'motivomovimientoenum'
                          AND e.enumlabel = 'traslado_bodega_tienda'
                    ) THEN
                        ALTER TYPE motivomovimientoenum ADD VALUE 'traslado_bodega_tienda';
                    END IF;
                END
                $$;
            """))
