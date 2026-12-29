<!-- One name called in class, followed from the microphone to the attendance. Each click adds a row. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const { step } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), 3))
// loud and quiet stretches of a drawn waveform: the name, a pause, the reply
const bars = Array.from({ length: 78 }, (_, i) => {
  const talk = i < 5 ? 0.05 : i < 42 ? 0.45 + 0.4 * Math.abs(Math.sin(i * 0.31)) : i < 51 ? 0.05 : i < 70 ? 0.4 + 0.5 * Math.abs(Math.sin(i * 0.42)) : 0.05
  return Math.max(0.06, talk * (0.45 + 0.55 * Math.abs(Math.sin(i * 2.17))))
})
const heard = [...'salman', '', ...'elouzi']
const listed = [...'salmaneelouzi']
</script>

<template>
  <div class="voice">
    <div class="row on">
      <div><h2>1. Enregistrer</h2><p>28 s au plus, en mémoire</p></div>
      <div class="wave"><i v-for="(b, i) in bars" :key="i" :class="{ quiet: b < 0.08 }" :style="{ '--h': b, '--d': `${-((i * 137) % 900)}ms` }" /></div>
    </div>
    <div class="row" :class="{ on: at >= 1 }">
      <div><h2>2. Transcrire</h2><p>faster-whisper, sur le PC</p></div>
      <p class="heard"><span>« salman el ouzi <em>présent</em> »</span></p>
    </div>
    <div class="row" :class="{ on: at >= 2 }">
      <div><h2>3. Rapprocher</h2><p>Sans accents ni espaces, dans la liste de la classe</p></div>
      <div class="letters">
        <p><i v-for="(l, i) in heard" :key="i" :class="{ gap: !l }">{{ l }}</i><span>entendu</span></p>
        <p><i v-for="(l, i) in listed" :key="i" :class="{ miss: i === 6 }">{{ l }}</i><span>liste</span></p>
        <p class="score">1 lettre d’écart sur 13, soit <strong>0,92</strong> de ressemblance. Le seuil est à 0,75.</p>
      </div>
    </div>
    <div class="row" :class="{ on: at >= 3 }">
      <div><h2>4. Décider</h2><p>Réponse dans les deux mots qui suivent</p></div>
      <div class="rules">
        <span class="yes"><Ph name="check" /> présent, oui, hna</span>
        <span class="no"><Ph name="cross" /> absent, pas présent, non</span>
        <span class="ask"><Ph name="users" /> deux noms trop proches : à la main</span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.voice { display: flex; flex-direction: column; gap: 12px; }
.row { display: grid; grid-template-columns: 286px 1fr; gap: 34px; align-items: center; min-height: 94px; opacity: 0.16; transition: opacity 0.6s; }
.row.on { opacity: 1; }
.row + .row { padding-top: 12px; border-top: 1px solid var(--line); }
.row > div > p { margin-top: 3px !important; font-size: 21px; line-height: 1.32 !important; color: var(--fg-2); }
.wave { display: flex; align-items: center; gap: 5px; height: 84px; }
.wave i { flex: 1; height: calc(var(--h) * 84px); border-radius: 4px; background: var(--cream); animation: talk 0.9s ease-in-out var(--d) infinite alternate; }
.wave i.quiet { background: rgb(255 255 255 / 0.3); animation: none; }
@keyframes talk { to { transform: scaleY(0.55); } }
.heard { font-family: var(--mono); font-size: 39px; letter-spacing: -0.04em; }
.heard span { display: inline-block; clip-path: inset(0 100% 0 0); }
.on .heard span { clip-path: inset(0); transition: clip-path 1.5s steps(28); }
.letters p { display: flex; gap: 6px; align-items: center; margin-bottom: 6px !important; }
.letters i { display: grid; place-items: center; width: 49px; height: 49px; border-radius: 11px; background: rgb(255 255 255 / 0.09); font-family: var(--mono); font-style: normal; font-size: 28px; color: var(--fg); }
.letters i.gap { border: 2px dashed var(--wait); background: none; }
.letters i.miss { background: var(--wait); color: #2b2210; }
.letters span { margin-left: 10px; font-size: 20px; color: var(--fg-3); }
.row > .letters > .score { display: block; margin: 10px 0 0 !important; font-size: 23px; color: var(--fg-2); }
.score strong { font-size: 27px; color: var(--cream); }
.rules { display: flex; flex-wrap: wrap; gap: 10px 12px; }
.rules span { display: flex; align-items: center; gap: 10px; padding: 9px 20px 10px 14px; border-radius: 30px; background: rgb(255 255 255 / 0.08); font-size: 22px; }
.rules .ph { font-size: 28px; }
.yes .ph { color: var(--ok); }
.no .ph { color: var(--no); }
.ask .ph { color: var(--wait); }
</style>
