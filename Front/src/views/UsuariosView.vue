<template>
  <div>
    <div class="page-header">
      <div style="display:flex; justify-content:space-between; align-items:flex-start; gap:12px; flex-wrap:wrap">
        <div>
          <h1 class="page-title">Usuarios y Accesos</h1>
          <p class="page-subtitle">
            Panel exclusivo de superusuario · Crea cuentas para web y móvil y verifica sus alertas por Telegram
          </p>
        </div>
        <button class="btn btn-primary" @click="abrirCrear">+ Nuevo Usuario</button>
      </div>
    </div>

    <div class="card telegram-tip">
      <strong>Verificación por Telegram (gratis):</strong> cada usuario puede hablar con tu bot de Telegram
      y enviarte su <code>chat_id</code> (desde <code>@getmyid_bot</code>). Al pulsar
      <em>Enviar código</em>, el bot le envía un código de 6 dígitos para validar su cuenta sin pagar WhatsApp.
    </div>

    <div v-if="cargando" class="loading-center">
      <div class="spinner"></div>
    </div>

    <div v-else class="table-wrapper">
      <table>
        <thead>
          <tr>
            <th>Usuario</th>
            <th>Nombre</th>
            <th>Teléfono</th>
            <th>Telegram ID</th>
            <th>Rol</th>
            <th>Verificación</th>
            <th>Estado</th>
            <th style="text-align:right">Acciones</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="u in usuarios" :key="u.id">
            <td><strong>{{ u.username }}</strong></td>
            <td>{{ u.nombre }}</td>
            <td style="color:var(--color-muted)">{{ u.telefono || '—' }}</td>
            <td>
              <span v-if="u.telegram_chat_id" class="badge badge-cyan">{{ u.telegram_chat_id }}</span>
              <span v-else style="color:var(--color-muted)">—</span>
            </td>
            <td>
              <span :class="u.rol === 'admin' ? 'badge badge-amber' : 'badge badge-blue'">
                {{ u.rol }}
              </span>
            </td>
            <td>
              <span :class="u.verificado ? 'badge badge-green' : 'badge badge-gray'">
                {{ u.verificado ? 'Verificado' : 'Pendiente' }}
              </span>
            </td>
            <td>
              <span :class="u.activo ? 'badge badge-green' : 'badge badge-red'">
                {{ u.activo ? 'Activo' : 'Inactivo' }}
              </span>
            </td>
            <td>
              <div style="display:flex; gap:4px; justify-content:flex-end; flex-wrap:wrap">
                <button class="btn btn-secondary btn-sm" @click="enviarCodigo(u)">Enviar código</button>
                <button class="btn btn-ghost btn-sm" @click="abrirEditar(u)">Editar</button>
                <button
                  v-if="u.id !== authStore.user?.id"
                  class="btn btn-ghost btn-sm"
                  :style="{ color: u.activo ? 'var(--color-danger)' : 'var(--color-success)' }"
                  @click="toggleActivo(u)"
                >
                  {{ u.activo ? 'Desactivar' : 'Activar' }}
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Modal Crear / Editar -->
    <div v-if="modal" class="modal-backdrop" @click.self="modal = null">
      <div class="modal">
        <div class="modal-header">
          <span class="modal-title">{{ modal.id ? 'Editar Usuario' : 'Nuevo Usuario' }}</span>
          <button class="btn btn-ghost btn-sm" @click="modal = null">✕</button>
        </div>

        <form @submit.prevent="guardar">
          <div class="form-row">
            <div class="form-group">
              <label class="form-label">Usuario *</label>
              <input v-model="modal.username" class="input" :disabled="Boolean(modal.id)" required placeholder="ej: carlos" />
              <small style="color:var(--color-muted); font-size:11px">Se guarda en minúsculas automáticamente.</small>
            </div>
            <div class="form-group">
              <label class="form-label">Rol *</label>
              <select v-model="modal.rol" class="input">
                <option value="vendedor">Vendedor</option>
                <option value="admin">Administrador</option>
              </select>
            </div>
          </div>

          <div class="form-group">
            <label class="form-label">Nombre completo *</label>
            <input v-model="modal.nombre" class="input" required placeholder="Carlos Pérez" />
          </div>

          <div class="form-row">
            <div class="form-group">
              <label class="form-label">Teléfono / Celular</label>
              <input v-model="modal.telefono" class="input" placeholder="+591 ..." />
            </div>
            <div class="form-group">
              <label class="form-label">Telegram Chat ID</label>
              <input v-model="modal.telegram_chat_id" class="input" placeholder="123456789" />
            </div>
          </div>

          <div class="form-group">
            <label class="form-label">{{ modal.id ? 'Nueva contraseña (opcional)' : 'Contraseña *' }}</label>
            <input
              v-model="modal.password"
              type="password"
              class="input"
              :required="!modal.id"
              minlength="6"
              placeholder="Mínimo 6 caracteres"
            />
          </div>

          <div v-if="errorModal" class="alert alert-danger">{{ errorModal }}</div>

          <div style="display:flex; justify-content:flex-end; gap:8px; margin-top:16px">
            <button type="button" class="btn btn-secondary" @click="modal = null">Cancelar</button>
            <button type="submit" class="btn btn-primary" :disabled="guardando">
              {{ guardando ? 'Guardando...' : (modal.id ? 'Guardar Cambios' : 'Crear Usuario') }}
            </button>
          </div>
        </form>
      </div>
    </div>

    <!-- Modal Código generado (cuando Telegram no está configurado) -->
    <div v-if="codigoInfo" class="modal-backdrop" @click.self="codigoInfo = null">
      <div class="modal" style="text-align:center">
        <h3 style="margin-top:0">Código de verificación</h3>
        <p style="color:var(--color-muted); font-size:13px">{{ codigoInfo.mensaje }}</p>
        <div v-if="codigoInfo.codigo_manual" class="codigo-box">
          {{ codigoInfo.codigo_manual }}
        </div>
        <button class="btn btn-primary" style="width:100%; justify-content:center" @click="codigoInfo = null">
          Entendido
        </button>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import client from '@/api/client'
import { useAuthStore } from '@/stores/auth'
import { useToast } from '@/composables/useToast'

const authStore = useAuthStore()
const toast = useToast()

const usuarios = ref([])
const cargando = ref(true)
const modal = ref(null)
const guardando = ref(false)
const errorModal = ref('')
const codigoInfo = ref(null)

async function cargar() {
  cargando.value = true
  try {
    const res = await client.get('/auth/usuarios')
    usuarios.value = res.data || []
  } catch (e) {
    toast.error(e.message || 'No se pudieron cargar los usuarios')
  } finally {
    cargando.value = false
  }
}

function abrirCrear() {
  errorModal.value = ''
  modal.value = {
    username: '',
    nombre: '',
    telefono: '',
    telegram_chat_id: '',
    password: '',
    rol: 'vendedor',
  }
}

function abrirEditar(u) {
  errorModal.value = ''
  modal.value = {
    id: u.id,
    username: u.username,
    nombre: u.nombre,
    telefono: u.telefono || '',
    telegram_chat_id: u.telegram_chat_id || '',
    password: '',
    rol: u.rol,
  }
}

async function guardar() {
  guardando.value = true
  errorModal.value = ''
  try {
    if (modal.value.id) {
      const payload = {
        nombre: modal.value.nombre,
        telefono: modal.value.telefono,
        telegram_chat_id: modal.value.telegram_chat_id,
        rol: modal.value.rol,
      }
      if (modal.value.password) payload.password = modal.value.password
      await client.patch(`/auth/usuarios/${modal.value.id}`, payload)
      toast.success('Usuario actualizado')
    } else {
      await client.post('/auth/usuarios', modal.value)
      toast.success('Usuario creado')
    }
    modal.value = null
    await cargar()
  } catch (e) {
    errorModal.value = e.message
  } finally {
    guardando.value = false
  }
}

async function toggleActivo(u) {
  try {
    await client.patch(`/auth/usuarios/${u.id}`, { activo: !u.activo })
    toast.info(`Usuario ${u.activo ? 'desactivado' : 'activado'}`)
    await cargar()
  } catch (e) {
    toast.error(e.message)
  }
}

async function enviarCodigo(u) {
  try {
    const res = await client.post(`/auth/usuarios/${u.id}/enviar-codigo`)
    if (res.data.enviado_telegram) {
      toast.success(`Código enviado por Telegram a ${u.username}`)
    } else {
      codigoInfo.value = res.data
    }
  } catch (e) {
    toast.error(e.message)
  }
}

onMounted(cargar)
</script>

<style scoped>
.telegram-tip {
  margin-bottom: 18px;
  padding: 12px 16px;
  font-size: 13px;
  color: var(--color-muted);
  border-color: rgba(56, 189, 248, 0.25);
  background: rgba(56, 189, 248, 0.06);
}
.telegram-tip strong {
  color: var(--color-text);
}
.codigo-box {
  font-size: 32px;
  font-weight: 800;
  letter-spacing: 0.2em;
  color: var(--color-accent-2);
  background: var(--color-surface-2);
  border: 1px solid var(--color-accent);
  border-radius: 12px;
  padding: 14px;
  margin: 16px 0;
}
</style>
