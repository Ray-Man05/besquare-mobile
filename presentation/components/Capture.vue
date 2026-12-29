<!-- What the phone sends to the PC, read off the wire: the face request, then the voice one. Field names come from ai_service_client.dart; the values are examples. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const { focus } = useStep()
const at = computed(() => Math.min(Math.max(focus.value, 0), 1))
const shots = [
  {
    name: 'Visage', url: 'POST /face/scan-embeddings', icon: 'face',
    lines: [['sessionId', '"s1"'], ['classId', '"cl1"'], ['studentIds', '["e1", "e2", "e4", …]'], ['modelVersion', '"…sface-2021dec-int8-v1"'], ['box', 'position dans l’image'], ['embedding', '[0.021, -0.043, …] × 128']],
    checks: [['Image ou vidéo', 'absente', 'ok'], ['Nom, e-mail, matricule', 'absents', 'ok'], ['Accès du PC à Firebase', 'aucun', 'ok']],
    says: 'Vérifié deux fois : par un test automatique de l’application, et en écoutant le réseau.',
  },
  {
    name: 'Voix', url: 'POST /voice/transcribe', icon: 'wave',
    lines: [['audio', 'voice.wav, 28 s au plus'], ['rosterNames', '["Salmane Elouzi",'], ['', ' "Mohamed Aniss Hach", …]']],
    checks: [['Image ou vidéo', 'absente', 'ok'], ['Noms de la classe', 'présents', 'warn'], ['Son gardé sur le PC', 'aucun', 'ok']],
    says: 'Limite : les noms aident Whisper à les reconnaître. Ils restent sur le réseau local, en mémoire.',
  },
] as const
const shot = computed(() => shots[at.value])
</script>

<template>
  <div class="capture">
    <div class="win in" style="--i: 1">
      <header><i /> monitor_ai_traffic.py <span>port 8000, en mémoire</span></header>
      <div class="wire"><b><Ph name="phone" /></b><span v-for="k in 5" :key="k" :style="{ '--d': `${k * 0.62}s` }"><Ph :name="shot.icon" /></span><b><Ph name="laptop" /></b></div>
      <div :key="at" class="log">
        <p class="url">{{ shot.url }}</p>
        <p v-for="([k, v], i) in shot.lines" :key="i" :style="{ '--s': `${0.35 + i * 0.2}s` }"><span>{{ k }}</span>{{ v }}</p>
      </div>
    </div>
    <div class="side">
      <p class="tabs in"><span v-for="(s, i) in shots" :key="s.name" :class="{ now: i === at }">{{ s.name }}</span></p>
      <ul :key="at">
        <li v-for="([what, verdict, kind], i) in shot.checks" :key="what" :style="{ '--s': `${1.5 + i * 0.35}s` }"><span>{{ what }}</span><b :class="kind">{{ verdict }}</b></li>
      </ul>
      <p class="says">{{ shot.says }}</p>
    </div>
  </div>
</template>

<style scoped>
.capture { display: grid; grid-template-columns: 636px 1fr; gap: 50px; height: 100%; }
.win { align-self: start; overflow: hidden; height: 470px; border: 1px solid var(--line); border-radius: 24px; background: #0b111c; font-family: var(--mono); }
header { display: flex; align-items: center; gap: 12px; padding: 14px 24px 15px; border-bottom: 1px solid var(--line); background: rgb(255 255 255 / 0.05); font-size: 20px; letter-spacing: -0.02em; }
header i { width: 12px; height: 12px; border-radius: 50%; background: var(--ok); animation: blink 1.2s steps(2, jump-none) infinite; }
@keyframes blink { to { opacity: 0.25; } }
header span { margin-left: auto; font-size: 18px; color: var(--fg-3); }
.wire { position: relative; display: flex; justify-content: space-between; align-items: center; height: 96px; margin: 0 26px; }
.wire::before { content: ''; position: absolute; left: 60px; right: 60px; top: 47px; height: 2px; background: rgb(255 255 255 / 0.24); }
.wire b { position: relative; z-index: 1; display: grid; place-items: center; width: 60px; height: 60px; border-radius: 18px; background: #1c3a37; font-size: 36px; }
.wire span { position: absolute; left: 60px; top: 32px; display: grid; place-items: center; width: 32px; height: 32px; border-radius: 50%; background: var(--cream); color: #14203a; font-size: 21px; animation: go 3.1s linear var(--d) infinite backwards; }
@keyframes go { 0% { transform: none; opacity: 0; } 10%, 88% { opacity: 1; } 100% { transform: translateX(430px); opacity: 0; } }
.log { padding: 4px 26px 0; font-size: 20px; letter-spacing: -0.03em; }
.log p { display: grid; grid-template-columns: 158px 1fr; line-height: 1.9 !important; white-space: pre; color: var(--fg); }
.log .url { display: block; margin-bottom: 4px !important; font-size: 21px; color: var(--cream); }
.log p span { color: var(--fg-3); }
.slidev-page-active .log p:not(.url) { animation: line 0.4s ease-out var(--s) backwards; }
@keyframes line { from { opacity: 0; translate: -14px 0; } }
.tabs { display: flex; gap: 10px; }
.tabs span { padding: 7px 22px 9px; border: 1.5px solid var(--line); border-radius: 30px; font-size: 22px; color: var(--fg-2); transition: all 0.4s; }
.tabs .now { border-color: var(--cream); background: var(--cream); color: #14203a; font-weight: 500; }
ul { display: flex; flex-direction: column; margin-top: 20px !important; }
li { display: flex; justify-content: space-between; align-items: center; height: 78px; border-top: 1px solid var(--line); font-size: 25px; font-weight: 500; }
li b { padding: 6px 16px 8px; border: 2px solid var(--ok); border-radius: 12px; font-size: 22px; font-weight: 500; color: var(--ok); rotate: -3deg; }
li b.warn { border-color: var(--wait); color: var(--wait); }
.slidev-page-active li b { animation: stamp 0.42s cubic-bezier(0.3, 1.5, 0.5, 1) var(--s) backwards; }
@keyframes stamp { from { opacity: 0; scale: 1.9; } }
.says { margin-top: 10px !important; padding-top: 18px; border-top: 1px solid var(--line); font-size: 24px; line-height: 1.4 !important; color: var(--fg-2); }
</style>
