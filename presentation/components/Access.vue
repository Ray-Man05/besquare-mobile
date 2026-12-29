<!-- Every account of the demo class is a dot; it lights up when the current role may read its profile. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep, useTweenValue } from '../logic/motion'

const { step } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), 3))
// `from`: first step where the whole group is readable; `me`: the dot that is the reader, at that step
const groups = [
  { name: 'Administration', n: 1, from: 3 }, { name: 'Enseignants', n: 4, from: 3, me: [0, 2] },
  { name: 'L3 Informatique', n: 24, from: 2, me: [0, 1] }, { name: 'L3 Mathématiques', n: 20, from: 2 },
  { name: 'L3 Physique', n: 18, from: 3 }, { name: 'M1 Data Science', n: 16, from: 3 },
]
const reads = (g: typeof groups[number], i: number) => at.value >= g.from || (g.me?.[0] === i && g.me[1] === at.value)
const total = groups.reduce((sum, g) => sum + g.n, 0)
const readable = computed(() => groups.reduce((sum, g) => sum + Array.from({ length: g.n }, (_, i) => +reads(g, i)).reduce((a, b) => a + b, 0), 0))
const shown = useTweenValue(() => (step.value < 0 ? 0 : readable.value), { ms: 700 })
const rule = [ // firebase/firestore.rules
  { code: 'match /users/{uid} {' }, { code: '  allow read:' },
  { code: '    if isSelf(uid)', at: [1, 2] }, { code: '    || isAssignedStudent(…)', at: [2] }, { code: '    || isAdmin();', at: [3] },
  { code: '}' },
]
const roles = [
  { name: 'Sans profil', says: 'Se connecter ne suffit pas : sans profil créé par l’administration, rien n’est lisible.' },
  { name: 'Étudiant', says: 'Il lit son propre profil. Ceux de ses camarades lui sont fermés.' },
  { name: 'Enseignant', says: 'Il lit son profil et ceux des étudiants de ses deux classes.' },
  { name: 'Administration', says: 'Elle lit tous les profils, et elle seule peut en créer.' },
]
</script>

<template>
  <div class="access">
    <p class="who in"><span v-for="(r, i) in roles" :key="r.name" :class="{ now: i === at }">{{ r.name }}</span></p>
    <div class="map">
      <div v-for="(g, k) in groups" :key="g.name" class="in" :style="{ '--i': k + 1 }">
        <h3>{{ g.name }}</h3>
        <p><i v-for="(_, i) in g.n" :key="i" :class="{ on: reads(g, i), me: g.me?.[0] === i && g.me[1] === at }" :style="{ '--d': `${i * 14}ms` }" /></p>
      </div>
      <p class="key in" style="--i: 7"><i class="me" /> compte connecté <i class="on" /> profil lisible</p>
    </div>
    <div class="side in" style="--i: 3">
      <p class="count"><b>{{ Math.round(shown) }}</b> profil{{ readable > 1 ? 's' : '' }} lisible{{ readable > 1 ? 's' : '' }} sur {{ total }}</p>
      <p class="says">{{ roles[at].says }}</p>
      <div class="rule">
        <span v-for="r in rule" :key="r.code" :class="{ hit: r.at?.includes(at) }">{{ r.code }}</span>
      </div>
    </div>
  </div>
</template>

<style scoped>
.access { position: relative; display: grid; grid-template-columns: 646px 1fr; gap: 46px; height: 100%; }
.who { position: absolute; right: 0; top: -84px; display: flex; gap: 10px; }
.who span { padding: 7px 19px 9px; border: 1.5px solid var(--line); border-radius: 30px; font-size: 21px; color: var(--fg-2); transition: all 0.4s; }
.who span.now { border-color: var(--cream); background: var(--cream); color: #14203a; font-weight: 500; }
.map { display: grid; grid-template-columns: 1fr 1fr; gap: 26px 34px; align-content: start; padding-top: 10px; }
h3 { font-size: 22px; color: var(--fg-2); }
.map p { display: flex; flex-wrap: wrap; gap: 9px; margin-top: 9px !important; }
.map i { flex: none; width: 29px; height: 29px; border-radius: 50%; background: rgb(255 255 255 / 0.13); transition: background 0.35s var(--d), box-shadow 0.35s var(--d), scale 0.35s var(--d); }
.map i.on { background: var(--cream); }
.map i.me { background: var(--ok); box-shadow: 0 0 0 4px rgb(159 211 176 / 0.3); scale: 1.08; }
.map .key { grid-column: 1 / -1; align-items: center; gap: 12px; margin-top: 2px !important; font-size: 20px; color: var(--fg-3); }
.key i { width: 20px; height: 20px; }
.key i.me { box-shadow: none; }
.key i.on { margin-left: 20px; }
.count { font-size: 25px; color: var(--fg-2); }
.count b { margin-right: 8px; font-size: 128px; font-weight: 200; line-height: 1; letter-spacing: -0.05em; color: var(--cream); font-variant-numeric: tabular-nums; }
.says { min-height: 103px; margin-top: 8px !important; font-size: 25px; line-height: 1.36 !important; color: var(--fg); }
.rule { margin-top: 16px; padding: 18px 20px; border: 1px solid var(--line); border-radius: 22px; background: #0b111c; font-family: var(--mono); font-size: 19px; line-height: 1.62; letter-spacing: -0.02em; }
.rule span { display: block; padding: 0 8px; border-radius: 8px; white-space: pre; color: var(--fg-3); transition: all 0.4s; }
.rule .hit { background: rgb(228 227 188 / 0.17); color: var(--cream); }
</style>
