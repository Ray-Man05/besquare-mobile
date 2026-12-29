<!-- Requests taken from the rule tests (firebase/tests/firestore.users.rules.test.mjs), stamped one after the other; below, the migration that made them possible. -->
<script setup lang="ts">
const attempts = [
  { who: 'Étudiant', what: 'Lire le profil d’un camarade de sa classe' },
  { who: 'Étudiant', what: 'Changer son rôle, sa classe ou son matricule' },
  { who: 'Enseignant', what: 'Lister une classe qui n’est pas la sienne' },
  { who: 'Enseignant', what: 'Modifier le consentement d’un étudiant' },
  { who: 'Sans profil', what: 'Se créer un profil' },
  { who: 'Étudiant', what: 'Retirer son propre consentement', ok: true },
]
const counts = [
  { n: 65, name: 'tests Firebase', text: '56 sur les règles, 9 sur la migration' },
  { n: 29, name: 'tests Flutter', text: 'sur le cloisonnement dans AppState' },
]
</script>

<template>
  <div class="gate">
    <ul>
      <li v-for="(a, i) in attempts" :key="a.what" class="in" :style="{ '--i': i, '--s': `${1 + i * 0.32}s` }">
        <span class="who">{{ a.who }}</span><span class="what">{{ a.what }}</span>
        <b :class="{ ok: a.ok }"><Ph :name="a.ok ? 'check' : 'cross'" /> {{ a.ok ? 'accepté' : 'refusé' }}</b>
      </li>
    </ul>
    <div class="side in" style="--i: 4">
      <div v-for="c in counts" :key="c.name"><p class="n"><Count :to="c.n" /></p><div><h2>{{ c.name }}</h2><p>{{ c.text }}</p></div></div>
    </div>
    <div class="card move in" style="--i: 7">
      <div class="path"><code>groupe: "L3 Informatique"</code><span><b><Ph name="users" /></b></span><code>classeId: "cl1"</code></div>
      <p><strong>Migration.</strong> Le script simule d’abord. Il n’écrit rien tant qu’un cas reste douteux.</p>
    </div>
  </div>
</template>

<style scoped>
.gate { display: grid; grid-template: 1fr auto / 1fr 292px; gap: 18px 52px; height: 100%; }
ul { display: flex; flex-direction: column; margin-top: -6px; }
li { display: grid; grid-template-columns: 136px 1fr 132px; align-items: center; height: 59px; border-top: 1px solid var(--line); }
li:first-child { border-top: 0; }
.who { font-size: 21px; color: var(--fg-3); }
.what { font-size: 25px; font-weight: 500; }
li b { display: flex; align-items: center; justify-content: center; gap: 7px; height: 40px; border: 2px solid var(--no); border-radius: 12px; font-size: 22px; font-weight: 500; color: var(--no); rotate: -3deg; }
li b .ph { font-size: 26px; }
li b.ok { border-color: var(--ok); color: var(--ok); }
.slidev-page-active li b { animation: stamp 0.42s cubic-bezier(0.3, 1.5, 0.5, 1) var(--s) backwards; }
@keyframes stamp { from { opacity: 0; scale: 1.9; } }
.side { display: flex; flex-direction: column; gap: 16px; }
.n { font-weight: 200; letter-spacing: -0.05em; }
.side h2 { font-size: 27px; }
.side div p { margin-top: 2px !important; font-size: 20.5px; line-height: 1.32 !important; color: var(--fg-2); }
.side .n { font-size: 92px; line-height: 0.92 !important; color: var(--cream); }
.move { grid-column: 1 / -1; display: grid; grid-template-columns: auto 1fr; gap: 34px; align-items: center; padding: 18px 26px 20px; }
.move p { font-size: 22.5px; line-height: 1.34 !important; color: var(--fg-2); }
.path { display: flex; align-items: center; gap: 12px; }
.path code { font-size: 19px !important; white-space: nowrap; }
.path span { position: relative; width: 96px; height: 34px; }
.path span::before { content: ''; position: absolute; left: 0; right: 0; top: 16px; height: 2px; background: rgb(255 255 255 / 0.3); }
.path span b { position: absolute; left: 0; top: 2px; display: grid; place-items: center; width: 30px; height: 30px; border-radius: 50%; background: var(--cream); color: #14203a; font-size: 20px; animation: go 2.6s ease-in-out infinite backwards; }
@keyframes go { 0% { transform: none; opacity: 0; } 16%, 76% { opacity: 1; } 92%, 100% { transform: translateX(66px); opacity: 0; } }
</style>
