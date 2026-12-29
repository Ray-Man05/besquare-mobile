<!-- Who may do what. Each click keeps the cells of one role lit: administration, then teacher, then student. -->
<script setup lang="ts">
import { useStep } from '../logic/motion'

// A teacher, S student, D administration: read off firestore.rules and app_state.dart
const rows: [string, [string, string][]][] = [
  ['Utilisateur', [['Admin', 'D'], ['Chacun le sien, prof : ses classes', 'DAS'], ['Admin', 'D'], ['Admin', 'D']]],
  ['Classe', [['Admin', 'D'], ['Tous', 'DAS'], ['Admin (effectif)', 'D'], ['', '']]],
  ['Séance', [['Enseignant', 'A'], ['Tous', 'DAS'], ['Enseignant (clôture)', 'A'], ['', '']]],
  ['Présence', [['Enseignant', 'A'], ['Prof, admin, étudiant : les siennes', 'DAS'], ['Enseignant', 'A'], ['Avec le compte', 'D']]],
  ['Réclamation', [['Étudiant', 'S'], ['Prof, admin, étudiant : les siennes', 'DAS'], ['Enseignant (décision)', 'A'], ['Avec le compte', 'D']]],
  ['Notification', [['Automatique', ''], ['Destinataire, admin', 'DS'], ['Marquer comme lue', 'S'], ['Avec le compte', 'D']]],
  ['Empreinte', [['Prof, admin', 'DA'], ['Prof, admin', 'DA'], ['Réinscription', 'DA'], ['Prof, admin, étudiant', 'DAS']]],
]
const roles = [['D', 'Administration'], ['A', 'Enseignant'], ['S', 'Étudiant']]
const { focus: step } = useStep()
const lit = (who: string) => step.value < 1 || step.value > 3 || who.includes(roles[step.value - 1][0])
</script>

<template>
  <div class="crud">
    <p class="who in"><span v-for="(r, i) in roles" :key="r[0]" :class="{ now: step === i + 1 }">{{ r[1] }}</span></p>
    <table>
      <thead class="in" style="--i: 1"><tr><th>Entité</th><th><b>C</b>réer</th><th><b>L</b>ire</th><th><b>M</b>odifier</th><th><b>S</b>upprimer</th></tr></thead>
      <tbody>
        <tr v-for="([name, cells], i) in rows" :key="name" class="in" :style="{ '--i': i + 2 }">
          <td>{{ name }}</td>
          <td v-for="([text, who], k) in cells" :key="k" :class="{ off: !lit(who), none: !text, hot: step >= 1 && step <= 3 && lit(who) }">{{ text || '–' }}</td>
        </tr>
      </tbody>
    </table>
  </div>
</template>

<style scoped>
.who { position: absolute; right: 0; top: -84px; display: flex; gap: 10px; }
.who span { padding: 7px 20px 9px; border: 1.5px solid var(--line); border-radius: 30px; font-size: 21px; color: var(--fg-2); transition: all 0.4s; }
.who span.now { border-color: var(--cream); background: var(--cream); color: #14203a; font-weight: 500; }
table { width: 100%; border-collapse: collapse; table-layout: fixed; }
th { padding: 0 14px 12px 0; text-align: left; font-size: 20px; font-weight: 500; color: var(--fg-3); border-bottom: 2px solid rgb(255 255 255 / 0.3); }
th b { font-weight: 500; color: var(--cream); }
th:first-child { width: 172px; }
th:nth-child(2) { width: 170px; }
th:nth-child(3) { width: 334px; }
td { height: 61px; padding: 0 14px 0 0; border-bottom: 1px solid var(--line); font-size: 21.5px; line-height: 1.2; color: var(--fg-2); transition: opacity 0.4s, color 0.4s; }
td:first-child { font-size: 25px; font-weight: 500; color: var(--fg); }
td.none { color: var(--fg-3); }
td.off { opacity: 0.25; }
td.hot { color: var(--cream); }
</style>
