<!-- Content slide. Frontmatter: `title`, optional `lead`, `part`; `aside` leaves room for a phone on the left. -->
<template>
  <div class="slidev-layout deck" :class="[`part-${$frontmatter.part}`, { aside: $frontmatter.aside }]">
    <header v-if="$frontmatter.title">
      <h1 class="in">{{ $frontmatter.title }}</h1>
      <p v-if="$frontmatter.lead" class="lead in" style="--i: 1">{{ $frontmatter.lead }}</p>
    </header>
    <div class="body"><slot /></div>
  </div>
</template>
