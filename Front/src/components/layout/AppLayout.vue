<template>
  <div class="app-layout">
    <!-- Barra superior solo en móvil -->
    <header class="mobile-topbar">
      <button
        type="button"
        class="mobile-menu-btn"
        aria-label="Abrir menú"
        @click="menuAbierto = true"
      >
        <Menu :size="20" />
      </button>
      <div class="mobile-brand">
        <img src="/assets/img/trueno_nuevo.jpg" alt="Trueno Motors" class="mobile-brand-logo" />
        <span>Trueno Motors</span>
      </div>
      <span
        v-if="!cajaStore.cargando"
        class="mobile-caja-pill"
        :class="cajaStore.abierta ? 'abierta' : 'cerrada'"
      >
        {{ cajaStore.abierta ? 'Abierta' : 'Cerrada' }}
      </span>
    </header>

    <!-- Backdrop del drawer en móvil -->
    <transition name="fade">
      <div v-if="menuAbierto" class="sidebar-backdrop" @click="menuAbierto = false"></div>
    </transition>

    <AppSidebar :mobile-open="menuAbierto" @close="menuAbierto = false" />

    <div class="content-shell">
      <header class="desktop-userbar">
        <div class="active-user-pill">
          <span class="user-dot"></span>
          <strong>{{ authStore.user?.username || 'usuario' }}</strong>
          <span class="user-role">{{ authStore.user?.rol || 'vendedor' }}</span>
        </div>
        <button type="button" class="btn btn-ghost btn-sm" @click="cambiarUsuario">
          Cambiar usuario
        </button>
        <button type="button" class="btn btn-secondary btn-sm" @click="cambiarUsuario">
          Cerrar sesión
        </button>
      </header>

      <main class="main-content">
        <router-view v-slot="{ Component }">
          <transition name="fade" mode="out-in">
            <component :is="Component" />
          </transition>
        </router-view>
      </main>
    </div>

    <ToastContainer />
  </div>
</template>

<script setup>
import { ref, onMounted, onUnmounted } from 'vue'
import { useRouter } from 'vue-router'
import { Menu } from 'lucide-vue-next'
import AppSidebar from './AppSidebar.vue'
import ToastContainer from '@/components/ui/ToastContainer.vue'
import { useAlertasStore } from '@/stores/alertas'
import { useCajaStore } from '@/stores/caja'
import { useAuthStore } from '@/stores/auth'

const router = useRouter()
const alertasStore = useAlertasStore()
const cajaStore = useCajaStore()
const authStore = useAuthStore()
const menuAbierto = ref(false)

function cambiarUsuario() {
  authStore.logout()
  router.replace('/login')
}

onMounted(() => {
  alertasStore.iniciar()
  cajaStore.checkEstado()
})
onUnmounted(() => alertasStore.detener())
</script>

<style scoped>
.app-layout {
  display: flex;
  height: 100vh;
  overflow: hidden;
  position: relative;
}
.content-shell {
  flex: 1;
  display: flex;
  flex-direction: column;
  min-width: 0;
  overflow: hidden;
}
.desktop-userbar {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 8px;
  padding: 10px 28px;
  border-bottom: 1px solid var(--color-border);
  background: rgba(8, 13, 9, 0.72);
  flex-shrink: 0;
}
.active-user-pill {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  padding: 5px 12px;
  border-radius: 999px;
  background: var(--color-surface-2);
  border: 1px solid var(--color-border);
  font-size: 12px;
  color: var(--color-text);
  margin-right: 4px;
}
.user-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: var(--color-accent);
  box-shadow: 0 0 8px var(--color-accent);
}
.user-role {
  font-size: 10px;
  text-transform: uppercase;
  font-weight: 700;
  color: var(--color-accent-2);
  letter-spacing: 0.04em;
}
.main-content {
  flex: 1;
  overflow-y: auto;
  padding: 28px 32px;
  background: transparent;
  min-width: 0;
}
.mobile-topbar {
  display: none;
}
.sidebar-backdrop {
  display: none;
}

@media (max-width: 900px) {
  .app-layout {
    flex-direction: column;
  }
  .mobile-topbar {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 10px 14px;
    background: #080d09;
    border-bottom: 1px solid var(--color-border);
    flex-shrink: 0;
    z-index: 40;
  }
  .mobile-menu-btn {
    border: 1px solid var(--color-border);
    background: var(--color-surface-2);
    color: var(--color-text);
    border-radius: 8px;
    width: 38px;
    height: 38px;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
  }
  .mobile-brand {
    display: flex;
    align-items: center;
    gap: 8px;
    font-weight: 800;
    font-size: 15px;
    color: var(--color-chrome);
    flex: 1;
    min-width: 0;
  }
  .mobile-brand-logo {
    width: 28px;
    height: 28px;
    border-radius: 6px;
    object-fit: cover;
    border: 1px solid rgba(57, 230, 42, 0.4);
  }
  .mobile-caja-pill {
    font-size: 11px;
    font-weight: 700;
    padding: 4px 10px;
    border-radius: 999px;
  }
  .mobile-caja-pill.abierta {
    background: rgba(34, 197, 94, 0.14);
    color: #22c55e;
  }
  .mobile-caja-pill.cerrada {
    background: rgba(239, 68, 68, 0.14);
    color: #ef4444;
  }
  .sidebar-backdrop {
    display: block;
    position: fixed;
    inset: 0;
    background: rgba(0, 0, 0, 0.65);
    z-index: 90;
  }
  .desktop-userbar {
    display: none;
  }
  .main-content {
    padding: 16px 14px 28px;
  }
}
</style>
