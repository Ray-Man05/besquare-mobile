<!-- Requests taken from the rule tests (firebase/tests/firestore.users.rules.test.mjs), stamped one after the other. -->
<script setup lang="ts">
const attempts = [
  { who: 'Étudiant', what: 'Lire le profil d’un camarade de sa classe' },
  { who: 'Étudiant', what: 'Changer son rôle, sa classe ou son matricule' },
  { who: 'Étudiant', what: 'Réclamer sur une séance qui n’existe pas' },
  { who: 'Enseignant', what: 'Lister une classe qui n’est pas la sienne' },
  { who: 'Enseignant', what: 'Modifier le consentement d’un étudiant' },
  { who: 'Sans profil', what: 'Se créer un profil' },
  { who: 'Étudiant', what: 'Retirer son propre consentement', ok: true },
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
      <p class="n">56</p>
      <h2>tests sur les règles</h2>
      <p>Ils envoient de vraies requêtes à l’émulateur Firestore, rôle par rôle.</p>
      <p class="why"><Ph name="lock" /> Le contrôle est dans la base. Une application modifiée n’y change rien.</p>
    </div>
  </div>
</template>

<style scoped>
.gate { display: grid; grid-template-columns: 1fr 306px; gap: 56px; height: 100%; }
ul { display: flex; flex-direction: column; }
li { display: grid; grid-template-columns: 136px 1fr 132px; align-items: center; height: 66px; border-top: 1px solid var(--line); }
li:first-child { border-top: 0; }
.who { font-size: 21px; color: var(--fg-3); }
.what { font-size: 25px; font-weight: 500; }
li b { display: flex; align-items: center; justify-content: center; gap: 7px; height: 42px; border: 2px solid var(--no); border-radius: 12px; font-size: 22px; font-weight: 500; color: var(--no); rotate: -3deg; }
li b .ph { font-size: 26px; }
li b.ok { border-color: var(--ok); color: var(--ok); }
.slidev-page-active li b { animation: stamp 0.42s cubic-bezier(0.3, 1.5, 0.5, 1) var(--s) backwards; }
@keyframes stamp { from { opacity: 0; scale: 1.9; } }
.side { padding-top: 4px; }
.n { font-size: 150px; font-weight: 200; line-height: 0.95 !important; letter-spacing: -0.05em; color: var(--cream); }
.side p:not(.n) { margin-top: 10px !important; font-size: 22px; line-height: 1.38 !important; color: var(--fg-2); }
.side .why { margin-top: 22px !important; padding-top: 18px; border-top: 1px solid var(--line); color: var(--fg) !important; }
.why .ph { font-size: 28px; color: var(--cream); vertical-align: -5px; }
</style>
