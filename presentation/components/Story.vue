<!-- One complaint seen from both phones: the student files it, the teacher accepts it, the student's screen changes. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const { step } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), 2))
const acts = [
  { title: 'L’étudiant réclame', text: 'Un document est créé, en attente.', writes: ['complaints + 1'] },
  { title: 'Le professeur accepte', text: 'Un seul lot : tout passe, ou rien.', writes: ['complaints → accepted', 'attendance → present', 'notifications + 1'] },
  { title: 'L’écran de l’étudiant change', text: 'Présence, taux et alerte, en direct.', writes: ['snapshots()'] },
]
</script>

<template>
  <div class="story">
    <div class="side" :class="{ quiet: at === 1 }">
      <Phone clip="eleve-reclamer" :w="282" :play="step >= 0 && at === 0" class="layer" :class="{ on: at < 2 }" />
      <Phone clip="direct-eleve" :w="282" :play="at === 2" class="layer" :class="{ on: at === 2 }" />
      <span>Étudiant</span>
    </div>
    <ol>
      <li v-for="(a, i) in acts" :key="a.title" :class="{ now: i === at, done: i < at }">
        <b>{{ i + 1 }}</b>
        <div><h2>{{ a.title }}</h2><p>{{ a.text }}</p><code v-for="w in a.writes" :key="w">{{ w }}</code></div>
      </li>
    </ol>
    <div class="side" :class="{ quiet: at !== 1 }">
      <Phone shot="prof_home" :w="282" class="layer" :class="{ on: at === 0 }" />
      <Phone clip="direct-prof" :w="282" :play="at === 1" class="layer" :class="{ on: at >= 1 }" />
      <span>Enseignant</span>
    </div>
  </div>
</template>

<style scoped>
.story { display: grid; grid-template-columns: 282px 1fr 282px; gap: 44px; height: 100%; }
.side { position: relative; display: grid; margin-top: 22px; transition: opacity 0.6s; }
.side.quiet { opacity: 0.5; }
.side span { position: absolute; left: 0; right: 0; top: -38px; text-align: center; font-size: 22px; font-weight: 500; color: var(--fg-2); }
.layer { grid-area: 1 / 1; opacity: 0; transition: opacity 0.5s; }
.layer.on { opacity: 1; }
ol { align-self: start; height: 506px; display: flex; flex-direction: column; justify-content: center; gap: 6px; margin: 0; padding: 0; list-style: none; }
li { display: flex; gap: 18px; margin: 0; padding: 12px 20px 13px; border-radius: 22px; transition: background 0.5s, opacity 0.5s; opacity: 0.55; }
li.now { background: rgb(255 255 255 / 0.08); opacity: 1; }
li.done { opacity: 0.8; }
li b { font-size: 52px; font-weight: 200; line-height: 1; color: var(--cream); }
li p { margin: 3px 0 9px !important; font-size: 21.5px; line-height: 1.34 !important; color: var(--fg-2); }
code { display: inline-block; margin: 0 6px 6px 0; font-size: 17.5px !important; white-space: nowrap; }
</style>
