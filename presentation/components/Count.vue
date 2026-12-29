<!-- A number that counts up when the slide (or click `at`) is reached. -->
<script setup lang="ts">
import { useStep, useTweenValue } from '../logic/motion'

const props = withDefaults(defineProps<{ to: number, at?: number }>(), { at: 0 })
const { step } = useStep()
const value = useTweenValue(() => (step.value >= props.at ? props.to : 0), { ms: 1500, delay: 250 })
</script>

<template>
  <span style="font-variant-numeric: tabular-nums">{{ Math.round(value) }}</span>
</template>
