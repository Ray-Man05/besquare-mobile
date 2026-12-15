// Tests du plan de migration users.groupe -> users.classeId (sans réseau ni émulateur).
//   cd firebase && node --test tests/migrate-classe-id.test.mjs

import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { planClasseIdMigration } from '../lib/classe-id-migration.mjs';

const classes = [
  { id: 'cl1', nom: 'L3 Informatique', studentIds: ['e1', 'e2'] },
  { id: 'cl2', nom: 'L3 Mathématiques', studentIds: ['e6'] },
];
const stu = (id, extra = {}) => ({ id, role: 'etudiant', groupe: null, ...extra });

describe('planClasseIdMigration', () => {
  it('rattache chaque étudiant à la classe que son groupe nomme', () => {
    const users = [
      stu('e1', { groupe: 'L3 Informatique' }),
      stu('e2', { groupe: 'L3 Informatique' }),
      stu('e6', { groupe: 'L3 Mathématiques' }),
    ];
    const { writes, report, blocking } = planClasseIdMigration(users, classes);
    assert.deepEqual(writes, [
      { id: 'e1', fields: { classeId: 'cl1', groupe: 'L3 Informatique' } },
      { id: 'e2', fields: { classeId: 'cl1', groupe: 'L3 Informatique' } },
      { id: 'e6', fields: { classeId: 'cl2', groupe: 'L3 Mathématiques' } },
    ]);
    assert.deepEqual(report.toSet, ['e1', 'e2', 'e6']);
    assert.deepEqual(blocking, []);
    assert.deepEqual(report.mirrorDrift, []);
  });

  it('est idempotente : un profil déjà migré ne produit aucune écriture', () => {
    const users = [
      stu('e1', { groupe: 'L3 Informatique', classeId: 'cl1' }),
      stu('e2', { groupe: 'L3 Informatique', classeId: 'cl1' }),
      stu('e6', { groupe: 'L3 Mathématiques', classeId: 'cl2' }),
    ];
    const { writes, report } = planClasseIdMigration(users, classes);
    assert.equal(writes.length, 0);
    assert.deepEqual(report.alreadyOk, ['e1', 'e2', 'e6']);
  });

  it('signale sans écrire un groupe qui ne désigne aucune classe', () => {
    const { writes, report, blocking } = planClasseIdMigration([stu('e9', { groupe: 'Groupe fantôme' })], classes);
    assert.equal(writes.length, 0);
    assert.deepEqual(report.unresolved, ['e9']);
    assert.deepEqual(blocking, ['e9']);
  });

  it('signale sans écrire des noms de classe en double', () => {
    const dup = [...classes, { id: 'cl9', nom: 'L3 Informatique', studentIds: [] }];
    const { writes, report } = planClasseIdMigration([stu('e1', { groupe: 'L3 Informatique' })], dup);
    assert.equal(writes.length, 0);
    assert.deepEqual(report.ambiguous, ['e1']);
  });

  it('signale un classeId qui désigne une classe inexistante', () => {
    const { writes, report } = planClasseIdMigration([stu('e1', { classeId: 'cl-x', groupe: 'L3 Informatique' })], classes);
    assert.equal(writes.length, 0);
    assert.deepEqual(report.danglingClasseId, ['e1']);
  });

  it('réaligne le nom affiché sur la classe désignée par classeId', () => {
    const { writes, report } = planClasseIdMigration([stu('e1', { classeId: 'cl2', groupe: 'L3 Informatique' })], classes);
    assert.deepEqual(writes, [{ id: 'e1', fields: { classeId: 'cl2', groupe: 'L3 Mathématiques' } }]);
    assert.deepEqual(report.toFixLabel, ['e1']);
  });

  it('un étudiant sans classe reçoit un classeId null explicite, une seule fois', () => {
    const first = planClasseIdMigration([stu('e5')], classes);
    assert.deepEqual(first.writes, [{ id: 'e5', fields: { classeId: null } }]);
    const again = planClasseIdMigration([stu('e5', { classeId: null })], classes);
    assert.equal(again.writes.length, 0);
  });

  it('ne touche pas aux enseignants et administrateurs, mais signale un reste de classe', () => {
    const users = [
      { id: 'u1', role: 'prof', groupe: null },
      { id: 'a1', role: 'admin', groupe: null },
      { id: 'u2', role: 'prof', groupe: 'L3 Informatique' },
    ];
    const { writes, report } = planClasseIdMigration(users, classes);
    assert.equal(writes.length, 0);
    assert.deepEqual(report.staffWithClass, ['u2']);
  });

  it('signale un miroir classes.studentIds qui ne suit pas les rattachements', () => {
    const users = [stu('e1', { groupe: 'L3 Informatique' })]; // e2 absent de users, présent dans cl1.studentIds
    const { report } = planClasseIdMigration(users, classes);
    assert.deepEqual(report.mirrorDrift.sort(), ['cl1', 'cl2']);
  });
});
