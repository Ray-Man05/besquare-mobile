<!-- Phones side by side, rising from the bottom edge, captions above. Each click puts one forward; the last shows them all again. -->
<script setup lang="ts">
import { useStep } from '../logic/motion'

defineProps<{ items: { title: string, text: string, shot: string, icon: any }[], w?: number }>()
const { focus: step } = useStep()
</script>

<template>
  <div class="lineup" :style="{ gridTemplateColumns: `repeat(${items.length}, 1fr)` }">
    <div v-for="(it, i) in items" :key="it.title" class="in" :class="{ off: step >= 1 && step <= items.length && step !== i + 1 }" :style="{ '--i': i + 1 }">
      <h2><Ph :name="it.icon" /> {{ it.title }}</h2>
      <p>{{ it.text }}</p>
      <Phone :shot="it.shot" :w="w ?? 250" />
    </div>
  </div>
</template>

<style scoped>
.lineup { display: grid; gap: 30px; height: 100%; }
.lineup > div { transition: opacity 0.5s ease; }
.lineup > div.off { opacity: 0.26; }
h2 { display: flex; align-items: center; gap: 10px; }
h2 .ph { font-size: 32px; color: var(--cream); }
p { min-height: 87px; margin: 6px 0 18px !important; font-size: 21px; line-height: 1.36 !important; color: var(--fg-2); }
</style>
