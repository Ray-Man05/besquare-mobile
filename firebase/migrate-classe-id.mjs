// Migration users.groupe -> users.classeId.
//
//   node firebase/migrate-classe-id.mjs cle-compte-de-service.json
//       Simulation : lit users et classes, affiche le plan, n'écrit rien.
//
//   node firebase/migrate-classe-id.mjs cle.json --apply --confirm-project=<project_id>
//       Écrit classeId (et groupe) sur les profils concernés.
//
//   FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node firebase/migrate-classe-id.mjs --project=demo-besquare [--apply]
//       Répétition sur l'émulateur (aucune clé, aucune donnée réelle).
//
// À lancer AVANT de déployer les nouvelles règles : tant qu'un étudiant n'a pas de classeId,
// son enseignant ne le lit plus. Les cas non résolus (groupe inconnu, noms de classe en double,
// classeId orphelin) sont listés et jamais écrits ; l'écriture est refusée tant qu'il en reste,
// sauf --allow-unresolved. La clé du compte de service reste hors du dépôt.

import { createSign } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { planClasseIdMigration } from './lib/classe-id-migration.mjs';

const args = process.argv.slice(2);
const flag = (name) => args.find((a) => a.startsWith(`--${name}=`))?.split('=')[1];
const keyPath = args.find((a) => !a.startsWith('--'));
const emulator = process.env.FIRESTORE_EMULATOR_HOST;
const apply = args.includes('--apply');

let project;
let key;
if (emulator) {
  project = flag('project');
  if (!project) fail('Avec FIRESTORE_EMULATOR_HOST, passez --project=<id>.');
} else {
  if (!keyPath) fail('Usage : node firebase/migrate-classe-id.mjs cle.json [--apply --confirm-project=<id>]');
  key = JSON.parse(readFileSync(keyPath, 'utf8'));
  project = key.project_id;
}
if (apply && !emulator && flag('confirm-project') !== project) {
  fail(`--apply exige --confirm-project=${project} (garde-fou contre le mauvais projet).`);
}

const documents = `projects/${project}/databases/(default)/documents`;
const firestoreApi = emulator
  ? `http://${emulator}/v1/${documents}`
  : `https://firestore.googleapis.com/v1/${documents}`;

function fail(message) {
  console.error(message);
  process.exit(1);
}

async function json(res) {
  const body = await res.json();
  if (!res.ok) throw new Error(body.error?.message ?? JSON.stringify(body));
  return body;
}

// JWT signé avec la clé privée, échangé contre un jeton OAuth (même principe que seed.mjs).
async function accessToken() {
  if (emulator) return 'owner';
  const now = Math.floor(Date.now() / 1000);
  const encode = (part) => Buffer.from(JSON.stringify(part)).toString('base64url');
  const unsigned = `${encode({ alg: 'RS256', typ: 'JWT' })}.${encode({
    iss: key.client_email,
    scope: 'https://www.googleapis.com/auth/cloud-platform',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  })}`;
  const signature = createSign('RSA-SHA256').update(unsigned).sign(key.private_key, 'base64url');
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${unsigned}.${signature}`,
    }),
  });
  return (await json(res)).access_token;
}

const token = await accessToken();
const call = (url, body) =>
  fetch(url, {
    method: body ? 'POST' : 'GET',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body),
  });

// Valeur REST Firestore -> valeur JavaScript (types utilisés par users et classes).
function decode(v) {
  if ('nullValue' in v) return null;
  if ('stringValue' in v) return v.stringValue;
  if ('booleanValue' in v) return v.booleanValue;
  if ('integerValue' in v) return Number(v.integerValue);
  if ('doubleValue' in v) return v.doubleValue;
  if ('timestampValue' in v) return v.timestampValue;
  if ('arrayValue' in v) return (v.arrayValue.values ?? []).map(decode);
  return undefined;
}

async function readCollection(name) {
  const docs = [];
  let pageToken = '';
  do {
    const query = pageToken ? `&pageToken=${encodeURIComponent(pageToken)}` : '';
    const page = await json(await call(`${firestoreApi}/${name}?pageSize=300${query}`));
    for (const d of page.documents ?? []) {
      const data = Object.fromEntries(Object.entries(d.fields ?? {}).map(([k, v]) => [k, decode(v)]));
      docs.push({ id: d.name.split('/').pop(), ...data });
    }
    pageToken = page.nextPageToken ?? '';
  } while (pageToken);
  return docs;
}

const encode = (v) => (v === null ? { nullValue: null } : { stringValue: v });

const users = await readCollection('users');
const classes = await readCollection('classes');
const { writes, report, blocking } = planClasseIdMigration(users, classes);

console.log(`Projet ${project}${emulator ? ' (émulateur)' : ''} : ${users.length} profils, ${classes.length} classes.`);
for (const [label, ids] of Object.entries(report)) {
  if (ids.length) console.log(`  ${label.padEnd(18)} ${ids.length}  ${ids.slice(0, 8).join(', ')}${ids.length > 8 ? ', …' : ''}`);
}
console.log(`${writes.length} écriture(s) prévue(s).`);

if (!apply) {
  console.log('Simulation : rien n\'a été écrit. Relancez avec --apply pour écrire.');
  process.exit(0);
}
if (blocking.length && !args.includes('--allow-unresolved')) {
  fail(`${blocking.length} profil(s) non résolu(s) (${blocking.join(', ')}) : corrigez-les ou ajoutez --allow-unresolved.`);
}

// Un commit Firestore accepte 500 écritures au plus ; updateMask ne touche que classeId / groupe.
for (let i = 0; i < writes.length; i += 400) {
  const batch = writes.slice(i, i + 400).map(({ id, fields }) => ({
    update: {
      name: `${documents}/users/${id}`,
      fields: Object.fromEntries(Object.entries(fields).map(([k, v]) => [k, encode(v)])),
    },
    updateMask: { fieldPaths: Object.keys(fields) },
    currentDocument: { exists: true },
  }));
  await json(await call(`${firestoreApi}:commit`, { writes: batch }));
}
console.log(`${writes.length} profil(s) mis à jour.`);
