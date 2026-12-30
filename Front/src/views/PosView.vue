<template>
  <div style="height: 100%">
    <!-- Pantalla de bloqueo -->
    <div v-if="!cajaStore.cargando && !cajaStore.abierta" class="empty-state" style="height: calc(100vh - 100px); justify-content:center">
      <div class="empty-state-icon" style="font-size:56px; font-weight:100; color:var(--color-muted); margin-bottom:16px">||</div>
      <h2 style="margin:0 0 8px; font-weight:800; font-size:24px">Caja Cerrada</h2>
      <p style="color:var(--color-muted); margin:0 0 24px">Debes abrir un turno de caja para poder realizar ventas.</p>
      <router-link to="/" class="btn btn-primary" style="padding:12px 24px; font-size:15px; border-radius:8px">Ir al Dashboard para Abrir Turno</router-link>
    </div>

    <div v-else-if="cajaStore.abierta" class="pos-wrapper">
    <!-- Panel izquierdo: Búsqueda -->
    <div class="pos-left">
      <div style="margin-bottom: 16px">
        <h1 style="font-size:20px; font-weight:800; margin:0 0 4px">Punto de Venta</h1>
        <p style="font-size:12px; color: var(--color-muted); margin:0">Busca + Enter para agregar · F2 buscar · F8 cobrar</p>
      </div>

      <!-- Barra de búsqueda -->
      <div class="pos-search-container" style="margin-bottom: 16px">
        <Search :size="18" class="pos-search-icon" />
        <input
          ref="inputBusqueda"
          v-model="query"
          class="input"
          style="border:none; background:transparent; font-size:15px; padding: 10px 12px 10px 38px; box-shadow:none"
          placeholder="Nombre o código del producto... (Enter para agregar)"
          @keydown.enter.prevent="seleccionarPrimero"
          @keydown.down.prevent="moverSeleccion(1)"
          @keydown.up.prevent="moverSeleccion(-1)"
          @input="buscar"
          autofocus
        />
      </div>

      <!-- Resultados de búsqueda -->
      <div v-if="resultados.length > 0" class="resultados-lista">
        <div
          v-for="(p, i) in resultados"
          :key="p.id"
          class="resultado-item"
          :class="{ 'resultado-selected': i === indiceSeleccionado, 'resultado-agotado': p.stock === 0 }"
          @click="agregarAlCarrito(p)"
          @mouseenter="indiceSeleccionado = i; cargarAlternativasPara(p)"
        >
          <img v-if="p.imagen_url" :src="p.imagen_url" :alt="p.nombre" class="product-thumb" />
          <div v-else class="product-thumb-placeholder">
            <ImageOff :size="14" />
          </div>
          <div style="flex:1; min-width:0">
            <div style="font-weight:600; font-size:13px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis">
              {{ p.nombre }}
            </div>
            <div class="resultado-meta">
              <span>{{ p.codigo }}</span>
              <span v-if="p.categoria" class="resultado-cat">· {{ p.categoria }}</span>
              <button
                v-if="p.alternativa_ids && p.alternativa_ids.length > 0"
                type="button"
                class="badge badge-amber sug-trigger"
                @click.stop="cargarAlternativasPara(p, true)"
              >
                <Sparkles :size="10" /> {{ p.alternativa_ids.length }} alt.
              </button>
            </div>
          </div>
          <div style="display:flex; flex-direction:column; align-items:flex-end; gap:4px">
            <span style="font-weight:700; color:var(--color-accent-2); font-size:14px">Bs {{ fmt(p.precio1) }}</span>
            <div style="display:flex; gap:4px; align-items:center">
              <span v-if="p.stock_bodega > 0" class="badge badge-cyan" style="font-size:10px">
                Bod: {{ p.stock_bodega }}
              </span>
              <span :class="stockBadge(p)" style="font-size:10px">{{ p.stock === 0 ? 'Sin stock' : p.stock + ' uds' }}</span>
            </div>
            <div v-if="p.precio2 || p.precio3 || p.precio4" style="font-size:10px; color:var(--color-muted)">
              {{ [p.precio2, p.precio3, p.precio4].filter(Boolean).map(x => `Bs ${fmt(x)}`).join(' · ') }}
            </div>
          </div>
        </div>
      </div>

      <div v-else-if="query && !buscando" class="empty-state" style="padding: 32px 0">
        <div class="empty-state-icon" style="font-size:32px; color:var(--color-muted)">—</div>
        <div class="empty-state-text">Sin resultados para "{{ query }}"</div>
      </div>

      <div v-if="buscando" class="loading-center" style="padding: 32px 0">
        <div class="spinner"></div>
      </div>

      <!-- Panel de sugerencias / alternativas compatibles -->
      <transition name="fade">
        <div
          v-if="productoConSugerencias && (cargandoAlternativas || alternativas.length > 0)"
          class="sugerencias-panel"
        >
          <div class="sugerencias-header">
            <div style="display:flex; align-items:center; gap:8px; min-width:0">
              <Sparkles :size="16" style="color:#fbbf24; flex-shrink:0" />
              <div style="min-width:0">
                <div class="sugerencias-title">Alternativas compatibles</div>
                <div class="sugerencias-sub">
                  Para: <strong>{{ productoConSugerencias.nombre }}</strong>
                  <span v-if="productoConSugerencias.stock === 0" class="badge badge-red" style="margin-left:6px">Agotado</span>
                </div>
              </div>
            </div>
            <button type="button" class="btn btn-ghost btn-sm" @click="cerrarSugerencias">
              <X :size="14" />
            </button>
          </div>

          <div v-if="cargandoAlternativas" class="sugerencias-loading">
            <div class="spinner" style="width:16px;height:16px"></div>
            <span>Buscando sugerencias...</span>
          </div>

          <div v-else class="sugerencias-grid">
            <div v-for="alt in alternativas" :key="alt.id" class="sugerencia-card">
              <img v-if="alt.imagen_url" :src="alt.imagen_url" :alt="alt.nombre" class="product-thumb" />
              <div v-else class="product-thumb-placeholder">
                <ImageOff :size="14" />
              </div>
              <div style="flex:1; min-width:0">
                <div class="sugerencia-name">{{ alt.nombre }}</div>
                <div class="sugerencia-meta">
                  <span>{{ alt.codigo }}</span>
                  <span :class="stockBadge(alt)" style="font-size:10px">
                    {{ alt.stock === 0 ? 'Sin stock' : alt.stock + ' uds' }}
                  </span>
                </div>
              </div>
              <div style="display:flex; flex-direction:column; align-items:flex-end; gap:5px">
                <span class="sugerencia-price">Bs {{ fmt(alt.precio1) }}</span>
                <button
                  type="button"
                  class="btn btn-primary btn-sm"
                  @click="agregarAlCarrito(alt)"
                >
                  <Plus :size="12" /> Agregar
                </button>
              </div>
            </div>
          </div>
        </div>
      </transition>

      <!-- Mensaje de éxito -->
      <transition name="fade">
        <div v-if="mensajeExito" class="alert alert-success" style="margin-top:12px">
          {{ mensajeExito }}
        </div>
      </transition>

      <transition name="fade">
        <div v-if="mensajeError" class="alert alert-danger" style="margin-top:12px">
          {{ mensajeError }}
        </div>
      </transition>
    </div>

    <!-- Panel derecho: Carrito -->
    <div class="pos-right">
      <!-- Pestañas de Carritos / Clientes -->
      <div class="cart-tabs">
        <button
          v-for="p in carrito.pestanas"
          :key="p.id"
          class="cart-tab"
          :class="{ active: p.id === carrito.tabActivaId }"
          @click="carrito.cambiarPestana(p.id)"
        >
          <span style="margin-right:4px">●</span>
          {{ p.nombre }}
          <span
            v-if="carrito.pestanas.length > 1"
            class="close-tab"
            @click.stop="carrito.cerrarPestana(p.id)"
          >✕</span>
        </button>
        <button class="cart-tab new-tab" @click="carrito.nuevaPestana()" title="Nueva venta paralela">
          + Nuevo
        </button>
      </div>

      <div style="margin-bottom: 14px; display:flex; align-items:center; justify-content:space-between">
        <span style="font-size:15px; font-weight:700">
          Carrito
          <span v-if="carrito.cantidadItems > 0" class="badge badge-blue" style="margin-left:4px">{{ carrito.cantidadItems }}</span>
        </span>
        <button
          v-if="carrito.items.length > 0"
          class="btn btn-ghost btn-sm"
          style="color:var(--color-danger)"
          @click="limpiarCarrito"
        >Limpiar</button>
      </div>

      <!-- Items del carrito -->
      <div class="carrito-lista">
        <div v-if="carrito.items.length === 0" class="empty-state" style="height:100%; justify-content:center">
          <div class="empty-state-icon" style="font-size:32px; color:var(--color-muted)">—</div>
          <div class="empty-state-text">Carrito vacío</div>
          <div style="font-size:11px; color:var(--color-muted); margin-top:4px">Busca un producto y presiona Enter</div>
        </div>

        <div v-for="item in carrito.items" :key="item.producto_id" class="cart-item">
          <div style="flex:1; min-width:0">
            <div style="font-size:12px; font-weight:600; white-space:nowrap; overflow:hidden; text-overflow:ellipsis">
              {{ item.nombre }}
            </div>
            <!-- Selector de nivel de precio si hay más de 1 precio -->
            <div v-if="item.precios && item.precios.length > 1" class="price-selector" style="margin-top:4px; display:flex; gap:3px; flex-wrap:wrap">
              <button
                v-for="(precio, idx) in item.precios"
                :key="idx"
                class="price-level-btn"
                :class="{ active: item.precio_nivel === idx + 1 }"
                @click="carrito.cambiarPrecioItem(item.producto_id, precio, idx + 1)"
                :title="`Precio ${idx + 1}: Bs ${precio}`"
              >P{{ idx + 1 }}</button>
            </div>
            <div style="font-size:11px; color:var(--color-muted); margin-top:2px">
              Bs {{ fmt(item.precio_unitario) }} c/u
              <span v-if="item.stock !== undefined" :style="{ color: item.stock <= 0 ? 'var(--color-danger)' : item.stock <= 3 ? 'var(--color-warning)' : 'var(--color-muted)' }">
                · Stock: {{ item.stock }}
              </span>
            </div>
          </div>
          <!-- Cantidad: botones + input directo -->
          <div class="qty-control">
            <button class="qty-btn" @click="cambiarCantidad(item, -1)">−</button>
            <input
              class="qty-input"
              type="number"
              min="1"
              :value="item.cantidad"
              @change="e => setearCantidad(item, parseInt(e.target.value))"
              @focus="e => e.target.select()"
            />
            <button class="qty-btn" @click="cambiarCantidad(item, 1)">+</button>
          </div>
          <div style="font-weight:700; font-size:13px; min-width:70px; text-align:right; color:var(--color-accent)">
            Bs {{ fmt(item.cantidad * item.precio_unitario) }}
          </div>
          <button class="btn btn-ghost btn-sm" @click="carrito.quitarItem(item.producto_id)" style="color:var(--color-danger)">✕</button>
        </div>
      </div>

      <!-- Total y confirmar -->
      <div class="carrito-footer">
        <div class="cart-total">
          <div style="font-size:12px; font-weight:500; opacity:0.8; margin-bottom:4px">TOTAL</div>
          Bs {{ fmt(carrito.total) }}
        </div>

        <button
          class="btn btn-success"
          style="width:100%; padding: 14px; font-size:15px; font-weight:700; border-radius: 10px; margin-top:10px"
          :disabled="carrito.items.length === 0 || carrito.cargando"
          @click="abrirConfirmar"
        >
          <div v-if="carrito.cargando" class="spinner" style="width:16px;height:16px"></div>
          Confirmar Venta
        </button>
      </div>
    </div>

    <!-- Modal Confirmar Venta -->
    <div v-if="modalConfirmar" class="modal-backdrop" @click.self="modalConfirmar=false">
      <div class="modal">
        <div class="modal-header">
          <span class="modal-title">Confirmar Venta</span>
          <button class="btn btn-ghost btn-sm" @click="modalConfirmar=false">✕</button>
        </div>

        <!-- Resumen -->
        <div class="resumen-venta">
          <div v-for="item in carrito.items" :key="item.producto_id" class="resumen-row">
            <span>{{ item.nombre }}</span>
            <span>{{ item.cantidad }}x</span>
            <span>Bs {{ fmt(item.cantidad * item.precio_unitario) }}</span>
          </div>
        </div>

        <div class="cart-total" style="margin: 16px 0">
          TOTAL: Bs {{ fmt(carrito.total) }}
        </div>

        <div class="form-group">
          <label class="form-label">Método de Pago</label>
          <div style="display:grid; grid-template-columns:1fr 1fr; gap:10px">
            <button
              class="metodo-btn"
              :class="{ active: metodoPago === 'efectivo' }"
              @click="metodoPago = 'efectivo'"
            ><Banknote :size="18" style="margin-right:6px" /> Efectivo</button>
            <button
              class="metodo-btn"
              :class="{ active: metodoPago === 'qr' }"
              @click="metodoPago = 'qr'"
            ><QrCode :size="18" style="margin-right:6px" /> QR</button>
          </div>
        </div>

        <div v-if="errorConfirmar" class="alert alert-danger">{{ errorConfirmar }}</div>

        <div style="display:flex; gap:8px; justify-content:flex-end; margin-top:16px">
          <button class="btn btn-secondary" @click="modalConfirmar=false">Cancelar</button>
          <button class="btn btn-success" @click="confirmarVenta" :disabled="!metodoPago || carrito.cargando" style="min-width:140px; font-size:14px">
            <div v-if="carrito.cargando" class="spinner" style="width:14px;height:14px"></div>
            <CheckCircle :size="16" style="margin-right:4px" /> Confirmar
          </button>
        </div>
      </div>
    </div>

    <!-- Modal éxito de venta -->
    <div v-if="ventaCompletada" class="modal-backdrop">
      <div class="modal" style="text-align:center">
        <div style="margin-bottom:12px"><CheckCircle2 :size="56" color="var(--color-success)" /></div>
        <div style="font-size:20px; font-weight:800; margin-bottom:8px; color:var(--color-success)">¡Venta Completada!</div>
        <div style="font-size:14px; color:var(--color-muted); margin-bottom:4px">Venta #{{ ventaCompletada.venta.id }}</div>
        <div style="font-size:28px; font-weight:800; color:var(--color-accent); margin: 12px 0">
          Bs {{ fmt(ventaCompletada.venta.total) }}
        </div>
        <div class="badge" :class="ventaCompletada.venta.tipo === 'sin_stock' ? 'badge-red' : 'badge-green'" style="margin-bottom:16px; font-size:12px; display:flex; align-items:center; justify-content:center; gap:4px">
          <AlertTriangle v-if="ventaCompletada.venta.tipo === 'sin_stock'" :size="12" />
          <Check v-else :size="12" />
          {{ ventaCompletada.venta.tipo === 'sin_stock' ? 'Sin stock registrada' : 'Con stock' }}
        </div>
        <div style="font-size:12px; color:var(--color-muted); margin-bottom:20px">
          Método: {{ ventaCompletada.venta.metodo_pago }}
          · Recibo: {{ ventaCompletada.recibo?.codigo_qr || '' }}
        </div>
        <button class="btn btn-primary" style="width:100%; margin-bottom:8px; display:flex; align-items:center; justify-content:center; gap:6px" @click="imprimirTicket(ventaCompletada)">
          <Printer :size="15" /> Imprimir Ticket
        </button>
        <button class="btn btn-ghost" style="width:100%; color:var(--color-muted)" @click="ventaCompletada = null; focusBusqueda()">
          Nueva Venta
        </button>
      </div>
    </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, onUnmounted, nextTick } from 'vue'
import { useToast } from '@/composables/useToast'
import {
  Banknote,
  QrCode,
  CheckCircle,
  CheckCircle2,
  AlertTriangle,
  Check,
  Printer,
  Search,
  Sparkles,
  ImageOff,
  Plus,
  X,
} from 'lucide-vue-next'
import { productos as productosApi } from '@/api/productos'
import { useCarritoStore } from '@/stores/carrito'
import { useCajaStore } from '@/stores/caja'

const carrito = useCarritoStore()
const cajaStore = useCajaStore()
const toast = useToast()
const query = ref('')
const resultados = ref([])
const buscando = ref(false)
const indiceSeleccionado = ref(0)
const inputBusqueda = ref(null)
const mensajeExito = ref('')
const mensajeError = ref('')
const modalConfirmar = ref(false)
const metodoPago = ref('efectivo')
const errorConfirmar = ref('')
const ventaCompletada = ref(null)
const productoConSugerencias = ref(null)
const alternativas = ref([])
const cargandoAlternativas = ref(false)

let buscarTimer = null
const alternativasCache = new Map()

function fmt(n) {
  return Number(n || 0).toFixed(2)
}
function stockBadge(p) {
  if (p.stock === 0) return 'badge badge-red'
  if (p.stock <= p.stock_minimo) return 'badge badge-yellow'
  return 'badge badge-green'
}

async function buscar() {
  if (buscarTimer) clearTimeout(buscarTimer)
  if (!query.value.trim()) {
    resultados.value = []
    return
  }
  buscarTimer = setTimeout(async () => {
    buscando.value = true
    try {
      const res = await productosApi.listar({ buscar: query.value, limit: 12 })
      resultados.value = res.data
      indiceSeleccionado.value = 0
      const primeroConAlt = res.data.find(p => p.stock === 0 && p.alternativa_ids?.length)
        || res.data.find(p => p.alternativa_ids?.length)
      if (primeroConAlt) {
        cargarAlternativasPara(primeroConAlt)
      }
    } catch (e) {
      resultados.value = []
    } finally {
      buscando.value = false
    }
  }, 200)
}

function moverSeleccion(delta) {
  if (resultados.value.length === 0) return
  const next = (indiceSeleccionado.value + delta + resultados.value.length) % resultados.value.length
  indiceSeleccionado.value = next
  const actual = resultados.value[next]
  if (actual?.alternativa_ids?.length) {
    cargarAlternativasPara(actual)
  }
}

async function cargarAlternativasPara(producto, forzar = false) {
  if (!producto?.id) return
  if (!forzar && !producto.alternativa_ids?.length) return
  if (productoConSugerencias.value?.id === producto.id && alternativas.value.length > 0 && !forzar) {
    return
  }

  productoConSugerencias.value = producto
  if (alternativasCache.has(producto.id) && !forzar) {
    alternativas.value = alternativasCache.get(producto.id)
    return
  }

  cargandoAlternativas.value = true
  try {
    const res = await productosApi.alternativas(producto.id)
    alternativas.value = res.data || []
    alternativasCache.set(producto.id, alternativas.value)
  } catch (e) {
    alternativas.value = []
  } finally {
    cargandoAlternativas.value = false
  }
}

function cerrarSugerencias() {
  productoConSugerencias.value = null
  alternativas.value = []
}

function seleccionarPrimero() {
  if (resultados.value.length > 0) {
    agregarAlCarrito(resultados.value[indiceSeleccionado.value])
  }
}

async function agregarAlCarrito(producto) {
  mensajeError.value = ''
  try {
    await carrito.agregarItem(producto, 1)
    mensajeExito.value = `Agregado: ${producto.nombre}`
    if (producto.stock === 0 && producto.alternativa_ids?.length) {
      cargarAlternativasPara(producto)
    }
    query.value = ''
    resultados.value = []
    setTimeout(() => { mensajeExito.value = '' }, 2000)
    focusBusqueda()
  } catch (e) {
    mensajeError.value = e.message
    setTimeout(() => { mensajeError.value = '' }, 3000)
  }
}

async function cambiarCantidad(item, delta) {
  try {
    await carrito.actualizarCantidad(item.producto_id, item.cantidad + delta)
  } catch (e) {
    mensajeError.value = e.message
    setTimeout(() => { mensajeError.value = '' }, 3000)
  }
}

async function setearCantidad(item, nuevaCantidad) {
  if (isNaN(nuevaCantidad) || nuevaCantidad < 1) return
  try {
    await carrito.actualizarCantidad(item.producto_id, nuevaCantidad)
  } catch (e) {
    mensajeError.value = e.message
    setTimeout(() => { mensajeError.value = '' }, 3000)
  }
}

async function limpiarCarrito() {
  if (!confirm('¿Limpiar el carrito?')) return
  carrito.limpiar()
}

function abrirConfirmar() {
  errorConfirmar.value = ''
  metodoPago.value = 'efectivo'
  modalConfirmar.value = true
}

async function confirmarVenta() {
  if (!metodoPago.value) return
  errorConfirmar.value = ''
  const itemsSnapshot = carrito.items.map(i => ({
    nombre: i.nombre,
    cantidad: i.cantidad,
    precio_unitario: i.precio_unitario,
    subtotal: i.cantidad * i.precio_unitario,
  }))
  try {
    const resultado = await carrito.confirmarVenta(metodoPago.value)
    modalConfirmar.value = false
    ventaCompletada.value = { ...resultado, itemsSnapshot }
    toast.success(`Venta #${resultado.venta.id} registrada`)
  } catch (e) {
    errorConfirmar.value = e.message
    toast.error(e.message)
  }
}

function imprimirTicket(datos) {
  const items = datos.itemsSnapshot || []
  const filasItems = items.length > 0
    ? items.map(i => `
        <div class="item">
          <div class="item-name">${i.nombre}</div>
          <div class="row"><span>${i.cantidad} x Bs ${fmt(i.precio_unitario)}</span><span>Bs ${fmt(i.subtotal)}</span></div>
        </div>
      `).join('')
    : ''
  const lineas = datos.recibo
    ? `<p style="font-family:monospace; font-size:11px; color:#555; text-align:center">Recibo: ${datos.recibo.codigo_qr}</p>` : ''
  const html = `
    <html><head><title>Ticket #${datos.venta.id}</title><style>
      body { font-family: monospace; font-size: 12px; max-width: 300px; margin: auto; padding: 14px }
      h2 { text-align:center; margin:0 0 4px } hr { border:none; border-top:1px dashed #666; margin:8px 0 }
      .row { display:flex; justify-content:space-between; gap:8px }
      .item { margin: 5px 0 }
      .item-name { font-weight: bold }
      .total { font-size:16px; font-weight:bold; border-top:2px solid #000; margin-top:8px; padding-top:8px }
    </style></head><body>
      <h2>TRUENO MOTORS</h2>
      <p style="text-align:center;margin:0 0 8px">Uyuni, Bolivia · ${new Date().toLocaleString('es-BO')}</p>
      <hr/>
      <div class="row"><b>Venta #${datos.venta.id}</b><span>${String(datos.venta.metodo_pago).toUpperCase()}</span></div>
      ${filasItems ? `<hr/>${filasItems}` : ''}
      <hr/>
      ${lineas}
      <div class="row total"><span>TOTAL</span><span>Bs ${Number(datos.venta.total).toFixed(2)}</span></div>
      <p style="text-align:center;margin-top:14px;font-size:11px">Gracias por su compra</p>
    </body></html>`
  const w = window.open('', '_blank', 'width=340,height=520')
  if (!w) {
    toast.warning('Permite ventanas emergentes para imprimir el ticket')
    return
  }
  w.document.write(html)
  w.document.close()
  w.print()
}

function handleShortcuts(e) {
  if (e.key === 'F2') {
    e.preventDefault()
    focusBusqueda()
  } else if (e.key === 'F8') {
    if (cajaStore.abierta && carrito.items.length > 0 && !modalConfirmar.value && !ventaCompletada.value) {
      e.preventDefault()
      abrirConfirmar()
    }
  } else if (e.key === 'Escape') {
    if (modalConfirmar.value) modalConfirmar.value = false
    else if (ventaCompletada.value) {
      ventaCompletada.value = null
      focusBusqueda()
    }
  }
}

function focusBusqueda() {
  nextTick(() => inputBusqueda.value?.focus())
}

onMounted(() => {
  focusBusqueda()
  window.addEventListener('keydown', handleShortcuts)
})
onUnmounted(() => {
  window.removeEventListener('keydown', handleShortcuts)
})
</script>

<style scoped>
.pos-wrapper {
  display: grid;
  grid-template-columns: 1fr 400px;
  gap: 20px;
  height: calc(100vh - 56px);
  overflow: hidden;
}

.cart-tabs {
  display: flex;
  overflow-x: auto;
  gap: 6px;
  margin-bottom: 14px;
  min-height: 38px;
  border-bottom: 1px solid var(--color-border);
  padding-bottom: 10px;
}
.cart-tabs::-webkit-scrollbar { height: 4px; }
.cart-tabs::-webkit-scrollbar-thumb { background: var(--color-border); border-radius: 4px; }

.cart-tab {
  display: flex;
  align-items: center;
  background: var(--color-surface-2);
  border: 1px solid var(--color-border);
  color: var(--color-text);
  padding: 6px 14px;
  border-radius: 8px;
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
  white-space: nowrap;
  transition: all 0.15s;
}
.cart-tab:hover { background: var(--color-border); }
.cart-tab.active {
  background: rgba(46, 204, 64, 0.14);
  border-color: var(--color-accent);
  color: var(--color-accent-2);
  box-shadow: 0 0 0 1px var(--color-accent);
}
.new-tab {
  border-style: dashed;
  color: var(--color-muted);
  background: transparent;
}
.new-tab:hover {
  border-color: var(--color-accent);
  color: var(--color-accent);
}
.close-tab {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  margin-left: 8px;
  width: 18px;
  height: 18px;
  border-radius: 50%;
  font-size: 10px;
  color: var(--color-muted);
}
.close-tab:hover {
  background: var(--color-danger);
  color: #fff;
}

.pos-left {
  overflow-y: auto;
  padding-right: 4px;
}

.pos-right {
  display: flex;
  flex-direction: column;
  background: var(--color-surface);
  border: 1px solid var(--color-border);
  border-radius: 12px;
  padding: 16px;
  overflow: hidden;
}

.pos-search-container {
  position: relative;
}
.pos-search-icon {
  position: absolute;
  left: 16px;
  top: 50%;
  transform: translateY(-50%);
  color: var(--color-accent);
  pointer-events: none;
}

.resultados-lista {
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.resultado-item {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 10px 14px;
  background: var(--color-surface);
  border: 1px solid var(--color-border);
  border-radius: 10px;
  cursor: pointer;
  transition: all 0.12s;
}
.resultado-item:hover, .resultado-selected {
  border-color: var(--color-accent);
  background: rgba(46, 204, 64, 0.08);
}
.resultado-agotado {
  border-left: 3px solid var(--color-danger);
}
.resultado-meta {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 11px;
  color: var(--color-muted);
  margin-top: 2px;
  flex-wrap: wrap;
}
.resultado-cat {
  opacity: 0.85;
}
.sug-trigger {
  border: none;
  cursor: pointer;
  padding: 1px 7px;
  font-size: 10px;
}

.sugerencias-panel {
  margin-top: 16px;
  padding: 14px;
  border-radius: 12px;
  border: 1px solid rgba(245, 158, 11, 0.35);
  background: rgba(245, 158, 11, 0.06);
}
.sugerencias-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  margin-bottom: 12px;
}
.sugerencias-title {
  font-size: 13px;
  font-weight: 700;
  color: #fbbf24;
}
.sugerencias-sub {
  font-size: 11px;
  color: var(--color-muted);
}
.sugerencias-loading {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 12px;
  color: var(--color-muted);
  padding: 8px 0;
}
.sugerencias-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(230px, 1fr));
  gap: 10px;
}
.sugerencia-card {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 10px;
  border-radius: 10px;
  background: var(--color-surface);
  border: 1px solid var(--color-border);
}
.sugerencia-name {
  font-size: 12px;
  font-weight: 600;
  color: var(--color-text);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.sugerencia-meta {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 11px;
  color: var(--color-muted);
  margin-top: 3px;
}
.sugerencia-price {
  font-size: 12px;
  font-weight: 700;
  color: var(--color-accent-2);
}

.carrito-lista {
  flex: 1;
  overflow-y: auto;
  min-height: 0;
  margin-bottom: 12px;
}

.carrito-footer {
  flex-shrink: 0;
}

/* Selector de nivel de precio */
.price-level-btn {
  background: var(--color-surface-2);
  border: 1px solid var(--color-border);
  border-radius: 4px;
  color: var(--color-muted);
  cursor: pointer;
  font-size: 10px;
  font-weight: 700;
  padding: 2px 6px;
  transition: all 0.12s;
  letter-spacing: 0.03em;
}
.price-level-btn:hover {
  border-color: var(--color-accent);
  color: var(--color-accent);
}
.price-level-btn.active {
  background: rgba(46, 204, 64, 0.15);
  border-color: var(--color-accent);
  color: var(--color-accent);
}

.qty-control {
  display: flex;
  align-items: center;
  background: var(--color-surface-2);
  border: 1px solid var(--color-border);
  border-radius: 6px;
  overflow: hidden;
}
.qty-btn {
  background: none;
  border: none;
  color: var(--color-text);
  cursor: pointer;
  width: 28px;
  height: 28px;
  font-size: 16px;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: background 0.1s;
}
.qty-btn:hover { background: var(--color-border); }
.qty-input {
  width: 42px;
  background: none;
  border: none;
  color: var(--color-text);
  font-size: 13px;
  font-weight: 700;
  text-align: center;
  padding: 0;
  outline: none;
  -moz-appearance: textfield;
}
.qty-input::-webkit-outer-spin-button,
.qty-input::-webkit-inner-spin-button { -webkit-appearance: none; margin: 0; }

.resumen-venta {
  max-height: 200px;
  overflow-y: auto;
  border: 1px solid var(--color-border);
  border-radius: 8px;
  padding: 8px;
  margin-bottom: 8px;
}
.resumen-row {
  display: flex;
  justify-content: space-between;
  gap: 10px;
  padding: 5px 0;
  font-size: 12px;
  border-bottom: 1px solid var(--color-border);
  color: var(--color-text);
}
.resumen-row:last-child { border-bottom: none; }

.metodo-btn {
  padding: 12px;
  border: 2px solid var(--color-border);
  border-radius: 8px;
  background: var(--color-surface-2);
  color: var(--color-text);
  font-size: 14px;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.15s;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
}
.metodo-btn:hover { border-color: var(--color-accent); }
.metodo-btn.active {
  border-color: var(--color-success);
  background: rgba(34,197,94,0.1);
  color: var(--color-success);
}

@media (max-width: 960px) {
  .pos-wrapper {
    grid-template-columns: 1fr;
    height: auto;
    overflow: visible;
  }
  .pos-right {
    min-height: 360px;
  }
}
</style>
