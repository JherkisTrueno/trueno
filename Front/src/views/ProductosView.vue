<template>
  <div>
    <div class="page-header">
      <div class="header-row">
        <div>
          <h1 class="page-title">Productos e Inventario</h1>
          <p class="page-subtitle">
            Gestiona stock, precios, imágenes y alternativas compatibles · {{ totalProductos }} registrados
          </p>
        </div>
        <button class="btn btn-primary" @click="abrirCrear">
          <Plus :size="16" /> Nuevo Producto
        </button>
      </div>
    </div>

    <!-- Filtros -->
    <div class="card filtros-card">
      <div class="filtros-grid">
        <div class="search-wrap">
          <Search :size="15" class="search-icon" />
          <input
            v-model="buscar"
            class="input search-input"
            placeholder="Buscar por nombre, código o categoría..."
            autofocus
          />
        </div>
        <select v-model="filtroCategoria" class="input">
          <option value="">Todas las categorías</option>
          <option v-for="cat in categoriasDisponibles" :key="cat" :value="cat">{{ cat }}</option>
        </select>
        <select v-model="filtroStock" class="input">
          <option value="">Todo el stock</option>
          <option value="normal">Stock normal</option>
          <option value="bajo">Bajo mínimo</option>
          <option value="cero">Sin stock</option>
        </select>
        <select v-model="filtroImagen" class="input">
          <option value="">Todas las fotos</option>
          <option value="sin">Sin imagen</option>
          <option value="con">Con imagen</option>
        </select>
        <select v-model="filtroEstado" class="input">
          <option value="activos">Solo activos</option>
          <option value="inactivos">Descontinuados</option>
          <option value="todos">Todos</option>
        </select>
      </div>
      <div class="filtros-summary">
        <span>Mostrando <strong>{{ productosFiltrados.length }}</strong> producto(s)</span>
        <button
          v-if="hayFiltrosActivos"
          class="btn btn-ghost btn-sm"
          @click="limpiarFiltros"
        >
          Limpiar filtros
        </button>
      </div>
    </div>

    <!-- Tabla -->
    <div v-if="cargando" class="loading-center">
      <div class="spinner"></div>
      <span>Cargando inventario...</span>
    </div>

    <div v-else-if="productosFiltrados.length === 0" class="card empty-products-card">
      <div class="empty-products-icon">
        <Package :size="28" />
      </div>
      <div class="empty-products-title">
        {{ hayFiltrosActivos ? 'Sin resultados para estos filtros' : 'Aún no hay productos registrados' }}
      </div>
      <p class="empty-products-sub">
        {{
          hayFiltrosActivos
            ? 'Prueba cambiando el texto de búsqueda o limpia los filtros activos.'
            : 'Crea tu primer repuesto o accesorio con stock, precios e imagen.'
        }}
      </p>
      <div class="empty-products-actions">
        <button v-if="hayFiltrosActivos" class="btn btn-secondary" @click="limpiarFiltros">
          Limpiar filtros
        </button>
        <button class="btn btn-primary" @click="abrirCrear">
          <Plus :size="15" /> Nuevo Producto
        </button>
      </div>
    </div>

    <div v-else class="table-wrapper">
      <table>
        <thead>
          <tr>
            <th>Producto</th>
            <th>Categoría</th>
            <th>Stock Tienda</th>
            <th>Bodega</th>
            <th>Precio 1</th>
            <th>Alternativas</th>
            <th>Estado</th>
            <th style="text-align:right">Acciones</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="p in productosFiltrados" :key="p.id">
            <td>
              <button type="button" class="prod-cell-btn" @click="abrirDetalle(p)" title="Ver detalle del producto">
                <img
                  v-if="p.imagen_url"
                  :src="p.imagen_url"
                  :alt="p.nombre"
                  class="product-thumb"
                />
                <div v-else class="product-thumb-placeholder">
                  <ImageOff :size="15" />
                </div>
                <div style="min-width:0; text-align:left">
                  <div class="prod-name">{{ p.nombre }}</div>
                  <div class="prod-meta">
                    <span class="badge badge-gray">{{ p.codigo }}</span>
                    <span v-if="p.ventas_sin_stock > 0" class="badge badge-red">
                      Sin stock: {{ p.ventas_sin_stock }}x
                    </span>
                  </div>
                </div>
              </button>
            </td>
            <td>
              <span class="badge badge-gray">{{ p.categoria || 'General' }}</span>
            </td>
            <td>
              <div class="stock-cell">
                <span :class="stockBadgeClass(p)">
                  <span class="stock-dot" :class="stockDotClass(p)"></span>
                  {{ p.stock }}
                </span>
                <span class="stock-min">mín. {{ p.stock_minimo }}</span>
              </div>
            </td>
            <td>
              <span class="badge badge-cyan">{{ p.stock_bodega || 0 }}</span>
            </td>
            <td>
              <div class="price-main">Bs {{ fmt(p.precio1) }}</div>
              <div v-if="p.precio2 || p.precio3 || p.precio4" class="price-alt">
                {{ p.precio2 ? fmt(p.precio2) : '-' }} |
                {{ p.precio3 ? fmt(p.precio3) : '-' }} |
                {{ p.precio4 ? fmt(p.precio4) : '-' }}
              </div>
            </td>
            <td>
              <button
                v-if="p.alternativa_ids && p.alternativa_ids.length > 0"
                class="badge badge-amber alt-count-btn"
                :title="`Ver/editar ${p.alternativa_ids.length} sugerencia(s) compatible(s)`"
                @click="abrirEditar(p, 'alternativas')"
              >
                <Sparkles :size="11" /> {{ p.alternativa_ids.length }}
              </button>
              <button
                v-else
                class="btn btn-ghost btn-sm add-alt-link"
                title="Agregar productos alternativos compatibles"
                @click="abrirEditar(p, 'alternativas')"
              >
                + Sugerir
              </button>
            </td>
            <td>
              <span :class="p.activo ? 'badge badge-green' : 'badge badge-gray'">
                {{ p.activo ? 'Activo' : 'Inactivo' }}
              </span>
            </td>
            <td>
              <div class="actions-cell">
                <button class="btn btn-ghost btn-sm" title="Editar" @click="abrirEditar(p)">
                  <Pencil :size="14" />
                </button>
                <button class="btn btn-ghost btn-sm" title="Ingresar stock" @click="abrirIngreso(p)" style="color:var(--color-success)">
                  <PackagePlus :size="14" />
                </button>
                <button class="btn btn-ghost btn-sm" title="Ajustar stock" @click="abrirAjuste(p)" style="color:var(--color-warning)">
                  <SlidersHorizontal :size="14" />
                </button>
                <button class="btn btn-ghost btn-sm" title="Mover bodega a tienda" @click="abrirMoverBodega(p)" style="color:var(--color-accent)">
                  <ArrowLeftRight :size="14" />
                </button>
                <button class="btn btn-ghost btn-sm" title="Historial" @click="abrirHistorial(p)">
                  <ClipboardList :size="14" />
                </button>
                <button
                  v-if="p.activo"
                  class="btn btn-ghost btn-sm"
                  title="Descontinuar"
                  @click="descontinuar(p)"
                  style="color:var(--color-danger)"
                >
                  <Ban :size="14" />
                </button>
                <button
                  v-else
                  class="btn btn-ghost btn-sm"
                  title="Reactivar"
                  @click="reactivar(p)"
                  style="color:var(--color-success)"
                >
                  <RotateCcw :size="14" />
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Drawer Detalle de Producto -->
    <transition name="fade">
      <div v-if="productoDetalle" class="drawer-backdrop" @click.self="productoDetalle = null">
        <aside class="detail-drawer" role="dialog" aria-label="Detalle de producto">
          <div class="modal-header">
            <span class="modal-title">Detalle del Producto</span>
            <button type="button" class="btn btn-ghost btn-sm" @click="productoDetalle = null">
              <X :size="16" />
            </button>
          </div>

          <div class="drawer-hero">
            <img
              v-if="productoDetalle.imagen_url"
              :src="productoDetalle.imagen_url"
              :alt="productoDetalle.nombre"
              class="drawer-img"
            />
            <div v-else class="drawer-img-empty">
              <ImageOff :size="32" />
              <span>Sin fotografía</span>
            </div>
          </div>

          <div style="margin-bottom:14px">
            <div class="prod-meta" style="margin-bottom:6px">
              <span class="badge badge-gray">{{ productoDetalle.codigo }}</span>
              <span class="badge badge-blue">{{ productoDetalle.categoria || 'General' }}</span>
              <span :class="productoDetalle.activo ? 'badge badge-green' : 'badge badge-gray'">
                {{ productoDetalle.activo ? 'Activo' : 'Descontinuado' }}
              </span>
            </div>
            <h2 class="drawer-name">{{ productoDetalle.nombre }}</h2>
            <p v-if="productoDetalle.descripcion" class="helper-text" style="margin-top:4px">
              {{ productoDetalle.descripcion }}
            </p>
          </div>

          <div class="drawer-stats">
            <div class="drawer-stat">
              <span class="form-label">Tienda</span>
              <strong :style="{ color: productoDetalle.stock === 0 ? 'var(--color-danger)' : 'var(--color-accent-2)' }">
                {{ productoDetalle.stock }} uds
              </strong>
              <span class="stock-min">mín. {{ productoDetalle.stock_minimo }}</span>
            </div>
            <div class="drawer-stat">
              <span class="form-label">Bodega</span>
              <strong style="color:var(--color-info)">{{ productoDetalle.stock_bodega || 0 }} uds</strong>
              <span class="stock-min">respaldo</span>
            </div>
          </div>

          <div class="drawer-prices">
            <div class="form-label">Escalas de precio (Bs)</div>
            <div class="drawer-price-grid">
              <div><span>P1</span><strong>{{ fmt(productoDetalle.precio1) }}</strong></div>
              <div><span>P2</span><strong>{{ productoDetalle.precio2 ? fmt(productoDetalle.precio2) : '—' }}</strong></div>
              <div><span>P3</span><strong>{{ productoDetalle.precio3 ? fmt(productoDetalle.precio3) : '—' }}</strong></div>
              <div><span>P4</span><strong>{{ productoDetalle.precio4 ? fmt(productoDetalle.precio4) : '—' }}</strong></div>
            </div>
          </div>

          <div v-if="productoDetalle.alternativa_ids?.length" class="drawer-alts">
            <div class="form-label">Alternativas compatibles ({{ productoDetalle.alternativa_ids.length }})</div>
            <div class="alt-chips">
              <span v-for="alt in detalleAlternativas" :key="alt.id" class="alt-chip">
                <span>{{ alt.nombre }}</span>
                <span class="alt-chip-stock" :class="alt.stock > 0 ? 'ok' : 'empty'">{{ alt.stock }} uds</span>
              </span>
            </div>
          </div>

          <div class="drawer-actions">
            <button class="btn btn-primary" @click="abrirEditarDesdeDetalle(productoDetalle)">
              <Pencil :size="14" /> Editar
            </button>
            <button class="btn btn-success" @click="modalIngreso = productoDetalle; ingresoForm = { cantidad: 1, motivo: 'compra', ubicacion: 'tienda' }; productoDetalle = null">
              <PackagePlus :size="14" /> Ingresar stock
            </button>
            <button class="btn btn-secondary" @click="abrirHistorial(productoDetalle); productoDetalle = null">
              <ClipboardList :size="14" /> Historial
            </button>
          </div>
        </aside>
      </div>
    </transition>

    <!-- Modal Crear/Editar -->
    <div v-if="modalForm" class="modal-backdrop" @click.self="modalForm=null">
      <div class="modal modal-lg">
        <div class="modal-header">
          <span class="modal-title">{{ modalForm.id ? 'Editar Producto' : 'Nuevo Producto' }}</span>
          <button class="btn btn-ghost btn-sm" @click="modalForm=null">
            <X :size="16" />
          </button>
        </div>

        <form @submit.prevent="guardarProducto">
          <div class="modal-tabs">
            <button
              type="button"
              class="modal-tab"
              :class="{ active: tabForm === 'general' }"
              @click="tabForm = 'general'"
            >
              General
            </button>
            <button
              type="button"
              class="modal-tab"
              :class="{ active: tabForm === 'bodega' }"
              @click="tabForm = 'bodega'"
            >
              Bodega
            </button>
            <button
              type="button"
              class="modal-tab"
              :class="{ active: tabForm === 'alternativas' }"
              @click="tabForm = 'alternativas'"
            >
              Alternativas
              <span v-if="modalForm.alternativa_ids.length" class="tab-pill">
                {{ modalForm.alternativa_ids.length }}
              </span>
            </button>
          </div>

          <template v-if="tabForm === 'general'">
            <div class="form-row">
              <div class="form-group">
                <label class="form-label">Código *</label>
                <input v-model="modalForm.codigo" class="input" required placeholder="Ej: FOC-20W" />
              </div>
              <div class="form-group">
                <label class="form-label">Categoría</label>
                <input v-model="modalForm.categoria" class="input" list="categorias-list" placeholder="Ej: Iluminación" />
                <datalist id="categorias-list">
                  <option v-for="cat in categoriasDisponibles" :key="cat" :value="cat"></option>
                </datalist>
              </div>
            </div>
            <div class="form-group">
              <label class="form-label">Nombre *</label>
              <input v-model="modalForm.nombre" class="input" required placeholder="Ej: Foco LED 20W H4" />
            </div>
            <div class="form-group">
              <label class="form-label">Descripción</label>
              <input v-model="modalForm.descripcion" class="input" placeholder="Compatibilidad, marca, notas breves..." />
            </div>

            <div class="form-row">
              <div class="form-group">
                <label class="form-label">Precio 1 * (Bs)</label>
                <input v-model.number="modalForm.precio1" type="number" step="0.01" min="0.01" class="input" required />
              </div>
              <div class="form-group">
                <label class="form-label">Precio 2 (Bs)</label>
                <input v-model.number="modalForm.precio2" type="number" step="0.01" min="0" class="input" />
              </div>
              <div class="form-group">
                <label class="form-label">Precio 3 (Bs)</label>
                <input v-model.number="modalForm.precio3" type="number" step="0.01" min="0" class="input" />
              </div>
              <div class="form-group">
                <label class="form-label">Precio 4 (Bs)</label>
                <input v-model.number="modalForm.precio4" type="number" step="0.01" min="0" class="input" />
              </div>
            </div>

            <div class="form-row">
              <div class="form-group" v-if="!modalForm.id">
                <label class="form-label">Stock Inicial Tienda</label>
                <input v-model.number="modalForm.stock_inicial" type="number" min="0" class="input" />
              </div>
              <div class="form-group">
                <label class="form-label">Stock Mínimo</label>
                <input v-model.number="modalForm.stock_minimo" type="number" min="0" class="input" />
              </div>
            </div>

            <div class="form-row" style="align-items:start">
              <div class="form-group">
                <label class="form-label">URL de Imagen</label>
                <input v-model="modalForm.imagen_url" class="input" placeholder="https://..." />
                <label class="form-label" style="margin-top:10px">O subir archivo local</label>
                <input type="file" accept="image/png,image/jpeg,image/webp" class="input" @change="subirImagenLocal" />
              </div>
              <div v-if="modalForm.imagen_url" class="preview-box">
                <img :src="modalForm.imagen_url" alt="Vista previa" class="preview-img" />
              </div>
            </div>
          </template>

          <template v-else-if="tabForm === 'bodega'">
            <div class="form-group" v-if="modalForm.id">
              <label class="form-label">Stock Actual Bodega</label>
              <input v-model.number="modalForm.stock_bodega" type="number" min="0" class="input" />
            </div>
            <div class="form-group" v-else>
              <label class="form-label">Stock Inicial Bodega</label>
              <input v-model.number="modalForm.stock_bodega_inicial" type="number" min="0" class="input" />
            </div>
            <p class="helper-text">
              El stock de bodega no se descuenta en caja hasta que lo muevas a tienda usando el botón de traslado.
            </p>
          </template>

          <template v-else>
            <div class="alt-intro">
              <Sparkles :size="16" style="color:var(--color-accent); flex-shrink:0" />
              <div>
                <strong>Productos alternativos compatibles</strong>
                <div class="helper-text">
                  Si un cliente pide este ítem y no hay stock (ej: foco LED 20W), en el Punto de Venta aparecerán
                  estas sugerencias al costado (ej: foco LED 15W).
                </div>
              </div>
            </div>

            <div v-if="alternativasSeleccionadas.length > 0" class="alt-selected-box">
              <div class="form-label">Seleccionadas ({{ alternativasSeleccionadas.length }})</div>
              <div class="alt-chips">
                <span v-for="alt in alternativasSeleccionadas" :key="alt.id" class="alt-chip">
                  <span>{{ alt.nombre }}</span>
                  <span class="alt-chip-stock" :class="alt.stock > 0 ? 'ok' : 'empty'">
                    {{ alt.stock }} uds
                  </span>
                  <button type="button" class="alt-chip-remove" @click="quitarAlternativa(alt.id)">
                    <X :size="12" />
                  </button>
                </span>
              </div>
            </div>

            <div class="form-group">
              <label class="form-label">Buscar y agregar alternativa</label>
              <input
                v-model="busquedaAlternativa"
                class="input"
                placeholder="Buscar por nombre o código..."
              />
            </div>

            <div class="alt-candidates">
              <div v-if="candidatosAlternativas.length === 0" class="helper-text" style="padding:12px; text-align:center">
                No se encontraron productos disponibles para agregar.
              </div>
              <div
                v-for="cand in candidatosAlternativas"
                :key="cand.id"
                class="alt-candidate-row"
              >
                <div style="min-width:0; flex:1">
                  <div class="prod-name">{{ cand.nombre }}</div>
                  <div class="prod-meta">
                    <span class="badge badge-gray">{{ cand.codigo }}</span>
                    <span class="badge" :class="cand.stock > 0 ? 'badge-green' : 'badge-red'">
                      {{ cand.stock > 0 ? cand.stock + ' uds' : 'Sin stock' }}
                    </span>
                    <span style="color:var(--color-muted); font-size:11px">Bs {{ fmt(cand.precio1) }}</span>
                  </div>
                </div>
                <button type="button" class="btn btn-secondary btn-sm" @click="agregarAlternativa(cand.id)">
                  <Plus :size="13" /> Agregar
                </button>
              </div>
            </div>
          </template>

          <div v-if="errorModal" class="alert alert-danger" style="margin-top:12px">{{ errorModal }}</div>

          <div class="modal-footer">
            <button type="button" class="btn btn-secondary" @click="modalForm=null">Cancelar</button>
            <button type="submit" class="btn btn-primary" :disabled="guardando">
              <div v-if="guardando" class="spinner" style="width:14px;height:14px"></div>
              {{ modalForm.id ? 'Guardar Cambios' : 'Crear Producto' }}
            </button>
          </div>
        </form>
      </div>
    </div>

    <!-- Modal Ingreso Stock -->
    <div v-if="modalIngreso" class="modal-backdrop" @click.self="modalIngreso=null">
      <div class="modal">
        <div class="modal-header">
          <span class="modal-title">Ingresar Stock</span>
          <button class="btn btn-ghost btn-sm" @click="modalIngreso=null"><X :size="16" /></button>
        </div>
        <p class="helper-text" style="margin-bottom:16px">
          {{ modalIngreso.nombre }} · Stock tienda: <strong style="color:var(--color-accent)">{{ modalIngreso.stock }}</strong>
          · Bodega: <strong>{{ modalIngreso.stock_bodega || 0 }}</strong>
        </p>
        <div class="form-group">
          <label class="form-label">Cantidad a ingresar</label>
          <input v-model.number="ingresoForm.cantidad" type="number" min="1" class="input" autofocus />
        </div>
        <div class="form-group">
          <label class="form-label">Motivo</label>
          <select v-model="ingresoForm.motivo" class="input">
            <option value="compra">Compra</option>
            <option value="devolucion">Devolución</option>
            <option value="correccion">Corrección</option>
            <option v-if="ingresoForm.ubicacion === 'tienda'" value="bodega_a_tienda">Bodega a Tienda</option>
          </select>
        </div>
        <div class="form-group">
          <label class="form-label">Ubicación destino</label>
          <select v-model="ingresoForm.ubicacion" class="input" @change="ingresoForm.motivo === 'bodega_a_tienda' && ingresoForm.ubicacion === 'bodega' ? ingresoForm.motivo='compra' : null">
            <option value="tienda">Tienda</option>
            <option value="bodega">Bodega</option>
          </select>
        </div>
        <div v-if="errorModal" class="alert alert-danger">{{ errorModal }}</div>
        <div class="modal-footer">
          <button class="btn btn-secondary" @click="modalIngreso=null">Cancelar</button>
          <button class="btn btn-success" @click="confirmarIngreso" :disabled="guardando">
            <div v-if="guardando" class="spinner" style="width:14px;height:14px"></div>
            Ingresar
          </button>
        </div>
      </div>
    </div>

    <!-- Modal Ajuste Stock -->
    <div v-if="modalAjuste" class="modal-backdrop" @click.self="modalAjuste=null">
      <div class="modal">
        <div class="modal-header">
          <span class="modal-title">Ajuste Manual de Stock</span>
          <button class="btn btn-ghost btn-sm" @click="modalAjuste=null"><X :size="16" /></button>
        </div>
        <p class="helper-text" style="margin-bottom:16px">
          {{ modalAjuste.nombre }} · Stock tienda: <strong style="color:var(--color-warning)">{{ modalAjuste.stock }}</strong>
        </p>
        <div class="form-group">
          <label class="form-label">Nuevo stock real (inventario físico)</label>
          <input v-model.number="ajusteForm.nuevo_stock" type="number" min="0" class="input" autofocus />
        </div>
        <div class="form-group">
          <label class="form-label">Ubicación a ajustar</label>
          <select v-model="ajusteForm.ubicacion" class="input">
            <option value="tienda">Tienda</option>
            <option value="bodega">Bodega</option>
          </select>
        </div>
        <div v-if="errorModal" class="alert alert-danger">{{ errorModal }}</div>
        <div class="modal-footer">
          <button class="btn btn-secondary" @click="modalAjuste=null">Cancelar</button>
          <button class="btn btn-primary" @click="confirmarAjuste" :disabled="guardando">
            <div v-if="guardando" class="spinner" style="width:14px;height:14px"></div>
            Ajustar
          </button>
        </div>
      </div>
    </div>

    <!-- Modal Mover Bodega -> Tienda -->
    <div v-if="modalMoverBodega" class="modal-backdrop" @click.self="modalMoverBodega=null">
      <div class="modal">
        <div class="modal-header">
          <span class="modal-title">Mover de Bodega a Tienda</span>
          <button class="btn btn-ghost btn-sm" @click="modalMoverBodega=null"><X :size="16" /></button>
        </div>
        <p class="helper-text" style="margin-bottom:16px">
          {{ modalMoverBodega.nombre }} · Bodega actual: <strong>{{ modalMoverBodega.stock_bodega || 0 }}</strong>
        </p>
        <div class="form-group">
          <label class="form-label">Cantidad a trasladar</label>
          <input v-model.number="moverBodegaForm.cantidad" type="number" min="1" class="input" autofocus />
        </div>
        <div v-if="errorModal" class="alert alert-danger">{{ errorModal }}</div>
        <div class="modal-footer">
          <button class="btn btn-secondary" @click="modalMoverBodega=null">Cancelar</button>
          <button class="btn btn-primary" @click="confirmarMoverBodega" :disabled="guardando">
            <div v-if="guardando" class="spinner" style="width:14px;height:14px"></div>
            Confirmar
          </button>
        </div>
      </div>
    </div>

    <!-- Modal Historial -->
    <div v-if="modalHistorial" class="modal-backdrop" @click.self="modalHistorial=null">
      <div class="modal modal-lg">
        <div class="modal-header">
          <span class="modal-title">Historial de Movimientos</span>
          <button class="btn btn-ghost btn-sm" @click="modalHistorial=null"><X :size="16" /></button>
        </div>
        <p class="helper-text" style="margin-bottom:16px">{{ modalHistorial.nombre }}</p>
        <div v-if="historialCargando" class="loading-center"><div class="spinner"></div></div>
        <div v-else class="table-wrapper" style="max-height: 400px; overflow-y: auto;">
          <table>
            <thead>
              <tr>
                <th>Fecha</th>
                <th>Tipo</th>
                <th>Motivo</th>
                <th>Cantidad</th>
              </tr>
            </thead>
            <tbody>
              <tr v-if="historialData.length === 0">
                <td colspan="4" class="empty-state">Sin movimientos</td>
              </tr>
              <tr v-for="m in historialData" :key="m.id">
                <td style="white-space:nowrap; font-size:12px">{{ fmtFecha(m.fecha) }}</td>
                <td><span :class="tipoMovBadge(m.tipo)">{{ m.tipo }}</span></td>
                <td style="font-size:12px; text-transform:capitalize">{{ m.motivo }}</td>
                <td style="font-weight:700" :style="m.tipo === 'salida' ? 'color:var(--color-danger)' : 'color:var(--color-success)'">
                  {{ m.tipo === 'salida' ? '-' : '+' }}{{ m.cantidad }}
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute } from 'vue-router'
import {
  Plus,
  Search,
  Package,
  ImageOff,
  Sparkles,
  Pencil,
  PackagePlus,
  SlidersHorizontal,
  ArrowLeftRight,
  ClipboardList,
  Ban,
  RotateCcw,
  X,
} from 'lucide-vue-next'
import { productos as productosApi } from '@/api/productos'
import { useToast } from '@/composables/useToast'
import { compressImageForCatalog } from '@/utils/compressImage'

const route = useRoute()
const toast = useToast()

const lista = ref([])
const cargando = ref(true)
const buscar = ref('')
const filtroCategoria = ref('')
const filtroStock = ref('')
const filtroImagen = ref('')
const filtroEstado = ref('activos')
const totalProductos = ref(0)
const categoriasDisponibles = ref([])
const productoDetalle = ref(null)

const modalForm = ref(null)
const modalIngreso = ref(null)
const modalAjuste = ref(null)
const modalMoverBodega = ref(null)
const modalHistorial = ref(null)
const historialData = ref([])
const historialCargando = ref(false)
const guardando = ref(false)
const errorModal = ref('')
const ingresoForm = ref({ cantidad: 1, motivo: 'compra', ubicacion: 'tienda' })
const ajusteForm = ref({ nuevo_stock: 0, ubicacion: 'tienda' })
const moverBodegaForm = ref({ cantidad: 1 })
const tabForm = ref('general')
const busquedaAlternativa = ref('')

const hayFiltrosActivos = computed(() =>
  Boolean(
    buscar.value ||
    filtroCategoria.value ||
    filtroStock.value ||
    filtroImagen.value ||
    filtroEstado.value !== 'activos'
  )
)

function limpiarFiltros() {
  buscar.value = ''
  filtroCategoria.value = ''
  filtroStock.value = ''
  filtroImagen.value = ''
  filtroEstado.value = 'activos'
}

const detalleAlternativas = computed(() => {
  if (!productoDetalle.value?.alternativa_ids?.length) return []
  const byId = new Map(lista.value.map(p => [p.id, p]))
  return productoDetalle.value.alternativa_ids.map(id => byId.get(id)).filter(Boolean)
})

function abrirDetalle(p) {
  productoDetalle.value = p
}

function abrirEditarDesdeDetalle(p) {
  productoDetalle.value = null
  abrirEditar(p)
}

const productosFiltrados = computed(() => {
  let result = lista.value
  if (buscar.value) {
    const q = buscar.value.toLowerCase()
    result = result.filter(p =>
      p.nombre.toLowerCase().includes(q) ||
      p.codigo.toLowerCase().includes(q) ||
      (p.categoria || '').toLowerCase().includes(q)
    )
  }
  if (filtroCategoria.value) {
    result = result.filter(p => (p.categoria || '') === filtroCategoria.value)
  }
  if (filtroStock.value === 'normal') {
    result = result.filter(p => p.stock > p.stock_minimo)
  } else if (filtroStock.value === 'bajo') {
    result = result.filter(p => p.stock > 0 && p.stock <= p.stock_minimo)
  } else if (filtroStock.value === 'cero') {
    result = result.filter(p => p.stock === 0)
  }
  if (filtroImagen.value === 'sin') {
    result = result.filter(p => !p.imagen_url || !p.imagen_url.trim())
  } else if (filtroImagen.value === 'con') {
    result = result.filter(p => Boolean(p.imagen_url && p.imagen_url.trim()))
  }

  if (filtroEstado.value === 'activos') {
    result = result.filter(p => p.activo === true)
  } else if (filtroEstado.value === 'inactivos') {
    result = result.filter(p => p.activo === false)
  }

  return result
})

const alternativasSeleccionadas = computed(() => {
  if (!modalForm.value?.alternativa_ids?.length) return []
  const byId = new Map(lista.value.map(p => [p.id, p]))
  return modalForm.value.alternativa_ids
    .map(id => byId.get(id))
    .filter(Boolean)
})

const candidatosAlternativas = computed(() => {
  if (!modalForm.value) return []
  const seleccionadas = new Set(modalForm.value.alternativa_ids || [])
  const selfId = modalForm.value.id
  const q = busquedaAlternativa.value.trim().toLowerCase()

  return lista.value
    .filter(p => p.activo && p.id !== selfId && !seleccionadas.has(p.id))
    .filter(p => !q || p.nombre.toLowerCase().includes(q) || p.codigo.toLowerCase().includes(q))
    .slice(0, 20)
})

function agregarAlternativa(id) {
  if (!modalForm.value) return
  if (!modalForm.value.alternativa_ids.includes(id)) {
    modalForm.value.alternativa_ids.push(id)
  }
}

function quitarAlternativa(id) {
  if (!modalForm.value) return
  modalForm.value.alternativa_ids = modalForm.value.alternativa_ids.filter(x => x !== id)
}

function stockBadgeClass(p) {
  if (p.stock === 0) return 'badge badge-red'
  if (p.stock <= p.stock_minimo) return 'badge badge-yellow'
  return 'badge badge-green'
}
function stockDotClass(p) {
  if (p.stock === 0) return 'dot-red'
  if (p.stock <= p.stock_minimo) return 'dot-yellow'
  return 'dot-green'
}
function tipoMovBadge(tipo) {
  if (tipo === 'ingreso') return 'badge badge-green'
  if (tipo === 'salida') return 'badge badge-red'
  return 'badge badge-yellow'
}
function fmt(n) {
  return Number(n || 0).toFixed(2)
}
function fmtFecha(f) {
  return new Date(f).toLocaleString('es-BO', { month: 'short', day: '2-digit', hour: '2-digit', minute: '2-digit' })
}

async function cargar() {
  cargando.value = true
  try {
    const res = await productosApi.listar({ solo_activos: false, limit: 500 })
    lista.value = res.data
    totalProductos.value = res.data.length
  } catch (e) {
    console.error(e)
  } finally {
    cargando.value = false
  }
}

async function cargarCategoriasDisponibles() {
  try {
    const res = await productosApi.categorias({ solo_activos: false })
    categoriasDisponibles.value = res.data || []
  } catch (e) {
    categoriasDisponibles.value = []
  }
}

async function subirImagenLocal(event) {
  const archivoOriginal = event?.target?.files?.[0]
  if (!archivoOriginal || !modalForm.value) return
  guardando.value = true
  errorModal.value = ''
  try {
    const archivo = await compressImageForCatalog(archivoOriginal)
    const formData = new FormData()
    formData.append('archivo', archivo)
    const res = await productosApi.subirImagen(formData)
    modalForm.value.imagen_url = res.data?.url || ''
    const ahorro = archivoOriginal.size > archivo.size
      ? ` (${Math.round((1 - archivo.size / archivoOriginal.size) * 100)}% más liviana)`
      : ''
    toast.success(`Imagen subida${ahorro}`)
  } catch (e) {
    errorModal.value = e.response?.data?.detail || e.message
    toast.error('No se pudo subir la imagen')
  } finally {
    guardando.value = false
    event.target.value = ''
  }
}

function abrirCrear() {
  errorModal.value = ''
  tabForm.value = 'general'
  busquedaAlternativa.value = ''
  modalForm.value = {
    codigo: '', nombre: '', descripcion: '',
    categoria: '', imagen_url: '',
    precio1: '', precio2: null, precio3: null, precio4: null,
    stock_inicial: 0, stock_bodega_inicial: 0, stock_bodega: 0, stock_minimo: 5,
    ubicacion: 'tienda', alternativa_ids: [],
  }
}

function abrirEditar(p, tab = 'general') {
  errorModal.value = ''
  tabForm.value = tab
  busquedaAlternativa.value = ''
  modalForm.value = {
    ...p,
    alternativa_ids: Array.isArray(p.alternativa_ids) ? [...p.alternativa_ids] : [],
  }
}

function abrirIngreso(p) {
  errorModal.value = ''
  ingresoForm.value = { cantidad: 1, motivo: 'compra', ubicacion: 'tienda' }
  modalIngreso.value = p
}
function abrirAjuste(p) {
  errorModal.value = ''
  ajusteForm.value = { nuevo_stock: p.stock, ubicacion: 'tienda' }
  modalAjuste.value = p
}
function abrirMoverBodega(p) {
  errorModal.value = ''
  moverBodegaForm.value = { cantidad: 1 }
  modalMoverBodega.value = p
}
async function abrirHistorial(p) {
  modalHistorial.value = p
  historialCargando.value = true
  historialData.value = []
  try {
    const res = await productosApi.historial(p.id)
    historialData.value = res.data?.movimientos || res.data || []
  } catch (e) {
    historialData.value = []
  } finally {
    historialCargando.value = false
  }
}

async function guardarProducto() {
  guardando.value = true
  errorModal.value = ''
  try {
    if (modalForm.value.id) {
      const { id, stock, activo, fecha_creacion, fecha_edicion, ventas_sin_stock, ...datos } = modalForm.value
      datos.categoria = datos.categoria?.trim() || null
      datos.imagen_url = datos.imagen_url?.trim() || null
      datos.alternativa_ids = Array.isArray(datos.alternativa_ids) ? datos.alternativa_ids : []
      await productosApi.actualizar(id, datos)
    } else {
      const stockBodegaInicial = modalForm.value.ubicacion === 'bodega'
        ? (modalForm.value.stock_bodega_inicial || modalForm.value.stock_inicial || 0)
        : (modalForm.value.stock_bodega_inicial || 0)
      const stockInicial = modalForm.value.ubicacion === 'tienda'
        ? (modalForm.value.stock_inicial || 0)
        : 0

      const payload = {
        ...modalForm.value,
        stock_inicial: stockInicial,
        stock_bodega_inicial: stockBodegaInicial,
        categoria: modalForm.value.categoria?.trim() || null,
        imagen_url: modalForm.value.imagen_url?.trim() || null,
        alternativa_ids: Array.isArray(modalForm.value.alternativa_ids) ? modalForm.value.alternativa_ids : [],
      }
      await productosApi.crear(payload)
    }
    modalForm.value = null
    await cargar()
    await cargarCategoriasDisponibles()
  } catch (e) {
    errorModal.value = e.message
  } finally {
    guardando.value = false
  }
}

async function confirmarMoverBodega() {
  if (!moverBodegaForm.value.cantidad || moverBodegaForm.value.cantidad < 1) return
  guardando.value = true
  errorModal.value = ''
  try {
    await productosApi.moverBodegaATienda(modalMoverBodega.value.id, moverBodegaForm.value.cantidad)
    modalMoverBodega.value = null
    await cargar()
  } catch (e) {
    errorModal.value = e.response?.data?.detail || e.message
  } finally {
    guardando.value = false
  }
}

async function confirmarIngreso() {
  if (!ingresoForm.value.cantidad || ingresoForm.value.cantidad < 1) return
  guardando.value = true
  errorModal.value = ''
  try {
    await productosApi.ingresarStock(
      modalIngreso.value.id,
      ingresoForm.value.cantidad,
      ingresoForm.value.motivo,
      ingresoForm.value.ubicacion
    )
    modalIngreso.value = null
    await cargar()
  } catch (e) {
    errorModal.value = e.message
  } finally {
    guardando.value = false
  }
}

async function confirmarAjuste() {
  guardando.value = true
  errorModal.value = ''
  try {
    await productosApi.ajustarStock(
      modalAjuste.value.id,
      ajusteForm.value.nuevo_stock,
      ajusteForm.value.ubicacion
    )
    modalAjuste.value = null
    await cargar()
  } catch (e) {
    errorModal.value = e.message
  } finally {
    guardando.value = false
  }
}

async function descontinuar(p) {
  if (!confirm(`¿Descontinuar "${p.nombre}"?`)) return
  try {
    await productosApi.descontinuar(p.id)
    toast.warning(`Producto descontinuado: ${p.nombre}`)
    await cargar()
  } catch (e) {
    toast.error(e.message)
  }
}

async function reactivar(p) {
  try {
    await productosApi.reactivar(p.id)
    toast.success(`Producto reactivado: ${p.nombre}`)
    await cargar()
  } catch (e) {
    toast.error(e.message)
  }
}

onMounted(async () => {
  if (['normal', 'bajo', 'cero'].includes(route.query.stock)) {
    filtroStock.value = route.query.stock
  }
  if (['sin', 'con'].includes(route.query.imagen)) {
    filtroImagen.value = route.query.imagen
  }
  await Promise.all([cargar(), cargarCategoriasDisponibles()])
})
</script>

<style scoped>
.header-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
}
.filtros-card {
  margin-bottom: 18px;
  padding: 14px 16px;
}
.filtros-grid {
  display: grid;
  grid-template-columns: 1.5fr 1fr 0.85fr 0.85fr 0.85fr;
  gap: 10px;
  align-items: center;
}
.search-wrap {
  position: relative;
}
.search-icon {
  position: absolute;
  left: 11px;
  top: 50%;
  transform: translateY(-50%);
  color: var(--color-muted);
  pointer-events: none;
}
.search-input {
  padding-left: 34px;
}
.filtros-summary {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-top: 10px;
  font-size: 12px;
  color: var(--color-muted);
}

.prod-cell-btn {
  display: flex;
  align-items: center;
  gap: 10px;
  min-width: 220px;
  background: transparent;
  border: none;
  padding: 0;
  color: inherit;
  cursor: pointer;
}
.prod-cell-btn:hover .prod-name {
  color: var(--color-accent-2);
}
.drawer-backdrop {
  position: fixed;
  inset: 0;
  background: rgba(0, 0, 0, 0.65);
  z-index: 1050;
  display: flex;
  justify-content: flex-end;
}
.detail-drawer {
  width: 100%;
  max-width: 400px;
  height: 100%;
  background: var(--color-surface);
  border-left: 1px solid var(--color-border);
  padding: 22px;
  overflow-y: auto;
  display: flex;
  flex-direction: column;
  gap: 14px;
  box-shadow: -12px 0 36px rgba(0, 0, 0, 0.5);
}
.drawer-hero {
  border-radius: 12px;
  overflow: hidden;
  border: 1px solid var(--color-border);
  background: var(--color-surface-2);
  height: 210px;
  display: flex;
  align-items: center;
  justify-content: center;
}
.drawer-img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}
.drawer-img-empty {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 6px;
  color: var(--color-muted);
  font-size: 12px;
}
.drawer-name {
  margin: 0;
  font-size: 19px;
  font-weight: 800;
  color: var(--color-chrome);
}
.drawer-stats {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 10px;
}
.drawer-stat {
  padding: 12px;
  border-radius: 10px;
  background: var(--color-surface-2);
  border: 1px solid var(--color-border);
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.drawer-stat strong {
  font-size: 20px;
}
.drawer-prices, .drawer-alts {
  padding: 12px;
  border-radius: 10px;
  background: var(--color-surface-2);
  border: 1px solid var(--color-border);
}
.drawer-price-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 8px;
  margin-top: 6px;
}
.drawer-price-grid div {
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.drawer-price-grid span {
  font-size: 10px;
  color: var(--color-muted);
  font-weight: 700;
}
.drawer-price-grid strong {
  font-size: 13px;
  color: var(--color-accent-2);
}
.drawer-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin-top: auto;
  padding-top: 12px;
  border-top: 1px solid var(--color-border);
}
.prod-name {
  font-weight: 600;
  color: var(--color-text);
  font-size: 13px;
  line-height: 1.3;
}
.prod-meta {
  display: flex;
  align-items: center;
  gap: 6px;
  margin-top: 3px;
  flex-wrap: wrap;
}
.stock-cell {
  display: flex;
  align-items: center;
  gap: 6px;
}
.stock-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  display: inline-block;
}
.dot-green { background: #22c55e; }
.dot-yellow { background: #f59e0b; }
.dot-red { background: #ef4444; }
.stock-min {
  font-size: 11px;
  color: var(--color-muted);
}
.price-main {
  font-weight: 700;
  color: var(--color-accent-2);
  font-size: 13px;
}
.price-alt {
  font-size: 11px;
  color: var(--color-muted);
}
.actions-cell {
  display: flex;
  gap: 2px;
  justify-content: flex-end;
  flex-wrap: nowrap;
}
.alt-count-btn {
  border: none;
  cursor: pointer;
}
.add-alt-link {
  color: var(--color-muted);
  font-size: 11px;
  padding: 3px 8px;
}
.add-alt-link:hover {
  color: var(--color-accent-2);
}

.modal-tabs {
  display: flex;
  gap: 6px;
  border-bottom: 1px solid var(--color-border);
  margin-bottom: 16px;
  padding-bottom: 10px;
}
.modal-tab {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 7px 14px;
  border-radius: 8px;
  border: 1px solid transparent;
  background: transparent;
  color: var(--color-muted);
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
}
.modal-tab:hover {
  color: var(--color-text);
  background: var(--color-surface-2);
}
.modal-tab.active {
  background: rgba(46, 204, 64, 0.12);
  color: var(--color-accent-2);
  border-color: rgba(46, 204, 64, 0.3);
}
.tab-pill {
  background: var(--color-accent);
  color: #061508;
  font-size: 10px;
  font-weight: 800;
  padding: 1px 6px;
  border-radius: 10px;
}
.modal-footer {
  display: flex;
  gap: 8px;
  justify-content: flex-end;
  margin-top: 18px;
  padding-top: 14px;
  border-top: 1px solid var(--color-border);
}
.helper-text {
  font-size: 12px;
  color: var(--color-muted);
  margin: 0;
}
.preview-box {
  display: flex;
  justify-content: center;
  align-items: center;
  padding: 8px;
  border-radius: 10px;
  border: 1px solid var(--color-border);
  background: var(--color-surface-2);
}
.preview-img {
  max-width: 180px;
  max-height: 140px;
  border-radius: 8px;
  object-fit: cover;
}

.alt-intro {
  display: flex;
  gap: 10px;
  align-items: flex-start;
  padding: 12px;
  border-radius: 10px;
  background: rgba(46, 204, 64, 0.08);
  border: 1px solid rgba(46, 204, 64, 0.22);
  margin-bottom: 14px;
  font-size: 13px;
}
.alt-selected-box {
  margin-bottom: 14px;
}
.alt-chips {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}
.alt-chip {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 5px 8px 5px 10px;
  border-radius: 999px;
  background: var(--color-surface-2);
  border: 1px solid var(--color-border);
  font-size: 12px;
  color: var(--color-text);
}
.alt-chip-stock {
  font-size: 10px;
  font-weight: 700;
  padding: 1px 6px;
  border-radius: 999px;
}
.alt-chip-stock.ok {
  background: rgba(34, 197, 94, 0.15);
  color: #22c55e;
}
.alt-chip-stock.empty {
  background: rgba(239, 68, 68, 0.15);
  color: #ef4444;
}
.alt-chip-remove {
  border: none;
  background: transparent;
  color: var(--color-muted);
  cursor: pointer;
  display: inline-flex;
  padding: 2px;
}
.alt-chip-remove:hover {
  color: var(--color-danger);
}
.alt-candidates {
  max-height: 230px;
  overflow-y: auto;
  border: 1px solid var(--color-border);
  border-radius: 10px;
}
.alt-candidate-row {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 9px 12px;
  border-bottom: 1px solid var(--color-border);
}
.alt-candidate-row:last-child {
  border-bottom: none;
}

.empty-products-card {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  text-align: center;
  padding: 56px 24px;
  gap: 10px;
  border-style: dashed;
  border-color: var(--color-border-strong);
  background: linear-gradient(180deg, rgba(18, 27, 20, 0.55), var(--color-surface));
}
.empty-products-icon {
  width: 58px;
  height: 58px;
  border-radius: 16px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: rgba(57, 230, 42, 0.1);
  border: 1px solid rgba(57, 230, 42, 0.25);
  color: var(--color-accent-2);
  margin-bottom: 4px;
}
.empty-products-title {
  font-size: 16px;
  font-weight: 700;
  color: var(--color-chrome);
}
.empty-products-sub {
  margin: 0;
  font-size: 13px;
  color: var(--color-muted);
  max-width: 380px;
}
.empty-products-actions {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 10px;
  margin-top: 8px;
  flex-wrap: wrap;
}

@media (max-width: 1200px) {
  .filtros-grid {
    grid-template-columns: repeat(2, 1fr);
  }
  .search-wrap {
    grid-column: 1 / -1;
  }
}
@media (max-width: 560px) {
  .filtros-grid {
    grid-template-columns: 1fr;
  }
}
</style>
