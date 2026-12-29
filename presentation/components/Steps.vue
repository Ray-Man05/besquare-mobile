<!-- A list whose current line is lit. `steps`: { title, text, tag? }; `at` is the current one. -->
<script setup lang="ts">
defineProps<{ steps: { title: string, text: string, tag?: string }[], at: number }>()
</script>

<template>
  <ol>
    <li v-for="(s, i) in steps" :key="s.title" class="in" :class="{ now: i === at }" :style="{ '--i': i + 1 }">
      <b v-if="s.tag">{{ s.tag }}</b>
      <div><h2>{{ s.title }}</h2><p>{{ s.text }}</p></div>
    </li>
  </ol>
</template>

<style scoped>
ol { display: flex; flex-direction: column; gap: 8px; margin: 0; padding: 0; list-style: none; }
li { position: relative; display: flex; gap: 24px; margin: 0; padding: 11px 24px 13px 28px; border-radius: 20px; transition: background 0.5s ease; }
li::before { content: ''; position: absolute; left: 0; top: 18px; bottom: 18px; width: 4px; border-radius: 4px; background: var(--cream); scale: 1 0; transform-origin: top; transition: scale 0.5s var(--ease); }
li.now { background: rgb(255 255 255 / 0.075); }
li.now::before { scale: 1 1; }
h2 { font-size: 29px; color: var(--fg-2); transition: color 0.5s; }
.now h2 { color: var(--fg); }
p { margin-top: 2px !important; font-size: 22.5px; line-height: 1.33 !important; color: var(--fg-3); transition: color 0.5s; }
.now p { color: var(--fg-2); }
b { flex: none; width: 46px; font-size: 50px; font-weight: 300; line-height: 1; color: var(--fg-3); transition: color 0.5s; }
.now b { color: var(--cream); }
</style>
