<!--
  A camera on simulator captures. `views`: { shot, x, y, scale } where (x, y), in points of the 402 × 874 pt screen,
  is what the camera centres. Click i moves to view i; `marks` (same units) are outlined on arrival.
-->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const props = defineProps<{ views: { shot: string, x: number, y: number, scale: number, mark?: number[] }[] }>()
const { step } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), props.views.length - 1))
const v = computed(() => props.views[at.value])
const shots = computed(() => [...new Set(props.views.map(x => x.shot))])
</script>

<template>
  <div class="lens">
    <div class="world" :style="{ transform: `translate(-50%, -50%) scale(${v.scale}) translate(${201 - v.x}px, ${437 - v.y}px)` }">
      <Phone v-for="s in shots" :key="s" :shot="s" :w="436" class="p" :class="{ on: s === v.shot }" />
      <template v-for="(x, i) in views" :key="i">
        <i v-if="x.mark" class="mark" :class="{ on: i === at }" :style="{ left: `${x.mark[0] + 17}px`, top: `${x.mark[1] + 17}px`, width: `${x.mark[2]}px`, height: `${x.mark[3]}px` }" />
      </template>
    </div>
  </div>
</template>

<style scoped>
.lens { position: absolute; left: 462px; right: -72px; top: -18px; bottom: -44px; overflow: hidden; mask: linear-gradient(90deg, transparent, #000 9%) intersect, linear-gradient(transparent, #000 7%); }
.world { position: absolute; left: 50%; top: 50%; width: 436px; height: 908px; transition: transform 1.25s cubic-bezier(0.6, 0, 0.16, 1); }
.p { position: absolute; inset: 0; opacity: 0; transition: opacity 0.6s ease 0.25s; }
.p.on { opacity: 1; }
.mark { position: absolute; border: 2.5px solid #e8955a; border-radius: 18px; box-shadow: 0 0 0 5px rgb(232 149 90 / 0.22); opacity: 0; scale: 1.08; transition: opacity 0.4s, scale 0.6s var(--ease); }
.mark.on { opacity: 1; scale: 1; transition-delay: 0.95s; }
</style>
