<!-- Where each thing is computed, and what travels between the phone, the PC and the cloud. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const { focus: step } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), 3))
const lanes = [
  { n: 1, x: 276, y: 84, w: 268, text: 'empreintes', icon: 'face', left: true },
  { n: 1, x: 276, y: 148, w: 268, text: 'étudiants proposés', icon: 'users' },
  { n: 2, x: 276, y: 236, w: 268, text: 'son, 28 s au plus', icon: 'wave', left: true },
  { n: 2, x: 276, y: 300, w: 268, text: 'texte entendu', icon: 'chat' },
  { n: 3, x: 780, y: 200, w: 112, text: 'présences', icon: 'check' },
] as const
const says = [
  'Le téléphone capture, un PC de la salle compare, le cloud garde le résultat.',
  'Visage : le téléphone détecte et encode lui-même. Il envoie des empreintes, jamais une image.',
  'Voix : le son reste en mémoire sur le PC, le temps de la transcription. Seul le texte revient.',
  'Validation : rien n’est écrit avant l’accord du professeur. Firestore ne reçoit que la présence.',
]
</script>

<template>
  <div class="flow" :class="`at-${at}`">
    <div class="lan in"><span><Ph name="wifi" /> Même réseau local</span></div>
    <div class="box pc in" style="--i: 1">
      <h2><Ph name="laptop" /> PC de la salle</h2>
      <p class="mono">FastAPI :8000</p>
      <div class="job n1"><h3>Comparer</h3><p>similarité cosinus, empreintes dans SQLite</p></div>
      <div class="job n2"><h3>Transcrire</h3><p>faster-whisper, sans carte graphique</p></div>
    </div>
    <Phone shot="seance" :w="200" class="tel in" style="--i: 2" />
    <div class="box cloud in n3" style="--i: 3">
      <h2><Ph name="cloud" /> Firestore</h2>
      <p>Présences validées, réclamations, alertes</p>
      <p class="never"><Ph name="x" /> ni visage, ni voix</p>
    </div>
    <div
      v-for="(l, i) in lanes" :key="l.text" class="lane in" :class="[`n${l.n}`, { left: l.left }]"
      :style="{ 'left': `${l.x}px`, 'top': `${l.y}px`, 'width': `${l.w}px`, '--i': i + 3, '--go': `${l.w - 34}px`, '--d': `${i * 0.5}s` }"
    >
      <span>{{ l.text }}</span><i class="line" /><b><Ph :name="l.icon" /></b>
    </div>
    <p class="says">{{ says[at] }}</p>
  </div>
</template>

<style scoped>
.flow { position: relative; height: 100%; }
.lan { position: absolute; left: -24px; top: -16px; width: 798px; height: 432px; border: 2px dashed rgb(255 255 255 / 0.24); border-radius: 34px; background: rgb(255 255 255 / 0.025); }
.lan span { position: absolute; left: 324px; bottom: 14px; display: flex; align-items: center; gap: 9px; font-size: 21px; color: var(--fg-3); }
.lan .ph { font-size: 25px; }
.box { position: absolute; padding: 20px 22px; border: 1.5px solid var(--line); border-radius: 26px; background: #1d1f38; }
.box h2 { display: flex; align-items: center; gap: 11px; font-size: 26px; }
.box h2 .ph { font-size: 34px; color: var(--cream); }
.box > p { margin-top: 4px !important; font-size: 21px; line-height: 1.32 !important; color: var(--fg-2); }
.box > p.mono { font-size: 18px; color: var(--fg-3); }
.pc { left: 0; top: 8px; width: 276px; height: 384px; }
.job { margin-top: 14px; padding: 12px 16px 15px; border-radius: 18px; background: rgb(255 255 255 / 0.07); transition: opacity 0.5s, background 0.5s; }
.job h3 { font-size: 24px; }
.job p { margin-top: 2px !important; font-size: 20px; line-height: 1.3 !important; color: var(--fg-2); }
.tel { position: absolute !important; left: 550px; top: -8px; }
.cloud { left: 896px; top: 92px; width: 240px; transition: opacity 0.5s, border-color 0.5s; }
.cloud .never { display: flex; align-items: center; gap: 8px; margin-top: 14px !important; color: var(--no); }
.lane { position: absolute; height: 56px; transition: opacity 0.5s; }
.lane span { display: block; text-align: center; font-size: 20.5px; line-height: 27px; color: var(--fg); }
.line { position: absolute; left: 10px; right: 10px; top: 41px; height: 2px; background: rgb(255 255 255 / 0.3); }
.line::after { content: ''; position: absolute; right: 0; top: -5px; width: 10px; height: 10px; border: solid rgb(255 255 255 / 0.65); border-width: 2.5px 2.5px 0 0; rotate: 45deg; }
.left .line::after { right: auto; left: 0; rotate: -135deg; }
.lane b { position: absolute; left: 0; top: 25px; display: grid; place-items: center; width: 34px; height: 34px; border-radius: 50%; background: var(--cream); color: #1b2036; font-size: 22px; animation: go 3.2s ease-in-out var(--d) infinite backwards; }
.left b { animation-name: back; }
@keyframes go { 0% { transform: none; opacity: 0; } 14%, 70% { opacity: 1; } 84%, 100% { transform: translateX(var(--go)); opacity: 0; } }
@keyframes back { 0% { transform: translateX(var(--go)); opacity: 0; } 14%, 70% { opacity: 1; } 84%, 100% { transform: none; opacity: 0; } }
.at-1 :is(.n2, .n3), .at-2 :is(.n1, .n3), .at-3 :is(.n1, .n2) { opacity: 0.22; }
.at-1 .job.n1, .at-2 .job.n2 { background: rgb(228 227 188 / 0.17); }
.at-3 .cloud { border-color: var(--cream); }
.says { position: absolute; left: 0; right: 0; top: 436px; font-size: 26px; color: var(--fg); }
</style>
