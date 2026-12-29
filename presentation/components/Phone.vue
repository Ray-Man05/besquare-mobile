<!--
  An iPhone 17 Pro around a simulator capture: `shot` is an image of public/screens, `clip` a video of public/clips.
  Lengths are in points of the real device (402 × 874 pt screen, 436 × 908 pt body) times `--u`, the scale set by `w`.
  A tilt (`rx`, `ry`, `rz`) gives it its thickness: a pile of slabs behind the glass.
-->
<script setup lang="ts">
import { useIsSlideActive, useNav, useSlideContext } from '@slidev/client'
import { computed, onMounted, ref, watch } from 'vue'

const props = withDefaults(defineProps<{
  shot?: string
  clip?: string
  w?: number
  rx?: number
  ry?: number
  rz?: number
  play?: boolean // clip: wait until true
  loop?: boolean
  float?: boolean
  dim?: boolean
}>(), { w: 300, rx: 0, ry: 0, rz: 0, play: true })

const { $renderContext } = useSlideContext()
const { isPrintMode } = useNav()
const active = useIsSlideActive()
const video = ref<HTMLVideoElement>()
// thumbnails, presenter previews and exports show the clip's last picture instead of a player
const still = computed(() => isPrintMode.value || !['slide', 'presenter'].includes($renderContext.value))
const solid = computed(() => !!(props.rx || props.ry || props.rz))
const slabs = Array.from({ length: 26 }, (_, i) => i / 25)

function sync() {
  const v = video.value
  if (!v)
    return
  if (active.value && props.play) {
    v.currentTime = 0
    v.play().catch(() => {}) // a browser may refuse before the first click: the first picture stays
  }
  else {
    v.pause()
  }
}
watch([active, () => props.play, () => props.clip], sync, { flush: 'post' })
onMounted(sync)
</script>

<template>
  <div class="phone" :class="{ solid, float, dim }" :style="{ '--u': `${w / 436}px`, '--rx': `${rx}deg`, '--ry': `${ry}deg`, '--rz': `${rz}deg` }">
    <i class="shadow" />
    <div class="device">
      <template v-if="solid">
        <i v-for="z in slabs" :key="z" class="slab" :class="{ keys: z > 0.3 && z < 0.7 }" :style="{ '--z': z, '--lit': Math.sin(Math.PI * z) }" />
      </template>
      <div class="front">
        <i v-if="!solid" class="keys" />
        <div class="screen">
          <video v-if="clip && !still" ref="video" :src="`/clips/${clip}.mp4`" :poster="`/clips/${clip}.webp`" :loop="loop" muted playsinline preload="auto" />
          <img v-else :src="clip ? `/clips/${clip}-end.webp` : `/screens/${shot}.webp`" alt="">
          <slot />
        </div>
        <i class="glass" />
      </div>
    </div>
  </div>
</template>

<style scoped>
.phone { position: relative; flex: none; width: calc(436 * var(--u)); height: calc(908 * var(--u)); perspective: calc(2600 * var(--u)); transition: opacity 0.6s ease, filter 0.6s ease; }
.device { position: absolute; inset: 0; transform-style: preserve-3d; transform: rotateX(var(--rx)) rotateY(var(--ry)) rotateZ(var(--rz)); transition: transform 1s var(--ease); }
.dim { opacity: 0.32; }
.phone.float .device { animation: float 9s ease-in-out infinite alternate; }
@keyframes float {
  from { transform: translateY(calc(-7 * var(--u))) rotateX(var(--rx)) rotateY(var(--ry)) rotateZ(var(--rz)); }
  to { transform: translateY(calc(9 * var(--u))) rotateX(calc(var(--rx) - 1.5deg)) rotateY(calc(var(--ry) * 0.78)) rotateZ(var(--rz)); }
}
.shadow { position: absolute; inset: 6% 2% -3%; border-radius: calc(90 * var(--u)); background: rgb(0 0 0 / 0.62); filter: blur(calc(42 * var(--u))); transform: translateY(calc(26 * var(--u))); }

/* body: anodised blue aluminium, then the black border of the glass, then the screen */
.front, .slab { position: absolute; inset: 0; border-radius: calc(80 * var(--u)); }
.front {
  background: linear-gradient(118deg, #90a4cc, #4a5f8a 16%, #2c3c5c 38%, #51658f 62%, #25334f 82%, #7f94bd);
  box-shadow: inset 0 0 0 calc(0.8 * var(--u)) rgb(255 255 255 / 0.34);
}
.solid .front { transform: translateZ(calc(26.5 * var(--u))); }
.front::before { content: ''; position: absolute; inset: calc(3.6 * var(--u)); border-radius: calc(76.4 * var(--u)); background: #040507; box-shadow: 0 0 0 calc(0.9 * var(--u)) #0b0f18; }
.screen { position: absolute; inset: calc(17 * var(--u)); overflow: hidden; border-radius: calc(62 * var(--u)); background: #f7f5f1; }
.screen > :is(img, video) { display: block; width: 100%; height: 100%; object-fit: cover; }
.glass { position: absolute; inset: calc(3.6 * var(--u)); border-radius: calc(76.4 * var(--u)); background: linear-gradient(115deg, rgb(255 255 255 / 0.11), transparent 17% 84%, rgb(255 255 255 / 0.05)); pointer-events: none; }
.slab { background: color-mix(in oklab, #1b2740, #6b80ad calc(var(--lit) * 78%)); transform: translateZ(calc((var(--z) * 52 - 26) * var(--u))); }

/* side buttons: action and volume on the left, power on the right */
.keys::before, .keys::after { content: ''; position: absolute; }
i.keys:not(.slab) { position: absolute; inset: 0; }
.keys::before {
  left: calc(-3 * var(--u)); top: calc(160 * var(--u)); width: calc(6 * var(--u)); height: calc(204 * var(--u));
  --k: #465a84;
  background: linear-gradient(var(--k), var(--k)) 0 0 / 100% calc(34 * var(--u)) no-repeat, linear-gradient(var(--k), var(--k)) 0 calc(61 * var(--u)) / 100% calc(64 * var(--u)) no-repeat, linear-gradient(var(--k), var(--k)) 0 calc(140 * var(--u)) / 100% calc(64 * var(--u)) no-repeat;
  border-radius: calc(3 * var(--u));
}
.keys::after { right: calc(-3 * var(--u)); top: calc(262 * var(--u)); width: calc(6 * var(--u)); height: calc(102 * var(--u)); background: #465a84; border-radius: calc(3 * var(--u)); }
.front > .keys { z-index: -1; }
@media (prefers-reduced-motion: reduce) { .phone.float .device { animation: none; } }
</style>
