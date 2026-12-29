<!-- Opens a part: its number, its name, its speaker. The default slot is the picture. -->
<script setup lang="ts">
import { useSlideContext } from '@slidev/client'
import { computed } from 'vue'
import { parts } from '../logic/parts'

const { $frontmatter } = useSlideContext()
const n = computed(() => parts.findIndex(p => p.id === $frontmatter.part))
</script>

<template>
  <div class="slidev-layout opener" :class="`part-${$frontmatter.part}`">
    <slot />
    <div class="name">
      <p class="n in">{{ n + 1 }}</p>
      <h1 class="in" style="--i: 1">{{ parts[n].name }}</h1>
      <p class="who in" style="--i: 2">{{ parts[n].who }}</p>
      <p class="line in" style="--i: 3">{{ $frontmatter.line }}</p>
    </div>
  </div>
</template>

<style scoped>
.name { position: absolute; left: 72px; bottom: 74px; width: 560px; }
.name .n { font-size: 118px; font-weight: 200; line-height: 1; color: var(--cream); }
.name h1 { margin: 4px 0 0 -4px; font-size: 104px; font-weight: 400; letter-spacing: -0.035em; }
.name .who { margin-top: 12px; font-size: 33px; font-weight: 500; }
.name .line { margin-top: 14px; font-size: 26px; color: var(--fg-2); }
</style>
