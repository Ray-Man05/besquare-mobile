<!-- One classroom, drawn, seen by each step of the scan. Clicks: capture, detect, encode, compare, validate. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useClock, useStep } from '../logic/motion'

const { step, live } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), 4))
const t = useClock(() => live.value && step.value === 0)
const frame = computed(() => (live.value ? Math.floor(t.value * 1.6) % 8 : 7) + 1)

const steps = [
  { title: '1. Capturer', text: '30 s de vidéo, ou 8 photos sur iPhone.' },
  { title: '2. Détecter', text: 'YuNet, 232 Ko : visages de 24 px et plus.' },
  { title: '3. Encoder', text: 'SFace, 9,9 Mo : 128 nombres par visage.' },
  { title: '4. Comparer', text: 'Sur le PC : seuil 0,363, vu dans 2 images.' },
  { title: '5. Valider', text: 'Noms pré-cochés, le professeur confirme.' },
]
// back row first; `far` is under 24 px, `odd` is found but matches nobody
const people = [
  { x: 96, y: 92, r: 17 }, { x: 226, y: 84, r: 17 }, { x: 352, y: 92, r: 17 }, { x: 470, y: 84, r: 17 }, { x: 556, y: 58, r: 8, far: true },
  { x: 56, y: 204, r: 25 }, { x: 204, y: 196, r: 25, odd: true }, { x: 382, y: 204, r: 25 }, { x: 530, y: 196, r: 25 },
  { x: 120, y: 346, r: 36 }, { x: 300, y: 338, r: 36 }, { x: 482, y: 348, r: 36 },
]
const HERO = 10
const body = (r: number) => `M${-2 * r} ${3.6 * r}C${-2 * r} ${1.9 * r} ${-1.3 * r} ${1.62 * r} ${-0.5 * r} ${1.5 * r}L${-0.42 * r} ${0.7 * r}H${0.42 * r}L${0.5 * r} ${1.5 * r}C${1.3 * r} ${1.62 * r} ${2 * r} ${1.9 * r} ${2 * r} ${3.6 * r}Z`
const hair = (r: number) => `M${-r} ${0.12 * r}A${r} ${r} 0 1 1 ${r} ${0.12 * r}C${0.72 * r} ${-0.62 * r} ${-0.1 * r} ${-0.35 * r} ${-0.42 * r} ${-0.62 * r}C${-0.62 * r} ${-0.3 * r} ${-0.9 * r} ${-0.2 * r} ${-r} ${0.12 * r}Z`
const marks = [[-0.36, -0.12], [0.36, -0.12], [0, 0.22], [-0.27, 0.55], [0.27, 0.55]]
const corners = (w: number, h: number, l: number) => `M${-w} ${-h + l}V${-h}H${-w + l}M${w - l} ${-h}H${w}V${-h + l}M${w} ${h - l}V${h}H${w - l}M${-w + l} ${h}H${-w}V${h - l}`
// 8 × 16 cells filling a box 2w × 2h, sorted into six shades (made up, one draw per person)
function cells(seed: number, w: number, h: number) {
  const paths = ['', '', '', '', '', '']
  for (let i = 0; i < 128; i++) {
    const v = Math.abs(Math.sin(i * 12.9898 + seed * 7.31) * 43758.5453) % 6
    const [cw, ch] = [w / 4, h / 8]
    paths[Math.floor(v)] += `M${-w + (i % 8) * cw + cw * 0.08} ${-h + Math.floor(i / 8) * ch + ch * 0.08}h${cw * 0.84}v${ch * 0.84}h${-cw * 0.84}z`
  }
  return paths
}
const shades = ['#e4e3bc', '#e4e3bc', '#e4e3bc', '#9aa0e6', '#9aa0e6', '#9aa0e6']
const alphas = [1, 0.62, 0.3, 0.3, 0.62, 1]
const prints = people.map((p, i) => cells(i, p.r * 1.25, p.r * 1.5))
const big = cells(HERO, 76, 122)
const stored = cells(HERO + 0.004, 76, 122) // the same face another day: close, not equal
const axis = (v: number) => 34 + v * 520
</script>

<template>
  <div class="pipe">
    <Steps :steps="steps" :at="at" class="list" />
    <svg viewBox="0 0 590 500" width="590" height="500" :class="`s${at}`" aria-label="Schéma d’une classe vue par le scan facial">
      <g class="class">
        <g v-for="(p, i) in people" :key="i" :transform="`translate(${p.x} ${p.y})`" class="who">
          <path :d="body(p.r)" /><circle :r="p.r" /><path :d="hair(p.r)" class="hair" />
        </g>
      </g>
      <g class="shoot">
        <path :d="corners(290, 236, 46)" transform="translate(295 250)" class="view" />
        <rect class="scan" x="8" y="14" width="574" height="70" fill="url(#beam)" />
        <g transform="translate(28 470)"><circle cx="6" cy="-7" r="7" class="rec" /><text x="24">image {{ frame }} / 8</text></g>
      </g>
      <g v-for="(p, i) in people" :key="`f${i}`" :transform="`translate(${p.x} ${p.y})`" :style="{ '--d': `${i * 70}ms` }" :class="{ far: p.far, odd: p.odd }">
        <g class="box">
          <rect :x="-p.r * 1.25" :y="-p.r * 1.4" :width="p.r * 2.5" :height="p.r * 2.9" :rx="p.r * 0.3" />
          <g v-if="!p.far" class="marks"><circle v-for="m in marks" :key="m[0] + m[1]" :cx="m[0] * p.r" :cy="m[1] * p.r" :r="Math.max(2, p.r * 0.1)" /></g>
        </g>
        <g v-if="!p.far" class="print"><path v-for="(d, k) in prints[i]" :key="k" :d="d" :fill="shades[k]" :opacity="alphas[k]" /></g>
        <g v-if="!p.far" class="verdict" :transform="`translate(${p.r * 1.25} ${-p.r * 1.4})`"><circle r="14" /><text y="6.5">{{ p.odd ? '?' : '✓' }}</text></g>
        <text v-if="p.far" class="small" y="34">trop petit</text>
      </g>
      <g class="compare">
        <g transform="translate(110 138)"><path v-for="(d, k) in big" :key="k" :d="d" :fill="shades[k]" :opacity="alphas[k]" /></g>
        <g transform="translate(478 138)"><path v-for="(d, k) in stored" :key="k" :d="d" :fill="shades[k]" :opacity="alphas[k]" /></g>
        <text x="110" y="292" class="cap">dans la salle</text><text x="478" y="292" class="cap">à l’inscription</text>
        <path d="M206 138H382" class="link" /><text x="294" y="122" class="cap strong">même angle ?</text><text x="294" y="170" class="cap">cosinus</text>
        <rect :x="axis(0.363)" y="372" :width="axis(1) - axis(0.363)" height="26" rx="6" class="ok" />
        <path :d="`M${axis(0)} 398H${axis(1)}`" class="line" /><path :d="`M${axis(0.363)} 362V408`" class="seuil" />
        <text :x="axis(0.363)" y="434" class="cap strong">seuil 0,363</text><text :x="axis(0) + 4" y="434" class="cap">0</text><text :x="axis(1) - 4" y="434" class="cap">1</text>
        <circle :cx="axis(0.5)" cy="385" r="8" class="second" /><circle :cx="axis(0.74)" cy="385" r="11" class="first" />
        <text :x="axis(0.74)" y="358" class="cap strong">1er</text><text :x="axis(0.5)" y="358" class="cap">2e</text>
        <text :x="axis(0.72)" y="472" class="cap">avance d’au moins 0,08 sur le 2e</text>
      </g>
      <defs><linearGradient id="beam" x2="0" y2="1"><stop stop-color="#e4e3bc" stop-opacity="0" /><stop offset="0.94" stop-color="#e4e3bc" stop-opacity="0.3" /><stop offset="1" stop-color="#fffbe0" /></linearGradient></defs>
    </svg>
  </div>
</template>

<style scoped>
.pipe { display: grid; grid-template-columns: 500px 590px; justify-content: space-between; height: 100%; }
.list { gap: 4px; }
.list :deep(p) { font-size: 21.5px; }
svg { margin-top: -14px; overflow: visible; font-family: var(--sans); }
g, rect { transition: opacity 0.6s ease; }
.who path { fill: #34375f; }
.who circle { fill: #6a6f9f; }
.who .hair { fill: #23264a; }
.shoot, .box, .print, .verdict, .compare, .small { opacity: 0; }
.view { fill: none; stroke: var(--fg); stroke-width: 4; stroke-linecap: round; }
.scan { animation: scan 2.6s ease-in-out infinite alternate; }
@keyframes scan { to { transform: translateY(400px); } }
.rec { fill: #ff6961; animation: blink 1.1s steps(2, jump-none) infinite; }
@keyframes blink { to { opacity: 0.2; } }
.shoot text { font-family: var(--mono); font-size: 22px; fill: var(--fg); }
.box rect { fill: rgb(228 227 188 / 0.08); stroke: var(--cream); stroke-width: 2.5; }
.marks circle { fill: #fff; }
.far .box rect { fill: none; stroke: var(--no); stroke-dasharray: 5 4; }
.small { text-anchor: middle; font-size: 18px; fill: var(--no); }
.verdict circle { fill: var(--ok); }
.verdict text { text-anchor: middle; font-size: 18px; font-weight: 500; fill: #10261a; }
.odd .verdict circle { fill: var(--wait); }
.cap { text-anchor: middle; font-size: 20px; fill: var(--fg-2); }
.cap.strong { font-weight: 500; fill: var(--fg); }
.link { fill: none; stroke: var(--fg-3); stroke-width: 2.5; stroke-dasharray: 2 9; stroke-linecap: round; }
.ok { fill: rgb(159 211 176 / 0.26); }
.line { stroke: var(--fg-3); stroke-width: 2.5; }
.seuil { stroke: var(--cream); stroke-width: 3.5; }
.first { fill: var(--ok); }
.second { fill: none; stroke: var(--fg-2); stroke-width: 2.5; }

.s0 .shoot, .s1 .box, .s1 .small, .s2 .print, .s3 .compare, .s4 :is(.box, .verdict) { opacity: 1; }
:is(.s1, .s4) :is(.box, .verdict), .s2 .print { transition-delay: var(--d); }
.s2 .class { opacity: 0.16; }
.s3 .class { opacity: 0; }
.s4 .marks, .s4 .far { opacity: 0; }
.s4 .box rect { stroke: var(--ok); fill: rgb(159 211 176 / 0.12); }
.s4 .odd .box rect { stroke: var(--wait); stroke-dasharray: 8 6; fill: none; }
</style>
