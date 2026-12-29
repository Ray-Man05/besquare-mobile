<!-- A Phosphor icon, from the font the app embeds (code points of phosphor_flutter). -->
<script setup lang="ts">
const CODES = {
  bell: 0xE0CE, calendar: 0xE10A, chart: 0xEAA6, chat: 0xE16E, check: 0xE184, clock: 0xE19A, eyeSlash: 0xE224, graduation: 0xE62C,
  hourglass: 0xE2B8, house: 0xE2C2, mic: 0xE326, minus: 0xE32C, pencil: 0xE3B4, plus: 0xE3D4, qr: 0xE3E6, scan: 0xEBB6, seal: 0xE606,
  phone: 0xE1E0, laptop: 0xE586, cloud: 0xE1AA, lock: 0xE2FE, shield: 0xE40C, camera: 0xE10E, wave: 0xE802, db: 0xE1DE, eye: 0xE220,
  trend: 0xE4AE, buildings: 0xE102, wifi: 0xE4EA, wheelchair: 0xE4E8,
  squares: 0xE464, trash: 0xE4A6, face: 0xE6FC, users: 0xE68E, warning: 0xE4E2, x: 0xE4F8, cross: 0xE4F6,
}
defineProps<{ name: keyof typeof CODES, fill?: boolean }>()
</script>

<template>
  <i class="ph" :style="{ fontWeight: fill ? 700 : 300 }" aria-hidden="true">{{ String.fromCodePoint(CODES[name]) }}</i>
</template>
