import axios from 'axios'

const apiBaseUrl = import.meta.env.VITE_API_URL
  ? import.meta.env.VITE_API_URL.replace(/\/+$/, '')
  : (import.meta.env.DEV ? '/api' : '')

const client = axios.create({
  baseURL: apiBaseUrl,
  timeout: 20000,
  headers: {
    'Content-Type': 'application/json',
  },
})

client.interceptors.request.use((config) => {
  const token = localStorage.getItem('trueno_token')
  if (token) {
    config.headers.Authorization = `Bearer ${token}`
  }
  return config
})

client.interceptors.response.use(
  (response) => response,
  (error) => {
    const status = error.response?.status
    const msg = error.response?.data?.detail || error.message || 'Error de conexión'
    if (status === 401 && !String(error.config?.url || '').includes('/auth/login')) {
      localStorage.removeItem('trueno_token')
      localStorage.removeItem('trueno_user')
      if (window.location.pathname !== '/login') {
        window.location.href = '/login'
      }
    }
    console.error('[API Error]', msg, status)
    return Promise.reject(new Error(msg))
  }
)

export default client
