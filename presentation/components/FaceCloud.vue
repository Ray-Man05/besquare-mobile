<!-- 128 points: a face in relief, then the 16 × 8 numbers that stand for it. A drawing, not a real person. -->
<script setup lang="ts">
import { onMounted, ref, watch } from 'vue'
import { smooth, useClock, useStep } from '../logic/motion'

const SIZE = 660
const LOOP = 12
const { step, live } = useStep()
const t = useClock(() => live.value && step.value >= 0)
const canvas = ref<HTMLCanvasElement>()
const numbers = ref(0) // 0: the face, 1: the numbers

// the face, in units where the head is about 66 wide and 91 high; the third coordinate is the relief
const points: number[][] = []
const relief = (x: number, y: number) => 30 * Math.sqrt(Math.max(0, 1 - (x / 40) ** 2 - (y / 54) ** 2))
const put = (x: number, y: number, lift = 0) => points.push([x, y, relief(x, y) + lift])
function arc(n: number, cx: number, cy: number, rx: number, ry: number, from: number, to: number, lift = 0) {
  for (let i = 0; i < n; i++) {
    const a = (from + (to - from) * i / (n - 1)) * Math.PI
    put(cx + rx * Math.cos(a), cy + ry * Math.sin(a), lift)
  }
}
arc(19, 0, -8, 33, 37, 1, 2) // skull
for (let i = 1; i <= 21; i++) { // jaw, narrower at the chin
  const a = i / 22 * Math.PI
  put(33 * Math.cos(a) * (1 - 0.2 * Math.sin(a) ** 2), -8 + 54 * Math.sin(a))
}
arc(12, 0, -21, 21, 11, 1.05, 1.95) // forehead
for (const s of [-1, 1]) {
  arc(7, 14 * s, -14, 9, 4, 1.1, 1.9, 3) // brow
  arc(8, 14 * s, -6, 6.5, 3.2, 0, 1.75, 1) // eye
  put(14 * s, -6, 2)
  for (const [x, y] of [[21, 7], [16, 15], [23, 17], [18, 25]]) put(x * s, y) // cheek
}
for (let i = 0; i < 5; i++) put(0, -6 + i * 4, 3 + i * 1.8) // nose
arc(7, 0, 12, 6.5, 3, 0, 1, 7)
arc(14, 0, 26, 12, 4.8, 0, 2 - 1 / 7, 3) // mouth
for (let i = -2; i <= 2; i++) put(i * 3.5, 26, 3)
arc(5, 0, 35, 9, 4, 0.1, 0.9) // chin

// YuNet's five landmarks: both eyes, tip of the nose, corners of the mouth
const landmarks = [[-14, -6], [14, -6], [0, 13], [-12, 26], [12, 26]].map(([x, y]) => [x, y, relief(x, y) + 4])
const edges = points.flatMap((p, i) => points
  .map((q, j) => [j, Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2])])
  .filter(([j, d]) => j > i && d < 13).sort((a, b) => a[1] - b[1]).slice(0, 3).map(([j]) => [i, j]))
const values = points.map((_, i) => Math.sin(i * 12.9898 + 4) * 0.62 + Math.sin(i * 4.1) * 0.38) // made up, between -1 and 1
const between = (a: number, b: number, k: number) => a + (b - a) * k
const clamp = (v: number) => Math.min(1, Math.max(0, v))

function draw(time: number) {
  const c = canvas.value?.getContext('2d')
  if (!c)
    return
  const u = time % LOOP
  const k = u < 4.6 ? 0 : u < 6.6 ? (u - 4.6) / 2 : u < 10 ? 1 : 1 - (u - 10) / 2
  numbers.value = smooth(k)
  const turn = 0.52 * Math.sin(time * 0.6 + 0.4)
  const nod = 0.09 * Math.sin(time * 0.43)
  const place = ([x, y, z]: number[]) => {
    const x1 = x * Math.cos(turn) + z * Math.sin(turn)
    const z1 = z * Math.cos(turn) - x * Math.sin(turn)
    const y1 = y * Math.cos(nod) - z1 * Math.sin(nod)
    const z2 = z1 * Math.cos(nod) + y * Math.sin(nod)
    const near = 150 / (150 - z2)
    return [x1 * near * 5.6, y1 * near * 5.6, clamp((z2 + 34) / 68)]
  }
  const dots = points.map((p, i) => {
    const [x, y, depth] = place(p)
    const col = i % 16
    const m = smooth(clamp(k * 1.7 - 0.7 * col / 15))
    return [between(x, (col - 7.5) * 38, m), between(y, (Math.floor(i / 16) - 3.5) * 38, m), depth, m]
  })
  c.setTransform(2, 0, 0, 2, SIZE, SIZE)
  c.clearRect(-SIZE / 2, -SIZE / 2, SIZE, SIZE)
  c.lineWidth = 1.2
  for (const [i, j] of edges) {
    const [a, b] = [dots[i], dots[j]]
    const alpha = 0.6 * (1 - Math.max(a[3], b[3])) * (a[2] + b[2]) / 2
    if (alpha < 0.01)
      continue
    c.strokeStyle = `rgb(156 160 224 / ${alpha})`
    c.beginPath()
    c.moveTo(a[0], a[1])
    c.lineTo(b[0], b[1])
    c.stroke()
  }
  dots.forEach(([x, y, depth, m], i) => {
    const v = values[i]
    const size = between(3.4 + 4 * depth, 31, m)
    const [r, g, b] = v < 0 ? [between(228, 132, m), between(227, 138, m), between(188, 226, m)] : [228, 227, 188]
    c.fillStyle = `rgb(${r} ${g} ${b} / ${between(0.3 + 0.7 * depth, 0.1 + 0.9 * Math.abs(v), m)})`
    c.beginPath()
    c.roundRect(x - size / 2, y - size / 2, size, size, between(size / 2, 7, m))
    c.fill()
  })
  const face = 1 - numbers.value
  if (face > 0.01) {
    // what the detector returns: a box and five landmarks
    c.strokeStyle = `rgb(228 227 188 / ${0.9 * face})`
    c.lineWidth = 2.5
    for (const [sx, sy] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) {
      c.beginPath()
      c.moveTo(sx * 236, sy * 292 - sy * 44)
      c.lineTo(sx * 236, sy * 292)
      c.lineTo(sx * 236 - sx * 44, sy * 292)
      c.stroke()
    }
    for (const p of landmarks) {
      const [x, y] = place(p)
      c.fillStyle = `rgb(255 255 255 / ${face})`
      c.beginPath()
      c.arc(x, y, 5, 0, 7)
      c.fill()
      c.beginPath()
      c.arc(x, y, 11, 0, 7)
      c.stroke()
    }
  }
}
watch(t, draw)
onMounted(() => draw(1.6))
</script>

<template>
  <div class="cloud">
    <canvas ref="canvas" :width="SIZE * 2" :height="SIZE * 2" aria-label="Un visage dessiné par 128 points, qui devient une grille de 128 nombres" />
    <p :style="{ opacity: 1 - numbers }">Un visage</p>
    <p :style="{ opacity: numbers }">128 nombres</p>
  </div>
</template>

<style scoped>
.cloud { position: absolute !important; right: 24px; top: 14px; width: 660px; height: 690px; }
canvas { width: 660px; height: 660px; }
p { position: absolute; left: 0; right: 0; bottom: 0; text-align: center; font-size: 27px; font-weight: 500; color: var(--cream); }
</style>
