import { ref } from 'vue'

const toasts = ref([])
let nextId = 1

export function useToast() {
  function show(message, type = 'info', duration = 3200) {
    const id = nextId++
    toasts.value.push({ id, message, type })
    if (duration > 0) {
      setTimeout(() => remove(id), duration)
    }
  }

  function remove(id) {
    toasts.value = toasts.value.filter(t => t.id !== id)
  }

  return {
    toasts,
    remove,
    success: (msg, ms) => show(msg, 'success', ms),
    error: (msg, ms = 4500) => show(msg, 'error', ms),
    warning: (msg, ms) => show(msg, 'warning', ms),
    info: (msg, ms) => show(msg, 'info', ms),
  }
}
