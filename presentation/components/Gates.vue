<!-- Two separate gates in front of the same data: the rules for people in the app, IAM for the project. Refused requests stop at the gate. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const { focus } = useStep()
const at = computed(() => Math.min(Math.max(focus.value, 0), 3))
const sides = [
  { id: 1, icon: 'phone', title: 'Dans l’application', kind: 'RBAC', gate: 'firestore.rules', rows: [
    ['admin', 'les comptes, les classes, les effectifs'],
    ['prof', 'ses séances, ses étudiants'],
    ['etudiant', 'ses données, son consentement'],
  ] },
  { id: 2, icon: 'laptop', title: 'Dans le projet Google Cloud', kind: 'IAM', gate: 'rôles IAM', rows: [
    ['équipe', 'un rôle par tâche'],
    ['besquare-seed', 'Firestore et comptes'],
    ['besquare-migrate', 'Firestore seulement'],
  ] },
] as const
const says = [
  'Deux systèmes séparés : un rôle dans l’application ne donne aucun droit sur le projet, et inversement.',
  'Application : à chaque requête, la règle lit le rôle dans users/{uid}, puis accepte ou refuse.',
  'Projet : une clé de compte de service passe à côté des règles. Seuls ses rôles IAM la limitent.',
  'Moindre privilège : la migration n’a pas besoin des comptes, elle n’y a donc pas accès.',
]
</script>

<template>
  <div class="gates" :class="`at-${at}`">
    <section v-for="s in sides" :key="s.id" class="card in" :class="`s${s.id}`" :style="{ '--i': s.id }">
      <h2>{{ s.title }}<span>{{ s.kind }}</span></h2>
      <div class="track">
        <i v-for="k in 4" :key="k" class="pk" :class="{ no: k % 2 === 0 }" :style="{ '--d': `${k * 0.95 + s.id * 0.4}s` }" />
        <b class="end"><Ph :name="s.icon" /></b><b class="door"><Ph name="lock" />{{ s.gate }}</b><b class="end"><Ph name="db" /></b>
      </div>
      <p v-for="[who, what] in s.rows" :key="who" :class="{ script: who.startsWith('besquare') }"><code>{{ who }}</code>{{ what }}</p>
    </section>
    <div class="facts in" style="--i: 4">
      <p><b>0</b> clé de compte de service dans Git</p>
      <p><Ph name="lock" /> Clé API Android : publique, à restreindre au paquet et à la signature</p>
    </div>
    <p class="says">{{ says[at] }}</p>
  </div>
</template>

<style scoped>
.gates { display: grid; grid-template-columns: 1fr 1fr; gap: 20px 26px; align-content: start; }
section { padding: 20px 24px 22px; transition: opacity 0.5s, border-color 0.5s; }
section h2 { display: flex; justify-content: space-between; align-items: center; font-size: 27px; }
section h2 span { font-family: var(--mono); font-size: 19px; font-weight: 400; color: var(--cream); }
.track { position: relative; display: flex; justify-content: space-between; align-items: center; height: 98px; margin-bottom: 6px; }
.track::before { content: ''; position: absolute; left: 30px; right: 30px; top: 48px; height: 2px; background: rgb(255 255 255 / 0.28); }
.track b { position: relative; z-index: 1; display: flex; align-items: center; justify-content: center; gap: 9px; font-weight: 500; }
.end { width: 56px; height: 56px; border-radius: 18px; background: #1c3a37; font-size: 34px; }
.door { height: 54px; padding: 0 20px 2px 15px; border: 2px solid var(--cream); border-radius: 16px; background: #14261f; font-size: 21px; color: var(--cream); }
.door .ph { font-size: 28px; }
.pk { position: absolute; left: 48px; top: 41px; width: 17px; height: 17px; border-radius: 50%; background: var(--cream); box-shadow: 0 0 14px 2px rgb(228 227 188 / 0.5); animation: pass 3.8s linear var(--d) infinite backwards; }
.pk.no { background: var(--no); box-shadow: 0 0 14px 2px rgb(240 169 162 / 0.5); animation-name: stop; }
@keyframes pass { 0% { transform: none; opacity: 0; } 8%, 88% { opacity: 1; } 100% { transform: translateX(392px); opacity: 0; } }
@keyframes stop { 0% { transform: none; opacity: 0; } 8% { opacity: 1; } 27% { transform: translateX(96px); opacity: 1; } 34% { transform: translateX(76px); opacity: 1; } 50%, 100% { transform: translateX(72px); opacity: 0; } }
section p { display: grid; grid-template-columns: 196px 1fr; align-items: center; min-height: 44px; font-size: 22.5px; line-height: 1.25 !important; color: var(--fg-2); transition: opacity 0.5s; }
.s1 p { grid-template-columns: 116px 1fr; }
section code { justify-self: start; font-size: 18px !important; }
.facts { grid-column: 1 / -1; display: flex; gap: 40px; align-items: center; padding: 0 6px; transition: opacity 0.5s; }
.facts p { display: flex; align-items: center; gap: 11px; font-size: 22px; color: var(--fg-2); }
.facts b { font-size: 52px; font-weight: 200; line-height: 1; color: var(--cream); }
.facts .ph { font-size: 32px; color: var(--cream); }
.says { grid-column: 1 / -1; font-size: 25.5px; color: var(--fg); }
.at-1 :is(.s2, .facts), .at-2 :is(.s1, .facts), .at-3 .s1, .at-3 .s2 p:not(.script) { opacity: 0.24; }
.at-1 .s1, :is(.at-2, .at-3) .s2 { border-color: rgb(228 227 188 / 0.6); }
</style>
