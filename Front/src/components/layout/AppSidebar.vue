<template>
  <aside class="sidebar" :class="{ 'mobile-open': mobileOpen }">
    <!-- Logo -->
    <div class="sidebar-logo">
      <div class="logo-frame">
        <img src="/assets/img/trueno_nuevo.jpg" alt="Trueno Motors Uyuni" class="logo-image" />
      </div>
      <div class="logo-text">
        <span class="logo-name">Trueno</span>
        <span class="logo-sub">Motors · Uyuni</span>
      </div>
      <button type="button" class="sidebar-close-btn" aria-label="Cerrar menú" @click="$emit('close')">
        <X :size="16" />
      </button>
    </div>

    <!-- Estado de Caja visible desde cualquier pantalla -->
    <div v-if="!cajaStore.cargando" class="sidebar-caja" :class="cajaStore.abierta ? 'abierta' : 'cerrada'">
      <span class="caja-dot"></span>
      <span>Caja {{ cajaStore.abierta ? 'abierta' : 'cerrada' }}</span>
    </div>

    <!-- Alertas globales -->
    <div v-if="alertasStore.totalStockBajo > 0 || alertasStore.totalSinStock > 0" class="sidebar-alerts">
      <div v-if="alertasStore.totalStockBajo > 0" class="sidebar-alert warning">
        <AlertTriangle :size="14" />
        <span>{{ alertasStore.totalStockBajo }} con stock bajo</span>
      </div>
      <div v-if="alertasStore.totalSinStock > 0" class="sidebar-alert danger">
        <AlertCircle :size="14" />
        <span>{{ alertasStore.totalSinStock }} sin stock</span>
      </div>
    </div>

    <!-- Navigation -->
    <nav class="sidebar-nav">
      <router-link
        v-for="item in navItems"
        :key="item.to"
        :to="item.to"
        class="nav-item"
        @click="$emit('close')"
      >
        <span class="nav-icon"><component :is="item.icon" :size="17" :stroke-width="1.8" /></span>
        <span class="nav-label">{{ item.label }}</span>
        <span v-if="item.badge && item.badge > 0" class="nav-badge">{{ item.badge }}</span>
      </router-link>
    </nav>

    <!-- Footer -->
    <div class="sidebar-footer">
      <div class="sidebar-user">
        <div class="status-dot"></div>
        <span class="sidebar-username">{{ authStore.user?.username || 'usuario' }}</span>
      </div>
      <button type="button" class="btn btn-ghost btn-sm logout-btn" title="Cerrar sesión" @click="cerrarSesion">
        Salir
      </button>
    </div>
  </aside>
</template>

<script setup>
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { useAlertasStore } from '@/stores/alertas'
import { useCajaStore } from '@/stores/caja'
import { useAuthStore } from '@/stores/auth'
import {
  LayoutDashboard,
  ShoppingCart,
  Package,
  Images,
  BarChart3,
  DollarSign,
  Users,
  AlertTriangle,
  AlertCircle,
  X,
} from 'lucide-vue-next'

defineProps({
  mobileOpen: { type: Boolean, default: false },
})
defineEmits(['close'])

const router = useRouter()
const alertasStore = useAlertasStore()
const cajaStore = useCajaStore()
const authStore = useAuthStore()

function cerrarSesion() {
  authStore.logout()
  router.replace('/login')
}

const navItems = computed(() => {
  const base = [
    { to: '/dashboard', icon: LayoutDashboard, label: 'Dashboard' },
    { to: '/pos',       icon: ShoppingCart,    label: 'Punto de Venta' },
    { to: '/productos', icon: Package,          label: 'Productos' },
    { to: '/catalogo', icon: Images,            label: 'Catálogo' },
    { to: '/movimientos', icon: BarChart3,      label: 'Movimientos' },
    { to: '/ventas',    icon: DollarSign,       label: 'Ventas', badge: 0 },
  ]
  if (authStore.user?.rol === 'admin') {
    base.push({ to: '/usuarios', icon: Users, label: 'Usuarios' })
  }
  return base
})
</script>

<style scoped>
.sidebar {
  width: 232px;
  min-width: 232px;
  background: linear-gradient(180deg, #090e0a 0%, #070a08 100%);
  border-right: 1px solid var(--color-border);
  display: flex;
  flex-direction: column;
  padding: 18px 12px;
  gap: 8px;
}

.sidebar-logo {
  display: flex;
  align-items: center;
  gap: 11px;
  padding: 4px 6px 16px;
  border-bottom: 1px solid var(--color-border);
  margin-bottom: 8px;
}
.logo-frame {
  width: 44px;
  height: 44px;
  border-radius: 10px;
  overflow: hidden;
  background: #000;
  border: 1px solid rgba(57, 230, 42, 0.45);
  box-shadow: 0 0 14px rgba(57, 230, 42, 0.16);
  flex-shrink: 0;
}
.logo-image {
  width: 100%;
  height: 100%;
  object-fit: cover;
  display: block;
}
.logo-name {
  display: block;
  font-size: 17px;
  font-weight: 800;
  letter-spacing: -0.02em;
  color: var(--color-chrome);
  line-height: 1.05;
}
.logo-sub {
  display: block;
  font-size: 10px;
  font-weight: 600;
  text-transform: uppercase;
  letter-spacing: 0.1em;
  color: var(--color-accent-2);
}

.logo-text {
  flex: 1;
  min-width: 0;
}
.sidebar-close-btn {
  display: none;
  border: none;
  background: transparent;
  color: var(--color-muted);
  cursor: pointer;
  padding: 4px;
}
.sidebar-caja {
  display: flex;
  align-items: center;
  gap: 7px;
  padding: 7px 10px;
  border-radius: 8px;
  font-size: 11px;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.04em;
  margin-bottom: 2px;
}
.sidebar-caja.abierta {
  background: rgba(34, 197, 94, 0.1);
  color: #4ade80;
  border: 1px solid rgba(34, 197, 94, 0.24);
}
.sidebar-caja.cerrada {
  background: rgba(239, 68, 68, 0.1);
  color: #f87171;
  border: 1px solid rgba(239, 68, 68, 0.24);
}
.caja-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: currentColor;
}
.sidebar-alerts {
  display: flex;
  flex-direction: column;
  gap: 4px;
  margin-bottom: 4px;
}
.sidebar-alert {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 6px 10px;
  border-radius: 6px;
  font-size: 11px;
  font-weight: 500;
}
.sidebar-alert.warning {
  background: rgba(245,158,11,0.1);
  color: #f59e0b;
  border: 1px solid rgba(245,158,11,0.2);
}
.sidebar-alert.danger {
  background: rgba(239,68,68,0.1);
  color: #ef4444;
  border: 1px solid rgba(239,68,68,0.2);
}

.sidebar-nav {
  display: flex;
  flex-direction: column;
  gap: 2px;
  flex: 1;
}

.nav-item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 9px 12px;
  border-radius: 8px;
  color: var(--color-muted);
  text-decoration: none;
  font-size: 13px;
  font-weight: 500;
  transition: all 0.15s;
  position: relative;
}
.nav-item:hover {
  background: var(--color-surface-2);
  color: var(--color-text);
}
.nav-item.router-link-active {
  background: rgba(46, 204, 64, 0.14);
  color: var(--color-accent-2);
  border: 1px solid rgba(46, 204, 64, 0.3);
  font-weight: 600;
}
.nav-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 20px;
}
.nav-label { flex: 1; }
.nav-badge {
  background: var(--color-danger);
  color: white;
  font-size: 10px;
  font-weight: 700;
  padding: 1px 5px;
  border-radius: 10px;
  min-width: 18px;
  text-align: center;
}

.sidebar-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  padding: 10px 8px 4px;
  border-top: 1px solid var(--color-border);
  font-size: 11px;
  color: var(--color-muted);
}
.sidebar-user {
  display: flex;
  align-items: center;
  gap: 6px;
  min-width: 0;
}
.sidebar-username {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  color: var(--color-text);
  font-weight: 600;
}
.logout-btn {
  padding: 4px 8px;
  font-size: 11px;
  color: var(--color-muted);
}
.logout-btn:hover {
  color: var(--color-danger);
}
.status-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--color-success);
  box-shadow: 0 0 6px var(--color-success);
  animation: pulse 2s infinite;
}
@keyframes pulse {
  0%, 100% { opacity: 1; }
  50% { opacity: 0.4; }
}

@media (max-width: 900px) {
  .sidebar {
    position: fixed;
    top: 0;
    left: 0;
    bottom: 0;
    z-index: 100;
    transform: translateX(-100%);
    transition: transform 0.22s ease;
    box-shadow: 10px 0 32px rgba(0, 0, 0, 0.6);
  }
  .sidebar.mobile-open {
    transform: translateX(0);
  }
  .sidebar-close-btn {
    display: inline-flex;
  }
}
</style>
