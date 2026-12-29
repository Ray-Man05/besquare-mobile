<!-- How long each piece of data lives: a bar that is cut short, or that goes on. -->
<script setup lang="ts">
const rows = [
  { icon: 'camera', name: 'Photo, vidéo', where: 'sur le téléphone', to: 23, text: 'Analysées sur place, jamais envoyées.' },
  { icon: 'mic', name: 'Son', where: 'en mémoire, sur le PC', to: 29, text: 'Effacé dès que le texte est prêt.' },
  { icon: 'face', name: 'Empreinte', where: 'SQLite, sur le PC', to: 72, text: 'Effacée quand l’étudiant retire son accord.' },
  { icon: 'check', name: 'Présence', where: 'Firestore', to: 100, text: 'Visible par l’étudiant, qui peut la contester.' },
] as const
</script>

<template>
  <div class="lives">
    <p class="time in"><span>pendant la séance</span><span>les semaines suivantes</span></p>
    <div v-for="(r, i) in rows" :key="r.name" class="row in" :style="{ '--i': i + 1 }">
      <h2><Ph :name="r.icon" /><span>{{ r.name }}<small>{{ r.where }}</small></span></h2>
      <div>
        <div class="track"><i :class="{ stays: r.to === 100 }" :style="{ '--to': `${r.to}%`, '--d': `${0.5 + i * 0.22}s` }"><b v-if="r.to < 100" /></i></div>
        <p>{{ r.text }}</p>
      </div>
    </div>
  </div>
</template>

<style scoped>
.lives { position: relative; }
.time { display: grid; grid-template-columns: 1fr 2fr; margin-left: 262px !important; font-size: 20px; color: var(--fg-3); }
.time span + span { padding-left: 14px; }
.row { display: grid; grid-template-columns: 236px 1fr; gap: 26px; align-items: center; height: 91px; border-top: 1px solid var(--line); }
.time + .row { border-top: 0; }
h2 { display: flex; align-items: center; gap: 14px; font-size: 25px; }
h2 .ph { font-size: 38px; color: var(--cream); }
h2 small { display: block; font-size: 18.5px; font-weight: 400; letter-spacing: 0; color: var(--fg-3); white-space: nowrap; }
.track { position: relative; height: 16px; border-radius: 8px; background: rgb(255 255 255 / 0.07); }
.track::after { content: ''; position: absolute; left: 33.33%; top: -8px; bottom: -8px; border-left: 2px dashed rgb(255 255 255 / 0.3); }
.track i { position: absolute; left: 0; top: 0; bottom: 0; width: var(--to); border-radius: 8px; background: linear-gradient(90deg, #7fb89a, var(--cream)); }
.slidev-page-active .track i { animation: live 1.5s var(--ease) var(--d) backwards; }
@keyframes live { from { width: 0; } }
.track i.stays { background: linear-gradient(90deg, #7fb89a, var(--cream) 70%, rgb(228 227 188 / 0.35)); }
.track b { position: absolute; right: -3px; top: -7px; width: 5px; height: 30px; border-radius: 3px; background: var(--no); }
.row p { margin-top: 9px !important; font-size: 22px; line-height: 1.25 !important; color: var(--fg-2); }
</style>
