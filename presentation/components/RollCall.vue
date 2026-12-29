<!--
  What a roll call costs. Forty names are called at five seconds each; on the next click the same
  3 min 20 is repeated for the 24 sessions of a semester, one column per month, and adds up to 1 h 20.
-->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep, useTweenValue } from '../logic/motion'

const STUDENTS = 40
const SECONDS = 5
const SESSIONS = 24
const total = STUDENTS * SECONDS

const { step } = useStep()
const called = useTweenValue(() => (step.value >= 0 ? STUDENTS : 0), { ms: 4600, delay: 500 })
const sessions = useTweenValue(() => (step.value >= 1 ? SESSIONS : 1), { ms: 1900 })
const seconds = computed(() => (step.value >= 1 ? Math.round(sessions.value) * total : Math.floor(called.value) * SECONDS))
const clock = computed(() => {
  const s = seconds.value
  const h = Math.floor(s / 3600)
  const m = Math.floor((s % 3600) / 60)
  return h ? `${h} h ${String(m).padStart(2, '0')}` : `${m} min ${String(s % 60).padStart(2, '0')}`
})
</script>

<template>
  <div class="cost card">
    <p class="tag">{{ step >= 1 ? 'Un semestre (6 mois)' : 'Une séance' }}</p>
    <p class="clock">{{ clock }}</p>
    <div class="dots" :class="{ shrink: step >= 1 }">
      <i v-for="n in STUDENTS" :key="n" :class="{ on: n <= called }" />
    </div>
    <div class="weeks" :class="{ on: step >= 1 }">
      <i v-for="n in SESSIONS" :key="n" :class="{ on: n <= Math.round(sessions) }" />
    </div>
    <p class="how">
      <template v-if="step < 1">40 étudiants, 5 secondes par nom</template>
      <template v-else>24 séances : <em>la moitié d’un cours entier passée à faire l’appel</em></template>
    </p>
  </div>
</template>

<style scoped>
.cost { position: relative; display: flex; flex-direction: column; height: 472px; padding: 30px 36px; }
.clock { margin-top: 2px !important; font-size: 104px; font-weight: 300; line-height: 1.1 !important; letter-spacing: -0.04em; font-variant-numeric: tabular-nums; white-space: nowrap; }
.dots { display: grid; grid-template-columns: repeat(10, 1fr); gap: 13px 0; margin-top: 26px; transition: opacity 0.4s; }
.dots i { width: 24px; height: 24px; border: 2px solid rgb(255 255 255 / 0.3); border-radius: 50%; transition: background 0.2s, border-color 0.2s; }
.dots i.on { border-color: var(--cream); background: var(--cream); }
.dots.shrink { opacity: 0; }
.weeks { position: absolute; left: 36px; right: 36px; top: 210px; display: grid; grid: repeat(4, 24px) / auto-flow 1fr; gap: 10px; opacity: 0; transition: opacity 0.4s 0.2s; }
.weeks.on { opacity: 1; }
.weeks i { border-radius: 8px; background: rgb(255 255 255 / 0.1); transition: background 0.25s; }
.weeks i.on { background: var(--cream); }
.how { margin-top: auto !important; font-size: 25px; color: var(--fg-2); }
</style>
