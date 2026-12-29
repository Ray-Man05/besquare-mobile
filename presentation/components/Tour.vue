<!--
  One phone, several clips: each click plays the next one and lights its line of text.
  `steps`: { title, text, clip, tag? }. The phone rises from the bottom edge of the slide.
-->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const props = withDefaults(defineProps<{
  steps: { title: string, text: string, clip: string, tag?: string }[]
  w?: number
  flip?: boolean
}>(), { w: 330 })

const { step } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), props.steps.length - 1))
</script>

<template>
  <div class="tour" :class="{ flip }">
    <Steps :steps="steps" :at="at" class="list" />
    <div class="stage in" style="--i: 1">
      <Phone
        v-for="(s, i) in steps" :key="s.clip" :clip="s.clip" :w="w" :play="step >= 0 && i === at"
        class="layer" :class="{ on: i === at }"
      />
    </div>
  </div>
</template>

<style scoped>
.tour { display: grid; grid-template-columns: 1fr auto; gap: 90px; height: 100%; }
.flip { grid-template-columns: auto 1fr; }
.flip .list { order: 2; }
.stage { display: grid; margin-top: -86px; padding-right: 26px; }
.layer { grid-area: 1 / 1; opacity: 0; transition: opacity 0.45s ease; }
.layer.on { opacity: 1; }
</style>
