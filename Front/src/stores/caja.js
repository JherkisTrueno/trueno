import { defineStore } from 'pinia'
import { ref } from 'vue'
import client from '@/api/client'

export const useCajaStore = defineStore('caja', () => {
    const abierta = ref(false)
    const turno = ref(null)
    const cargando = ref(false)

    async function checkEstado() {
        cargando.value = true
        try {
            const res = await client.get('/caja/estado')
            abierta.value = res.data.abierta
            turno.value = res.data.turno
        } catch (e) {
            console.error("Error comprobando caja", e)
        } finally {
            cargando.value = false
        }
    }

    async function abrirCaja(monto_inicial) {
        try {
            await client.post('/caja/abrir', { monto_inicial })
            await checkEstado()
        } catch (e) {
            throw new Error(e.response?.data?.detail || "Error al abrir la caja")
        }
    }

    async function cerrarCaja() {
        try {
            await client.post('/caja/cerrar')
            await checkEstado()
        } catch (e) {
            throw new Error(e.response?.data?.detail || "Error al cerrar la caja")
        }
    }

    async function registrarRetiro(monto, categoria, motivo) {
        try {
            const res = await client.post('/caja/retiros', { monto, categoria, motivo })
            await checkEstado()
            return res.data
        } catch (e) {
            throw new Error(e.response?.data?.detail || "Error al registrar el retiro")
        }
    }

    async function listarRetiros(params = {}) {
        const res = await client.get('/caja/retiros', { params })
        return res.data
    }

    return { abierta, turno, cargando, checkEstado, abrirCaja, cerrarCaja, registrarRetiro, listarRetiros }
})
