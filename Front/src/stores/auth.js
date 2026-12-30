import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import client from '@/api/client'

export const useAuthStore = defineStore('auth', () => {
  const token = ref(localStorage.getItem('trueno_token') || '')
  const user = ref((() => {
    try {
      return JSON.parse(localStorage.getItem('trueno_user') || 'null')
    } catch {
      return null
    }
  })())

  const isAuthenticated = computed(() => Boolean(token.value))

  async function login(username, password) {
    const usernameNorm = String(username || '').trim().toLowerCase()
    const res = await client.post('/auth/login', {
      username: usernameNorm,
      password,
    })
    token.value = res.data.access_token
    user.value = res.data.usuario
    localStorage.setItem('trueno_token', token.value)
    localStorage.setItem('trueno_user', JSON.stringify(user.value))
    return user.value
  }

  function logout() {
    token.value = ''
    user.value = null
    localStorage.removeItem('trueno_token')
    localStorage.removeItem('trueno_user')
  }

  return { token, user, isAuthenticated, login, logout }
})
