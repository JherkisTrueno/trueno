/**
 * Optimiza imágenes grandes antes de subirlas sin perder nitidez visible en el catálogo PDF.
 * - Solo redimensiona si supera maxDim (1600 px) o si pesa más de ~450 KB.
 * - Calidad 0.88 mantiene detalles nítidos para impresión y zoom.
 */
export async function compressImageForCatalog(file, { maxDim = 1600, quality = 0.88, skipUnderBytes = 450 * 1024 } = {}) {
  if (!file || !file.type.startsWith('image/')) return file

  return new Promise((resolve) => {
    const img = new Image()
    const objectUrl = URL.createObjectURL(file)

    img.onload = () => {
      URL.revokeObjectURL(objectUrl)
      const needsResize = img.width > maxDim || img.height > maxDim
      if (!needsResize && file.size <= skipUnderBytes) {
        resolve(file)
        return
      }

      const scale = needsResize ? maxDim / Math.max(img.width, img.height) : 1
      const width = Math.round(img.width * scale)
      const height = Math.round(img.height * scale)

      const canvas = document.createElement('canvas')
      canvas.width = width
      canvas.height = height
      const ctx = canvas.getContext('2d')
      if (!ctx) {
        resolve(file)
        return
      }
      ctx.drawImage(img, 0, 0, width, height)

      // Mantener JPEG para máxima compatibilidad con generación de PDF
      const outputType = 'image/jpeg'
      canvas.toBlob(
        (blob) => {
          if (!blob || blob.size >= file.size) {
            resolve(file)
            return
          }
          const newName = file.name.replace(/\.[^.]+$/, '') + '.jpg'
          resolve(new File([blob], newName, { type: outputType, lastModified: Date.now() }))
        },
        outputType,
        quality
      )
    }

    img.onerror = () => {
      URL.revokeObjectURL(objectUrl)
      resolve(file)
    }

    img.src = objectUrl
  })
}
