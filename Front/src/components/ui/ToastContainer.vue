<template>
  <div class="toast-stack" role="status" aria-live="polite">
    <transition-group name="toast-fade">
      <div
        v-for="t in toasts"
        :key="t.id"
        class="toast-item"
        :class="`toast-${t.type}`"
        @click="remove(t.id)"
      >
        <CheckCircle2 v-if="t.type === 'success'" :size="16" />
        <AlertCircle v-else-if="t.type === 'error'" :size="16" />
        <AlertTriangle v-else-if="t.type === 'warning'" :size="16" />
        <Info v-else :size="16" />
        <span class="toast-msg">{{ t.message }}</span>
        <button type="button" class="toast-close" aria-label="Cerrar notificación" @click.stop="remove(t.id)">
          <X :size="13" />
        </button>
      </div>
    </transition-group>
  </div>
</template>

<script setup>
import { CheckCircle2, AlertCircle, AlertTriangle, Info, X } from 'lucide-vue-next'
import { useToast } from '@/composables/useToast'

const { toasts, remove } = useToast()
</script>

<style scoped>
.toast-stack {
  position: fixed;
  right: 18px;
  bottom: 18px;
  z-index: 2000;
  display: flex;
  flex-direction: column;
  gap: 8px;
  max-width: 360px;
  pointer-events: none;
}
.toast-item {
  pointer-events: auto;
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 11px 14px;
  border-radius: 10px;
  background: var(--color-surface);
  border: 1px solid var(--color-border);
  color: var(--color-text);
  font-size: 13px;
  box-shadow: 0 10px 28px rgba(0, 0, 0, 0.45);
  cursor: pointer;
}
.toast-msg {
  flex: 1;
  line-height: 1.35;
}
.toast-close {
  border: none;
  background: transparent;
  color: var(--color-muted);
  cursor: pointer;
  display: inline-flex;
  padding: 2px;
}
.toast-success { border-color: rgba(34, 197, 94, 0.45); color: #86efac; }
.toast-error   { border-color: rgba(239, 68, 68, 0.5);  color: #fca5a5; }
.toast-warning { border-color: rgba(245, 158, 11, 0.45); color: #fde68a; }
.toast-info    { border-color: rgba(56, 189, 248, 0.45); color: #bae6fd; }

.toast-fade-enter-active,
.toast-fade-leave-active {
  transition: all 0.2s ease;
}
.toast-fade-enter-from,
.toast-fade-leave-to {
  opacity: 0;
  transform: translateY(10px);
}

@media (max-width: 560px) {
  .toast-stack {
    left: 12px;
    right: 12px;
    bottom: 12px;
    max-width: none;
  }
}
</style>
