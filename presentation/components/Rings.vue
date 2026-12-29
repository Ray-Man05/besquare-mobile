<!-- Four protections around one attendance: their names travel along the rings. -->
<script setup lang="ts">
const rings = [
  { r: 128, word: 'validation humaine', n: 2, s: 46 },
  { r: 186, word: 'règles d’accès', n: 4, s: -62 },
  { r: 244, word: 'moindre privilège', n: 4, s: 78 },
  { r: 302, word: 'consentement', n: 6, s: -96 },
]
</script>

<template>
  <div class="scene">
    <svg viewBox="-340 -340 680 680" width="700" height="700" aria-label="Quatre protections autour d’une présence : validation humaine, règles d’accès, moindre privilège, consentement">
      <circle r="78" class="core" />
      <text class="seal" y="38">{{ String.fromCodePoint(0xE40C) }}</text>
      <g v-for="(k, i) in rings" :key="k.word" class="ring" :style="{ '--s': `${Math.abs(k.s)}s`, '--dir': k.s < 0 ? 'reverse' : 'normal', '--i': i }">
        <path :id="`ring${i}`" :d="`M0 ${-k.r}A${k.r} ${k.r} 0 1 1 -0.01 ${-k.r}`" />
        <circle :r="k.r" class="band" />
        <text dy="9"><textPath :href="`#ring${i}`" :textLength="2 * Math.PI * k.r - 4">{{ `${k.word}\u00A0\u00A0·\u00A0\u00A0`.repeat(k.n) }}</textPath></text>
      </g>
    </svg>
  </div>
</template>

<style scoped>
.scene { position: absolute !important; right: -14px; top: 10px; perspective: 1500px; }
svg { overflow: visible; font-family: var(--sans); animation: sway 13s ease-in-out infinite alternate; }
@keyframes sway { from { transform: rotateX(20deg) rotateY(-26deg); } to { transform: rotateX(30deg) rotateY(16deg); } }
.core { fill: rgb(159 211 176 / 0.16); stroke: var(--ok); stroke-width: 2.5; }
.seal { text-anchor: middle; font-family: Phosphor; font-weight: 300; font-size: 78px; fill: var(--ok); }
.ring { animation: spin var(--s) linear infinite var(--dir); }
.ring path { fill: none; }
.band { fill: none; stroke: rgb(255 255 255 / calc(0.13 - var(--i) * 0.018)); stroke-width: 44; }
.ring text { font-size: 27px; font-weight: 500; fill: var(--cream); fill-opacity: calc(1 - var(--i) * 0.13); }
@keyframes spin { to { rotate: 360deg; } }
</style>
