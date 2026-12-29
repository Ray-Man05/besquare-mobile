<!-- The data model. Clicks light one relation at a time and change the sentence under the drawing. -->
<script setup lang="ts">
import { computed } from 'vue'
import { useStep } from '../logic/motion'

const W = 252
const cards = [
  { id: 'users', x: 0, y: 0, h: 196, fields: ['nom, prenom, email', 'role', 'classeId', 'biometricConsent'] },
  { id: 'classes', x: 0, y: 252, h: 166, fields: ['nom, code', 'profIds[ ]', 'studentIds[ ]'] },
  { id: 'attendance', x: 312, y: 0, h: 196, fields: ['seanceId, etudiantId', 'statut', 'methode, score', 'checkedByHuman'] },
  { id: 'sessions', x: 312, y: 252, h: 166, fields: ['titre, salle, debut', 'classeId, profId', 'statut'] },
  { id: 'complaints', x: 624, y: 0, h: 196, fields: ['seanceId, etudiantId', 'raison, text', 'statut', 'reviewReason'] },
  { id: 'notifications', x: 624, y: 252, h: 166, fields: ['userId, entityId', 'title, body', 'read'] },
]
const links = [
  { a: 'users-classes', d: `M${W / 2} 196V252`, at: 1 },
  { a: 'classes-sessions', d: `M${W} 335H312`, at: 2 },
  { a: 'users-attendance', d: `M${W} 98H312`, at: 2 },
  { a: 'sessions-attendance', d: `M${312 + W / 2} 252V196`, at: 2 },
  { a: 'attendance-complaints', d: `M${312 + W} 98H624`, at: 3 },
  { a: 'complaints-notifications', d: `M${624 + W / 2} 196V252`, at: 3 },
]
const lit: Record<number, string[]> = { 1: ['users', 'classes'], 2: ['sessions', 'attendance', 'users', 'classes'], 3: ['attendance', 'complaints', 'notifications'], 4: [] }
const { focus: step } = useStep()
const on = (id: string) => step.value < 1 || step.value > 4 || lit[step.value].includes(id)
const says = computed(() => [
  'Six collections dans Firestore. Chaque flèche est un identifiant enregistré dans le document.',
  'Un étudiant porte l’identifiant de sa classe, la classe porte ceux de ses professeurs. C’est ce lien qui donne accès aux profils.',
  'Le document d’une présence s’appelle « séance_étudiant ». Pointer deux fois remplace la première présence : aucun doublon possible.',
  'Une réclamation vise une présence. Accepter ou rejeter crée une notification pour l’étudiant.',
  'Les empreintes du visage ne sont pas dans le cloud. Elles restent dans une base SQLite, sur le PC du service IA.',
][Math.min(Math.max(step.value, 0), 4)])
</script>

<template>
  <div class="model">
    <svg viewBox="0 0 876 418" width="876" height="418">
      <g v-for="l in links" :key="l.a" :class="{ off: step >= 1 && step <= 4 && step !== l.at }"><path :d="l.d" /><path :d="l.d" class="run" /></g>
    </svg>
    <div v-for="(c, i) in cards" :key="c.id" class="c in" :class="{ off: !on(c.id), star: step === 2 && c.id === 'attendance' }" :style="{ left: `${c.x}px`, top: `${c.y}px`, width: `${W}px`, height: `${c.h}px`, '--i': i + 1 }">
      <h3>{{ c.id }}</h3>
      <p v-for="f in c.fields" :key="f">{{ f }}</p>
    </div>
    <div class="local in" :class="{ off: step >= 1 && step < 4, star: step >= 4 }" style="--i: 8">
      <span>PC local</span>
      <h3>SQLite</h3>
      <p>face_templates</p>
      <p>128 nombres</p>
      <p>par empreinte</p>
    </div>
    <p class="key" :class="{ on: step === 2 }">attendance/<em>s1</em>_<em>e3</em></p>
    <p class="says">{{ says }}</p>
  </div>
</template>

<style scoped>
.model { position: relative; height: 100%; }
svg { position: absolute; left: 0; top: 0; overflow: visible; }
path { fill: none; stroke: rgb(255 255 255 / 0.4); stroke-width: 2; }
.run { stroke: var(--cream); stroke-width: 3.5; stroke-linecap: round; stroke-dasharray: 1 13; animation: run 1.1s linear infinite; }
@keyframes run { to { stroke-dashoffset: -14; } }
g, .c, .local { transition: opacity 0.5s, border-color 0.5s, background 0.5s, box-shadow 0.5s; }
.off { opacity: 0.24; }
.c, .local { position: absolute; padding: 15px 20px; border: 1.5px solid rgb(255 255 255 / 0.2); border-radius: 20px; background: #16293a; }
.c h3 { margin-bottom: 7px; font-family: var(--mono); font-size: 22px; letter-spacing: -0.03em; color: var(--cream); }
.c p, .local p { font-family: var(--mono); font-size: 17.5px; line-height: 1.68 !important; letter-spacing: -0.04em; color: var(--fg-2); }
.star { border-color: var(--cream); box-shadow: 0 0 44px rgb(228 227 188 / 0.22); }
.local { right: 0; top: 110px; width: 204px; border-style: dashed; background: transparent; }
.local span { font-size: 19px; color: var(--fg-3); }
.local h3 { margin: 2px 0 8px; font-size: 27px; }
.key { position: absolute; right: 0; top: 26px; font-family: var(--mono); font-size: 25px; letter-spacing: -0.04em; color: var(--fg-3); opacity: 0; transition: opacity 0.5s; }
.key.on { opacity: 1; }
.says { position: absolute; left: 0; right: 0; top: 440px; font-size: 25px; color: var(--fg); }
</style>
