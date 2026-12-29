<!-- The app's data loop: an action goes down to Firestore, the listener brings the change back up to the screen. -->
<script setup lang="ts">
const layers = [
  { icon: 'squares', name: 'Écrans', text: 'Des widgets, redessinés à chaque changement' },
  { icon: 'users', name: 'AppState', text: 'Un seul ChangeNotifier, partagé avec Provider' },
  { icon: 'chart', name: 'Cloud Firestore', text: 'Écoutes en temps réel, ouvertes selon le rôle' },
] as const
const lanes = [
  { down: 'touche « Valider »', up: 'notifyListeners()' },
  { down: 'écriture', up: 'snapshots()' },
]
</script>

<template>
  <div class="loop">
    <template v-for="(l, i) in layers" :key="l.name">
      <div class="card layer in" :style="{ '--i': i * 2 + 1 }"><Ph :name="l.icon" /><div><h2>{{ l.name }}</h2><p>{{ l.text }}</p></div></div>
      <div v-if="lanes[i]" class="lanes in" :style="{ '--i': i * 2 + 2 }">
        <span class="lane down"><i :style="{ '--d': `${i * 0.7}s` }" />{{ lanes[i].down }}</span>
        <span class="lane up"><i :style="{ '--d': `${2.5 - i * 0.7}s` }" />{{ lanes[i].up }}</span>
      </div>
    </template>
  </div>
</template>

<style scoped>
.layer { display: flex; align-items: center; gap: 20px; padding: 12px 24px 14px; }
.layer .ph { font-size: 44px; color: var(--cream); }
.layer p { margin-top: 2px !important; font-size: 21px; color: var(--fg-2); }
.lanes { display: grid; grid-template-columns: 1fr 1fr; height: 58px; padding: 0 34px; }
.lane { position: relative; display: flex; align-items: center; padding-left: 26px; font-family: var(--mono); font-size: 18px; color: var(--fg-2); }
.lane::before { content: ''; position: absolute; left: 0; top: 7px; bottom: 7px; width: 2px; background: rgb(255 255 255 / 0.25); }
.lane::after { content: ''; position: absolute; left: -5px; width: 9px; height: 9px; border: solid rgb(255 255 255 / 0.55); border-width: 0 2.5px 2.5px 0; }
.down::after { bottom: 8px; rotate: 45deg; }
.up::after { top: 8px; rotate: -135deg; }
.lane i { position: absolute; z-index: 1; left: -4px; width: 10px; height: 10px; border-radius: 50%; background: var(--cream); box-shadow: 0 0 14px 3px rgb(228 227 188 / 0.6); opacity: 0; animation: fall 3.4s linear var(--d) infinite; }
.up i { animation-name: climb; }
@keyframes fall { 0% { top: 4px; opacity: 0; } 4% { opacity: 1; } 20% { top: 44px; opacity: 1; } 24%, 100% { top: 46px; opacity: 0; } }
@keyframes climb { 0% { top: 44px; opacity: 0; } 4% { opacity: 1; } 20% { top: 6px; opacity: 1; } 24%, 100% { top: 4px; opacity: 0; } }
</style>
