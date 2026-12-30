import client from './client'

export const reportes = {
    dashboard: () => client.get('/reportes/dashboard'),
    ventasDiarias: (fecha) => client.get('/reportes/ventas-diarias', { params: { fecha } }),
    mensual: (year, month) => client.get('/reportes/mensual', { params: { year, month } }),
    productosMasVendidos: (fecha_inicio, fecha_fin) =>
        client.get('/reportes/productos-mas-vendidos', { params: { fecha_inicio, fecha_fin } }),
    ventasSinStock: () => client.get('/reportes/ventas-sin-stock'),
    porProducto: () => client.get('/reportes/por-producto'),
    porMetodoPago: () => client.get('/reportes/por-metodo-pago'),
    ingresosInventario: (fecha_inicio, fecha_fin) =>
        client.get('/reportes/ingresos-inventario', { params: { fecha_inicio, fecha_fin } }),
    exportarVentasXlsx: (params = {}) =>
        client.get('/reportes/exportar/ventas-xlsx', { params, responseType: 'blob' }),
    exportarMovimientosXlsx: (params = {}) =>
        client.get('/reportes/exportar/movimientos-xlsx', { params, responseType: 'blob' }),
    exportarRespaldoJson: () =>
        client.get('/reportes/exportar/respaldo-json', { responseType: 'blob' }),
}
