<!-- The same screen in light and dark, split by a line that sweeps across; a click stops it in the middle. -->
<script setup lang="ts">
import { useIsSlideActive, useNav } from '@slidev/client'
import { computed } from 'vue'
import { useClock, useStep } from '../logic/motion'

defineProps<{ light: string, dark: string, w?: number }>()
const { step, live } = useStep()
const active = useIsSlideActive()
const { isPrintMode } = useNav()
const t = useClock(() => active.value && live.value && !isPrintMode.value && step.value < 1)
const x = computed(() => (step.value >= 1 || !live.value ? 50 : 50 + 50 * Math.sin(t.value * 0.85)))
</script>

<template>
  <Phone :shot="light" :w="w ?? 320">
    <img class="night" :src="`/screens/${dark}.webp`" alt="" :style="{ clipPath: `inset(0 0 0 ${x}%)` }">
    <i class="edge" :style="{ left: `${x}%` }" />
  </Phone>
</template>

<style scoped>
.night { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
.edge { position: absolute; top: 0; bottom: 0; width: 2px; margin-left: -1px; background: var(--cream); box-shadow: 0 0 18px 3px rgb(228 227 188 / 0.55); }
</style>
