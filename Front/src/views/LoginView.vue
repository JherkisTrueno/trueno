<template>
  <div class="login-page">
    <div class="login-card">
      <div class="login-brand">
        <div class="login-logo-frame">
          <img src="/assets/img/trueno_nuevo.jpg" alt="Trueno Motors Uyuni" />
        </div>
        <h1>Trueno Motors</h1>
        <p>Sistema de Inventario y Ventas · Uyuni</p>
      </div>

      <form class="login-form" @submit.prevent="submit">
        <div class="form-group">
          <label class="form-label" for="username">Usuario</label>
          <input
            id="username"
            v-model="username"
            type="text"
            class="input"
            autocomplete="username"
            placeholder="admin"
            required
            autofocus
          />
          <small class="login-hint">No distingue mayúsculas ni espacios al inicio/final.</small>
        </div>

        <div class="form-group">
          <label class="form-label" for="password">Contraseña</label>
          <input
            id="password"
            v-model="password"
            type="password"
            class="input"
            autocomplete="current-password"
            placeholder="••••••••"
            required
          />
        </div>

        <div v-if="errorMsg" class="alert alert-danger" role="alert">
          {{ errorMsg }}
        </div>

        <button type="submit" class="btn btn-primary login-submit" :disabled="cargando">
          <div v-if="cargando" class="spinner" style="width:16px;height:16px"></div>
          {{ cargando ? 'Ingresando...' : 'Iniciar sesión' }}
        </button>
      </form>
    </div>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const router = useRouter()
const auth = useAuthStore()

const username = ref('')
const password = ref('')
const errorMsg = ref('')
const cargando = ref(false)

async function submit() {
  errorMsg.value = ''
  cargando.value = true
  try {
    await auth.login(username.value, password.value)
    router.replace('/dashboard')
  } catch (e) {
    errorMsg.value = e.message || 'No se pudo iniciar sesión'
  } finally {
    cargando.value = false
  }
}
</script>

<style scoped>
.login-page {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 20px;
  background:
    radial-gradient(circle at 50% 0%, rgba(57, 230, 42, 0.1), transparent 45%),
    var(--color-bg);
}
.login-card {
  width: 100%;
  max-width: 400px;
  background: var(--color-surface);
  border: 1px solid var(--color-border);
  border-radius: 16px;
  padding: 30px 26px;
  box-shadow: 0 20px 50px rgba(0, 0, 0, 0.55);
}
.login-brand {
  text-align: center;
  margin-bottom: 24px;
}
.login-logo-frame {
  width: 82px;
  height: 82px;
  margin: 0 auto 14px;
  border-radius: 16px;
  overflow: hidden;
  background: #000;
  border: 1px solid rgba(57, 230, 42, 0.45);
  box-shadow: 0 0 24px rgba(57, 230, 42, 0.18);
}
.login-logo-frame img {
  width: 100%;
  height: 100%;
  object-fit: cover;
  display: block;
}
.login-brand h1 {
  margin: 0;
  font-size: 22px;
  font-weight: 800;
  color: var(--color-chrome);
}
.login-brand p {
  margin: 4px 0 0;
  font-size: 12px;
  color: var(--color-muted);
}
.login-hint {
  display: block;
  margin-top: 4px;
  font-size: 11px;
  color: var(--color-muted);
}
.login-submit {
  width: 100%;
  justify-content: center;
  padding: 12px;
  font-size: 14px;
  margin-top: 6px;
}
</style>
