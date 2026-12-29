<!-- The app taken apart: the screen, the state it reads, the collections underneath. Data climbs between the plates. -->
<script setup lang="ts">
const collections = ['users', 'classes', 'sessions', 'attendance', 'complaints', 'notifications']
const beams = [[18, 20], [82, 26], [50, 52], [22, 80], [80, 84]]
</script>

<template>
  <div class="scene">
    <div class="stack">
      <div class="plate base"><b>Cloud Firestore</b><span v-for="c in collections" :key="c">{{ c }}</span></div>
      <div class="plate state"><b>AppState</b><i v-for="n in 7" :key="n" :style="{ width: `${[78, 52, 66, 40, 72, 58, 46][n - 1]}%` }" /></div>
      <div class="plate glass"><img src="/screens/prof_home.webp" alt=""></div>
      <i v-for="([x, y], n) in beams" :key="n" class="beam" :style="{ left: `${x}%`, top: `${y}%`, '--d': `${n * 0.55}s` }"><i /></i>
    </div>
  </div>
</template>

<style scoped>
.scene { position: absolute; right: -10px; top: 0; width: 760px; height: 720px; perspective: 2600px; }
.stack { position: absolute; left: 50%; top: 50%; width: 286px; height: 620px; margin: -318px 0 0 -128px; transform-style: preserve-3d; transform: rotateX(54deg) rotateZ(-40deg); --gap: 205px; animation: open 1.6s var(--ease) 0.25s backwards, turn 14s ease-in-out 1.9s infinite alternate; }
@keyframes open { from { --gap: 0px; transform: rotateX(20deg) rotateZ(-12deg) scale(0.92); } }
@keyframes turn { to { transform: rotateX(57deg) rotateZ(-33deg); } }
@property --gap { syntax: '<length>'; inherits: true; initial-value: 205px; }
.plate { position: absolute; inset: 0; border-radius: 42px; }
.glass { overflow: hidden; border: 5px solid #0a0d14; outline: 2px solid #6b80ad; transform: translateZ(var(--gap)); box-shadow: 0 0 60px rgb(0 0 0 / 0.45); }
.glass img { display: block; width: 100%; height: 100%; object-fit: cover; }
.state { display: flex; flex-direction: column; gap: 20px; padding: 40px 34px; border: 2px solid rgb(143 168 214 / 0.75); background: rgb(47 70 111 / 0.62); }
.state i { height: 13px; border-radius: 7px; background: rgb(143 168 214 / 0.55); }
.base { display: grid; grid-template-columns: 1fr; align-content: start; gap: 13px; padding: 36px 30px; border: 2px solid rgb(228 227 188 / 0.7); background: rgb(31 68 82 / 0.85); transform: translateZ(calc(-1 * var(--gap))); }
b { font-size: 31px; font-weight: 500; color: var(--fg); margin-bottom: 10px; }
.base span { padding: 12px 18px; border-radius: 13px; background: rgb(228 227 188 / 0.16); font-family: var(--mono); font-size: 21px; color: var(--cream); }
/* a beam stands along the z axis, from the lowest plate to the screen */
.beam { position: absolute; width: 3px; height: calc(2 * var(--gap)); transform-origin: top; transform: translateZ(var(--gap)) rotateX(-90deg); background: linear-gradient(rgb(228 227 188 / 0.65), rgb(228 227 188 / 0.12)); }
.beam > i { position: absolute; left: -4px; width: 11px; height: 11px; border-radius: 50%; background: #fffbe0; box-shadow: 0 0 16px 5px rgb(228 227 188 / 0.75); animation: climb 2.7s linear var(--d) infinite backwards; }
@keyframes climb { from { top: 100%; opacity: 0; } 12%, 88% { opacity: 1; } to { top: 0; opacity: 0; } }
</style>
