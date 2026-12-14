// Planification de la migration users.groupe -> users.classeId (aucun accès réseau).
//
// Avant : un étudiant est rattaché à sa classe par le nom (users.groupe == classes.nom).
// Après : users.classeId désigne la classe (référence stable, base des règles Firestore) et
//         users.groupe reste le nom affiché, égal au nom de cette classe.
//
// Le plan ne devine rien : un groupe qui ne désigne pas exactement une classe est signalé,
// jamais écrit.

const isStudent = (u) => u.role === 'etudiant';
const filled = (v) => v !== null && v !== undefined && v !== '';

/**
 * @param {Array<{id: string, [k: string]: any}>} users   documents users/*
 * @param {Array<{id: string, nom: string, studentIds?: string[]}>} classes documents classes/*
 */
export function planClasseIdMigration(users, classes) {
  const byName = new Map();
  for (const c of classes) byName.set(c.nom, [...(byName.get(c.nom) ?? []), c]);
  const classById = new Map(classes.map((c) => [c.id, c]));

  const report = {
    alreadyOk: [], // rien à faire
    toSet: [], // classeId absent, groupe désigne une classe unique
    toNull: [], // étudiant sans classe : classeId null explicite
    toFixLabel: [], // classeId valide, groupe différent du nom de la classe
    unresolved: [], // groupe ne désigne aucune classe
    ambiguous: [], // groupe désigne plusieurs classes (noms en double)
    danglingClasseId: [], // classeId désigne une classe qui n'existe pas
    staffWithClass: [], // enseignant / administrateur portant classeId ou groupe
    mirrorDrift: [], // classes.studentIds différent des étudiants rattachés
  };
  const writes = [];
  const planned = new Map(); // id -> classeId final, pour contrôler les miroirs

  for (const u of users) {
    if (!isStudent(u)) {
      if (filled(u.classeId) || filled(u.groupe)) report.staffWithClass.push(u.id);
      continue;
    }
    if (filled(u.classeId)) {
      const c = classById.get(u.classeId);
      if (!c) {
        report.danglingClasseId.push(u.id);
        continue;
      }
      planned.set(u.id, c.id);
      if (u.groupe === c.nom) report.alreadyOk.push(u.id);
      else {
        report.toFixLabel.push(u.id);
        writes.push({ id: u.id, fields: { classeId: c.id, groupe: c.nom } });
      }
      continue;
    }
    if (!filled(u.groupe)) {
      // Étudiant sans classe : le champ classeId devient un null explicite.
      if (u.classeId === undefined) {
        report.toNull.push(u.id);
        writes.push({ id: u.id, fields: { classeId: null } });
      } else report.alreadyOk.push(u.id);
      continue;
    }
    const matches = byName.get(u.groupe) ?? [];
    if (matches.length === 1) {
      planned.set(u.id, matches[0].id);
      report.toSet.push(u.id);
      writes.push({ id: u.id, fields: { classeId: matches[0].id, groupe: matches[0].nom } });
    } else if (matches.length === 0) report.unresolved.push(u.id);
    else report.ambiguous.push(u.id);
  }

  for (const c of classes) {
    const expected = [...planned].filter(([, cid]) => cid === c.id).map(([id]) => id).sort();
    const actual = [...(c.studentIds ?? [])].sort();
    if (expected.join() !== actual.join()) report.mirrorDrift.push(c.id);
  }

  const blocking = [...report.unresolved, ...report.ambiguous, ...report.danglingClasseId];
  return { writes, report, blocking };
}
