<!-- Every account of the demo class is a dot; it lights up when the current role may read its profile. On the right, the rule and the query that decide. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep, useTweenValue } from '../logic/motion'

const { step } = useStep()
const at = computed(() => Math.min(Math.max(step.value, 0), 3))
// `from`: first step where the whole group is readable; `me`: the dot that is the reader, at that step
const groups = [
  { name: 'Administration', n: 1, from: 3 }, { name: 'Enseignants', n: 4, from: 3, me: [0, 2] },
  { name: 'L3 Informatique', id: 'cl1', n: 24, from: 2, me: [0, 1] }, { name: 'L3 Mathématiques', id: 'cl2', n: 20, from: 2 },
  { name: 'L3 Physique', id: 'cl3', n: 18, from: 3 }, { name: 'M1 Data Science', id: 'cl4', n: 16, from: 3 },
]
const reads = (g: typeof groups[number], i: number) => at.value >= g.from || (g.me?.[0] === i && g.me[1] === at.value)
const total = groups.reduce((sum, g) => sum + g.n, 0)
const readable = computed(() => groups.reduce((sum, g) => sum + Array.from({ length: g.n }, (_, i) => +reads(g, i)).reduce((a, b) => a + b, 0), 0))
const shown = useTweenValue(() => (step.value < 0 ? 0 : readable.value), { ms: 700 })
const rule = [ // firebase/firestore.rules, then the query that mobile/app/lib/state/app_state.dart opens
  { code: '// firestore.rules' }, { code: 'allow read: if isSelf(uid)', at: [1, 2] }, { code: '  || isAssignedStudent(…)', at: [2] }, { code: '  || isAdmin();', at: [3] },
  { code: '// AppState, une écoute par classe' }, { code: ".where('role', isEqualTo: 'etudiant')", at: [2] }, { code: ".where('classeId', isEqualTo: id)", at: [2] },
]
const roles = [
  { name: 'Sans profil', says: 'Se connecter ne suffit pas : l’administration crée chaque profil.' },
  { name: 'Étudiant', says: 'Son propre profil, rien d’autre.' },
  { name: 'Enseignant', says: 'Son profil, et les étudiants dont classeId désigne une de ses classes.' },
  { name: 'Administration', says: 'Tous les profils. Elle seule peut en créer.' },
]
</script>

<template>
  <div class="access">
    <p class="who in"><span v-for="(r, i) in roles" :key="r.name" :class="{ now: i === at }">{{ r.name }}</span></p>
    <div class="map">
      <div v-for="(g, k) in groups" :key="g.name" class="in" :style="{ '--i': k + 1 }">
        <h3>{{ g.name }} <small v-if="g.id" :class="{ on: at === 2 && g.from === 2 }">{{ g.id }}</small></h3>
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
h3 small { margin-left: 6px; padding: 1px 9px 2px; border-radius: 8px; background: rgb(255 255 255 / 0.09); font-family: var(--mono); font-size: 17px; font-weight: 400; color: var(--fg-3); transition: all 0.4s; }
h3 small.on { background: var(--cream); color: #14203a; }
.map p { display: flex; flex-wrap: wrap; gap: 9px; margin-top: 9px !important; }
.map i { flex: none; width: 29px; height: 29px; border-radius: 50%; background: rgb(255 255 255 / 0.13); transition: background 0.35s var(--d), box-shadow 0.35s var(--d), scale 0.35s var(--d); }
.map i.on { background: var(--cream); }
.map i.me { background: var(--ok); box-shadow: 0 0 0 4px rgb(159 211 176 / 0.3); scale: 1.08; }
.map .key { grid-column: 1 / -1; align-items: center; gap: 12px; margin-top: 2px !important; font-size: 20px; color: var(--fg-3); }
.key i { width: 20px; height: 20px; }
.key i.me { box-shadow: none; }
.key i.on { margin-left: 20px; }
.count { font-size: 25px; color: var(--fg-2); }
.count { margin-top: -8px !important; }
.count b { margin-right: 8px; font-size: 108px; font-weight: 200; line-height: 1; letter-spacing: -0.05em; color: var(--cream); font-variant-numeric: tabular-nums; }
.says { min-height: 68px; margin-top: 4px !important; font-size: 25px; line-height: 1.36 !important; color: var(--fg); }
.rule { margin-top: 18px; padding: 16px 16px; border: 1px solid var(--line); border-radius: 22px; background: #0b111c; font-family: var(--mono); font-size: 18.5px; line-height: 1.66; letter-spacing: -0.03em; }
.rule span { display: block; padding: 0 8px; border-radius: 8px; white-space: pre; color: var(--fg-3); transition: all 0.4s; }
.rule .hit { background: rgb(228 227 188 / 0.17); color: var(--cream); }
</style>
