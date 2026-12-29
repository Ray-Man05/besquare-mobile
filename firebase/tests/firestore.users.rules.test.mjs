// Tests des règles d'accès aux profils (users/{uid}) avec l'émulateur Firestore.
//
//   cd firebase && npm install && npm run test:rules
//
// `firebase emulators:exec` démarre l'émulateur, exécute ce fichier puis l'arrête ;
// aucune donnée réelle n'est touchée (projet demo-besquare).

import { after, before, beforeEach, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, query, setDoc, updateDoc, where, writeBatch } from 'firebase/firestore';

const CL1 = 'cl1';
const CL2 = 'cl2';
const CL3 = 'cl3';
const NOM_CL1 = 'L3 Informatique';
const NOM_CL2 = 'L3 Mathématiques';

const profile = (role, extra = {}) => ({
  nom: 'Nom',
  prenom: 'Prénom',
  email: `${role}@example.ma`,
  role,
  groupe: null,
  classeId: null,
  matricule: null,
  biometricConsent: false,
  ...extra,
});
const student = (classeId, groupe, extra = {}) => profile('etudiant', { classeId, groupe, ...extra });

// Jeu de données : trois classes, des enseignants aux affectations différentes.
const users = {
  admin: profile('admin'),
  'prof-cl1': profile('prof'),
  'prof-cl2': profile('prof'),
  'prof-both': profile('prof'),
  'prof-cl3': profile('prof'), // classe sans étudiant
  'prof-none': profile('prof'), // aucune classe
  'stu-cl1-a': student(CL1, NOM_CL1),
  'stu-cl1-b': student(CL1, NOM_CL1),
  'stu-cl2-a': student(CL2, NOM_CL2),
  'stu-none': student(null, null),
};
const classes = {
  [CL1]: { nom: NOM_CL1, code: 'L3-INFO', profIds: ['prof-cl1', 'prof-both'], studentIds: ['stu-cl1-a', 'stu-cl1-b'] },
  [CL2]: { nom: NOM_CL2, code: 'L3-MATH', profIds: ['prof-cl2', 'prof-both'], studentIds: ['stu-cl2-a'] },
  [CL3]: { nom: 'L3 Physique', code: 'L3-PHYS', profIds: ['prof-cl3'], studentIds: [] },
};

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-besquare',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (const [id, data] of Object.entries(users)) await setDoc(doc(db, 'users', id), data);
    for (const [id, data] of Object.entries(classes)) await setDoc(doc(db, 'classes', id), data);
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
// Écriture "côté serveur" (console, Admin SDK) : contourne les règles.
const asServer = (fn) => env.withSecurityRulesDisabled((ctx) => fn(ctx.firestore()));
const userRef = (db, id) => doc(db, 'users', id);
// La requête exacte d'AppState pour un enseignant : une requête par classe.
const classStudents = (db, classeId) =>
  query(collection(db, 'users'), where('role', '==', 'etudiant'), where('classeId', '==', classeId));
const ids = (snapshot) => snapshot.docs.map((d) => d.id).sort();

describe('lecture : administration', () => {
  it('lit tous les profils, en liste comme par identifiant', async () => {
    const db = as('admin');
    const all = await assertSucceeds(getDocs(collection(db, 'users')));
    assert.equal(all.size, Object.keys(users).length);
    await assertSucceeds(getDoc(userRef(db, 'stu-cl1-a')));
    await assertSucceeds(getDoc(userRef(db, 'prof-cl1')));
  });
});

describe('lecture : étudiant', () => {
  it('lit son propre profil', async () => {
    await assertSucceeds(getDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a')));
  });

  it('ne lit pas le profil d\'un camarade de la même classe', async () => {
    await assertFails(getDoc(userRef(as('stu-cl1-a'), 'stu-cl1-b')));
  });

  it('ne lit ni un étudiant d\'une autre classe, ni un enseignant, ni l\'administration', async () => {
    const db = as('stu-cl1-a');
    await assertFails(getDoc(userRef(db, 'stu-cl2-a')));
    await assertFails(getDoc(userRef(db, 'prof-cl1')));
    await assertFails(getDoc(userRef(db, 'admin')));
  });

  it('ne peut pas lister la collection, ni la filtrer sur sa propre classe', async () => {
    const db = as('stu-cl1-a');
    await assertFails(getDocs(collection(db, 'users')));
    await assertFails(getDocs(classStudents(db, CL1)));
    await assertFails(getDocs(query(collection(db, 'users'), where('classeId', '==', CL1))));
  });

  it('sans classe, lit son profil et rien d\'autre', async () => {
    const db = as('stu-none');
    await assertSucceeds(getDoc(userRef(db, 'stu-none')));
    await assertFails(getDoc(userRef(db, 'stu-cl1-a')));
  });
});

describe('lecture : enseignant limité à ses étudiants actuels', () => {
  it('lit son propre profil', async () => {
    await assertSucceeds(getDoc(userRef(as('prof-cl1'), 'prof-cl1')));
  });

  it('lit un étudiant de sa classe par identifiant', async () => {
    await assertSucceeds(getDoc(userRef(as('prof-cl1'), 'stu-cl1-a')));
  });

  it('ne lit pas un étudiant d\'une classe qu\'il n\'a pas', async () => {
    await assertFails(getDoc(userRef(as('prof-cl1'), 'stu-cl2-a')));
    await assertFails(getDoc(userRef(as('prof-cl2'), 'stu-cl1-a')));
  });

  it('ne lit ni un autre enseignant, ni l\'administration', async () => {
    const db = as('prof-cl1');
    await assertFails(getDoc(userRef(db, 'prof-cl2')));
    await assertFails(getDoc(userRef(db, 'prof-both')));
    await assertFails(getDoc(userRef(db, 'admin')));
  });

  it('ne lit pas un étudiant sans classe', async () => {
    await assertFails(getDoc(userRef(as('prof-both'), 'stu-none')));
  });

  it('un enseignant sans classe ne lit aucun étudiant', async () => {
    const db = as('prof-none');
    await assertFails(getDoc(userRef(db, 'stu-cl1-a')));
    await assertFails(getDocs(classStudents(db, CL1)));
  });

  it('un enseignant affecté à plusieurs classes lit les étudiants de chacune', async () => {
    const db = as('prof-both');
    await assertSucceeds(getDoc(userRef(db, 'stu-cl1-a')));
    await assertSucceeds(getDoc(userRef(db, 'stu-cl2-a')));
  });
});

describe('compatibilité requêtes / règles (requêtes réelles d\'AppState)', () => {
  it('une requête par classe affectée réussit et ne renvoie que cette classe', async () => {
    const db = as('prof-both');
    const first = await assertSucceeds(getDocs(classStudents(db, CL1)));
    assert.deepEqual(ids(first), ['stu-cl1-a', 'stu-cl1-b']);
    const second = await assertSucceeds(getDocs(classStudents(db, CL2)));
    assert.deepEqual(ids(second), ['stu-cl2-a']);
  });

  it('la requête d\'une classe sans étudiant réussit et renvoie une liste vide', async () => {
    const snapshot = await assertSucceeds(getDocs(classStudents(as('prof-cl3'), CL3)));
    assert.equal(snapshot.size, 0);
  });

  it('la requête sur une classe non affectée est refusée en entier', async () => {
    await assertFails(getDocs(classStudents(as('prof-cl1'), CL2)));
    await assertFails(getDocs(classStudents(as('prof-cl2'), CL1)));
    await assertFails(getDocs(classStudents(as('prof-none'), CL1)));
  });

  it('la requête sur une classe inexistante est refusée', async () => {
    await assertFails(getDocs(classStudents(as('prof-both'), 'cl-fantome')));
  });

  it('sans filtre role, la requête par classe est refusée (le filtre fait partie du contrat)', async () => {
    const db = as('prof-cl1');
    await assertFails(getDocs(query(collection(db, 'users'), where('classeId', '==', CL1))));
  });

  it('sans filtre classeId, ou en liste complète, la requête est refusée', async () => {
    const db = as('prof-both');
    await assertFails(getDocs(collection(db, 'users')));
    await assertFails(getDocs(query(collection(db, 'users'), where('role', '==', 'etudiant'))));
  });

  it('l\'écoute temps réel suit les règles : même requête, même verdict', async () => {
    // Un onSnapshot passe par la même évaluation que getDocs ; ici seul le refus est vérifié
    // (voir la section "pas couvert" du rapport pour la coupure en cours d'écoute).
    const { onSnapshot } = await import('firebase/firestore');
    const denied = await new Promise((resolve) => {
      const stop = onSnapshot(
        classStudents(as('prof-cl1'), CL2),
        () => { stop(); resolve(false); },
        (error) => { resolve(error.code === 'permission-denied'); },
      );
    });
    assert.equal(denied, true);
  });
});

describe('changement de classe d\'un étudiant', () => {
  it('l\'ancien enseignant perd l\'accès, le nouveau le gagne', async () => {
    await assertSucceeds(getDoc(userRef(as('prof-cl1'), 'stu-cl1-a')));
    await assertFails(getDoc(userRef(as('prof-cl2'), 'stu-cl1-a')));

    // Transfert fait par l'administration, avec les règles actives.
    await assertSucceeds(
      setDoc(userRef(as('admin'), 'stu-cl1-a'), student(CL2, NOM_CL2)),
    );

    await assertFails(getDoc(userRef(as('prof-cl1'), 'stu-cl1-a')));
    await assertSucceeds(getDoc(userRef(as('prof-cl2'), 'stu-cl1-a')));
    await assertSucceeds(getDoc(userRef(as('prof-both'), 'stu-cl1-a')));
  });

  it('les requêtes par classe suivent le transfert', async () => {
    await asServer((db) => updateDoc(userRef(db, 'stu-cl1-a'), { classeId: CL2, groupe: NOM_CL2 }));
    const old = await assertSucceeds(getDocs(classStudents(as('prof-cl1'), CL1)));
    assert.deepEqual(ids(old), ['stu-cl1-b']);
    const next = await assertSucceeds(getDocs(classStudents(as('prof-cl2'), CL2)));
    assert.deepEqual(ids(next), ['stu-cl2-a', 'stu-cl1-a'].sort());
  });

  it('un étudiant retiré de sa classe (classeId null) n\'est plus lisible par l\'enseignant', async () => {
    await asServer((db) => updateDoc(userRef(db, 'stu-cl1-a'), { classeId: null, groupe: null }));
    await assertFails(getDoc(userRef(as('prof-cl1'), 'stu-cl1-a')));
    await assertSucceeds(getDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a')));
  });

  it('un enseignant retiré de la classe perd l\'accès à ses étudiants', async () => {
    await assertSucceeds(getDoc(userRef(as('prof-cl1'), 'stu-cl1-b')));
    await asServer((db) => updateDoc(doc(db, 'classes', CL1), { profIds: ['prof-both'] }));
    await assertFails(getDoc(userRef(as('prof-cl1'), 'stu-cl1-b')));
    await assertFails(getDocs(classStudents(as('prof-cl1'), CL1)));
    await assertSucceeds(getDoc(userRef(as('prof-both'), 'stu-cl1-b')));
  });

  it('un enseignant ajouté à la classe gagne l\'accès', async () => {
    await assertFails(getDoc(userRef(as('prof-none'), 'stu-cl1-b')));
    await asServer((db) => updateDoc(doc(db, 'classes', CL1), { profIds: ['prof-cl1', 'prof-both', 'prof-none'] }));
    await assertSucceeds(getDoc(userRef(as('prof-none'), 'stu-cl1-b')));
  });
});

describe('compte sans profil', () => {
  it('apprend qu\'il n\'a pas de profil (lecture de son propre document)', async () => {
    const snap = await assertSucceeds(getDoc(userRef(as('orphan'), 'orphan')));
    assert.equal(snap.exists(), false);
  });

  it('ne lit aucun autre profil et ne peut pas s\'en créer un', async () => {
    const db = as('orphan');
    await assertFails(getDoc(userRef(db, 'stu-cl1-a')));
    await assertFails(setDoc(userRef(db, 'orphan'), profile('admin')));
    await assertFails(setDoc(userRef(db, 'orphan'), student(CL1, NOM_CL1)));
  });
});

describe('mise à jour : chacun son consentement, rien d\'autre', () => {
  it('un étudiant change son consentement biométrique', async () => {
    const db = as('stu-cl1-a');
    await assertSucceeds(updateDoc(userRef(db, 'stu-cl1-a'), { biometricConsent: true }));
    await assertSucceeds(updateDoc(userRef(db, 'stu-cl1-a'), { biometricConsent: false }));
  });

  it('le consentement doit rester un booléen', async () => {
    await assertFails(updateDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a'), { biometricConsent: 'oui' }));
    await assertFails(updateDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a'), { biometricConsent: null }));
  });

  for (const [field, value] of [
    ['role', 'admin'],
    ['classeId', CL2],
    ['groupe', NOM_CL2],
    ['matricule', 'X1'],
    ['nom', 'Autre'],
    ['email', 'autre@example.ma'],
  ]) {
    it(`un étudiant ne modifie pas son champ "${field}"`, async () => {
      await assertFails(updateDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a'), { [field]: value }));
    });
  }

  it('le consentement ne sert pas à glisser une autre modification', async () => {
    await assertFails(
      updateDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a'), { biometricConsent: true, classeId: CL2, groupe: NOM_CL2 }),
    );
    await assertFails(updateDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a'), { biometricConsent: true, role: 'prof' }));
  });

  it('un étudiant ne modifie pas le profil d\'un autre', async () => {
    await assertFails(updateDoc(userRef(as('stu-cl1-a'), 'stu-cl1-b'), { biometricConsent: true }));
  });

  it('un enseignant ne modifie ni le consentement ni la classe d\'un étudiant', async () => {
    const db = as('prof-cl1');
    await assertFails(updateDoc(userRef(db, 'stu-cl1-a'), { biometricConsent: true }));
    await assertFails(updateDoc(userRef(db, 'stu-cl1-a'), { classeId: CL2, groupe: NOM_CL2 }));
    await assertFails(setDoc(userRef(db, 'stu-cl1-a'), student(CL1, NOM_CL1, { biometricConsent: true })));
  });

  it('un enseignant ne change pas son rôle, mais gère son consentement', async () => {
    const db = as('prof-cl1');
    await assertFails(updateDoc(userRef(db, 'prof-cl1'), { role: 'admin' }));
    await assertSucceeds(updateDoc(userRef(db, 'prof-cl1'), { biometricConsent: true }));
  });
});

describe('mise à jour et création par l\'administration', () => {
  const admin = () => as('admin');

  it('modifie l\'identité d\'un étudiant', async () => {
    await assertSucceeds(setDoc(userRef(admin(), 'stu-cl1-a'), student(CL1, NOM_CL1, { nom: 'Nouveau' })));
  });

  it('transfère un étudiant : classeId et groupe ensemble', async () => {
    await assertSucceeds(updateDoc(userRef(admin(), 'stu-cl1-a'), { classeId: CL2, groupe: NOM_CL2 }));
  });

  it('retire un étudiant de sa classe : classeId et groupe à null', async () => {
    await assertSucceeds(updateDoc(userRef(admin(), 'stu-cl1-a'), { classeId: null, groupe: null }));
  });

  it('refuse un classeId qui ne désigne aucune classe', async () => {
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { classeId: 'cl-fantome', groupe: 'Fantôme' }));
  });

  it('refuse un groupe qui ne porte pas le nom de la classe', async () => {
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { classeId: CL2, groupe: NOM_CL1 }));
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { classeId: CL2 }));
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { groupe: NOM_CL2 }));
  });

  it('refuse un classeId de type incorrect', async () => {
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { classeId: 42, groupe: NOM_CL2 }));
  });

  it('refuse une classe sur un enseignant ou un administrateur', async () => {
    await assertFails(updateDoc(userRef(admin(), 'prof-cl1'), { classeId: CL1, groupe: NOM_CL1 }));
    await assertFails(setDoc(userRef(admin(), 'admin'), profile('admin', { classeId: CL1, groupe: NOM_CL1 })));
  });

  it('refuse un rôle inconnu, un champ inconnu ou un consentement non booléen', async () => {
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { role: 'superadmin' }));
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { extra: 1 }));
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { biometricConsent: 'oui' }));
  });

  it('promouvoir un étudiant en enseignant exige de retirer sa classe', async () => {
    await assertFails(updateDoc(userRef(admin(), 'stu-cl1-a'), { role: 'prof' }));
    await assertSucceeds(updateDoc(userRef(admin(), 'stu-cl1-a'), { role: 'prof', classeId: null, groupe: null }));
  });

  it('crée un étudiant rattaché à une classe, un étudiant sans classe et un enseignant', async () => {
    await assertSucceeds(setDoc(userRef(admin(), 'new-stu'), student(CL1, NOM_CL1)));
    await assertSucceeds(setDoc(userRef(admin(), 'new-free'), student(null, null)));
    await assertSucceeds(setDoc(userRef(admin(), 'new-prof'), profile('prof')));
  });

  it('refuse de créer un profil incohérent', async () => {
    await assertFails(setDoc(userRef(admin(), 'bad-1'), student('cl-fantome', 'Fantôme')));
    await assertFails(setDoc(userRef(admin(), 'bad-2'), { nom: 'x', role: 'prof' }));
  });

  it('seule l\'administration crée et supprime des profils', async () => {
    await assertFails(setDoc(userRef(as('prof-both'), 'new-stu'), student(CL1, NOM_CL1)));
    await assertFails(setDoc(userRef(as('stu-cl1-a'), 'new-stu'), student(CL1, NOM_CL1)));
    await assertFails(deleteDoc(userRef(as('prof-cl1'), 'stu-cl1-a')));
    await assertFails(deleteDoc(userRef(as('stu-cl1-a'), 'stu-cl1-a')));
    await assertSucceeds(deleteDoc(userRef(admin(), 'stu-cl1-a')));
  });
});

describe('les autres collections ne changent pas de comportement', () => {
  it('un membre lit toujours les classes ; seule l\'administration les écrit', async () => {
    await assertSucceeds(getDoc(doc(as('stu-cl1-a'), 'classes', CL1)));
    await assertSucceeds(getDoc(doc(as('prof-none'), 'classes', CL2)));
    await assertFails(updateDoc(doc(as('prof-both'), 'classes', CL1), { profIds: ['prof-both', 'prof-none'] }));
    await assertSucceeds(updateDoc(doc(as('admin'), 'classes', CL1), { profIds: ['prof-both', 'prof-none'] }));
  });

  it('un compte sans profil ne lit toujours pas les classes', async () => {
    await assertFails(getDoc(doc(as('orphan'), 'classes', CL1)));
  });

  it('un étudiant lit toujours sa propre présence et pas celle d\'un autre', async () => {
    await asServer(async (db) => {
      await setDoc(doc(db, 'attendance', 's1_stu-cl1-a'), { etudiantId: 'stu-cl1-a', seanceId: 's1', statut: 'present' });
      await setDoc(doc(db, 'attendance', 's1_stu-cl1-b'), { etudiantId: 'stu-cl1-b', seanceId: 's1', statut: 'absent' });
    });
    await assertSucceeds(getDoc(doc(as('stu-cl1-a'), 'attendance', 's1_stu-cl1-a')));
    await assertFails(getDoc(doc(as('stu-cl1-a'), 'attendance', 's1_stu-cl1-b')));
    await assertSucceeds(getDoc(doc(as('prof-cl2'), 'attendance', 's1_stu-cl1-b')));
  });

  it('un étudiant ne réclame que sur une séance qui existe', async () => {
    await asServer((db) => setDoc(doc(db, 'sessions', 's1'), { classeId: CL1, profId: 'prof-cl1', statut: 'fermee' }));
    const claim = (seanceId, extra = {}) =>
      setDoc(doc(as('stu-cl1-a'), 'complaints', 'r1'), { etudiantId: 'stu-cl1-a', seanceId, statut: 'pending', ...extra });
    await assertFails(claim('seance-fantome'));
    await assertFails(claim('s1', { statut: 'accepted' }));
    await assertFails(claim('s1', { etudiantId: 'stu-cl1-b' }));
    await assertSucceeds(claim('s1'));
  });

  it('seul l\'enseignant de la séance l\'ouvre avec ses présences, la ferme et prévient les absents', async () => {
    // Les deux lots d'AppState : createSession puis closeSession.
    const open = (uid) => {
      const db = as(uid);
      const batch = writeBatch(db);
      batch.set(doc(db, 'sessions', 's1'), { classeId: CL1, profId: 'prof-cl1', statut: 'ouverte' });
      batch.set(doc(db, 'attendance', 's1_stu-cl1-a'), { etudiantId: 'stu-cl1-a', seanceId: 's1', statut: 'absent' });
      return batch.commit();
    };
    const close = (uid) => {
      const db = as(uid);
      const batch = writeBatch(db);
      batch.update(doc(db, 'sessions', 's1'), { statut: 'fermee' });
      batch.set(doc(db, 'notifications', 'n1'), { userId: 'stu-cl1-a', type: 'absence', read: false });
      return batch.commit();
    };
    await assertFails(open('prof-cl2'));
    await assertFails(open('stu-cl1-a'));
    await assertSucceeds(open('prof-cl1'));
    await assertFails(close('prof-cl2'));
    await assertSucceeds(close('prof-cl1'));
    await assertFails(
      updateDoc(doc(as('stu-cl1-a'), 'attendance', 's1_stu-cl1-a'), { statut: 'present' }),
    );
    await assertFails(
      setDoc(doc(as('stu-cl1-a'), 'notifications', 'n2'), { userId: 'prof-cl1', type: 'complaint', read: false }),
    );
  });
});
