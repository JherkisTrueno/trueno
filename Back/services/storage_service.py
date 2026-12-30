from __future__ import annotations

import os
from pathlib import Path
from uuid import uuid4

UPLOADS_DIR = Path(__file__).resolve().parent.parent / "uploads" / "productos"
UPLOADS_DIR.mkdir(parents=True, exist_ok=True)


def r2_habilitado() -> bool:
    return all(
        os.getenv(k, "").strip()
        for k in (
            "R2_ENDPOINT_URL",
            "R2_ACCESS_KEY_ID",
            "R2_SECRET_ACCESS_KEY",
            "R2_BUCKET_NAME",
            "R2_PUBLIC_BASE_URL",
        )
    )


def guardar_imagen_producto(contenido: bytes, content_type: str, ext: str) -> str:
    """
    Sube la imagen a Cloudflare R2 si las credenciales están configuradas.
    En desarrollo local sin R2, guarda en Back/uploads/productos y devuelve ruta relativa.
    """
    nombre_archivo = f"{uuid4().hex}{ext}"

    if r2_habilitado():
        try:
            import boto3
        except ImportError as exc:
            raise RuntimeError(
                "Falta instalar 'boto3' para usar Cloudflare R2."
            ) from exc

        s3 = boto3.client(
            "s3",
            endpoint_url=os.getenv("R2_ENDPOINT_URL").strip(),
            aws_access_key_id=os.getenv("R2_ACCESS_KEY_ID").strip(),
            aws_secret_access_key=os.getenv("R2_SECRET_ACCESS_KEY").strip(),
            region_name="auto",
        )
        bucket = os.getenv("R2_BUCKET_NAME").strip()
        object_key = f"productos/{nombre_archivo}"
        s3.put_object(
            Bucket=bucket,
            Key=object_key,
            Body=contenido,
            ContentType=content_type,
            CacheControl="public, max-age=31536000, immutable",
        )
        public_base = os.getenv("R2_PUBLIC_BASE_URL").strip().rstrip("/")
        return f"{public_base}/{object_key}"

    destino = UPLOADS_DIR / nombre_archivo
    with open(destino, "wb") as f:
        f.write(contenido)
    return f"/uploads/productos/{nombre_archivo}"
