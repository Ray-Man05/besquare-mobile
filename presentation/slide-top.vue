<!-- Wayfinding: a ruler of five parts. The ticks fill up as the part goes on; its speaker is named beside the page. -->
<script setup lang="ts">
import { useSlideContext } from '@slidev/client'
import { computed } from 'vue'
import { parts } from './logic/parts'

const { $frontmatter, $page, $nav } = useSlideContext()
const TICKS = 12
const now = computed(() => parts.findIndex(p => p.id === $frontmatter.part))
const filled = computed(() => {
  const pages = $nav.value.slides.filter(s => s.meta.slide?.frontmatter.part === $frontmatter.part).map(s => s.no)
  return Math.round(((pages.indexOf($page.value) + 1) / pages.length) * TICKS)
})
</script>

<template>
  <div v-if="now >= 0 && !$frontmatter.bare" class="ruler">
    <div v-for="(p, i) in parts" :key="p.id" :class="{ now: i === now, done: i < now }">
      <span class="ticks"><i v-for="t in TICKS" :key="t" :class="{ on: i < now || (i === now && t <= filled) }" /></span>
      <span class="name">{{ p.name }}<b v-if="i === now"> · {{ p.short }}</b></span>
    </div>
    <span class="page">{{ $page }}</span>
  </div>
</template>

<style scoped>
.ruler { position: absolute; z-index: 5; top: 26px; left: 72px; right: 72px; display: grid; grid-template-columns: repeat(5, 1fr); font-family: var(--sans); font-size: 17px; font-weight: 500; color: #7f8ba3; pointer-events: none; }
.ticks { display: flex; justify-content: space-between; height: 10px; padding-right: 17px; }
.ticks i { width: 1.5px; height: 7px; border-radius: 1px; background: rgb(255 255 255 / 0.2); }
.ticks i.on { background: rgb(228 227 188 / 0.45); }
.now .ticks i.on { height: 10px; background: var(--cream); }
.name { display: block; margin-top: 4px; }
.now .name { color: var(--fg); }
b { font-weight: 500; color: var(--cream); }
.page { position: absolute; right: 0; top: 14px; font-family: var(--mono); font-size: 16px; }
</style>
