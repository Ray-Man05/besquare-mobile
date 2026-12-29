<!-- The attendance report leaves the phone: the clip exports it, then the real PDF page slides out. -->
<script setup lang="ts">
import { useStep } from '../logic/motion'

const { step } = useStep()
</script>

<template>
  <div class="report">
    <img class="page" :class="{ out: step >= 1 }" src="/screens/pv.webp" alt="Procès-verbal de présence généré par l’application">
    <Phone class="p" :class="{ aside: step >= 1 }" clip="prof-pdf" :w="312" />
  </div>
</template>

<style scoped>
.report { position: relative; height: 100%; }
.p { position: absolute !important; left: 250px; top: -60px; transition: left 1s var(--ease); }
.p.aside { left: 0; }
.page { position: absolute; left: 260px; top: -20px; width: 300px; border-radius: 6px; background: #fff; box-shadow: 0 30px 70px rgb(0 0 0 / 0.55); opacity: 0; transition: all 1.1s var(--ease); }
.page.out { left: 262px; top: -74px; width: 442px; opacity: 1; rotate: 2.2deg; }
</style>
