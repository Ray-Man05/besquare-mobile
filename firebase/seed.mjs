// Remplit le projet BeSquare avec les comptes et les données de démonstration.
//
//   DEMO_PASSWORD='…' node firebase/seed.mjs chemin/vers/cle-compte-de-service.json [--reset]
//
// Les comptes Firebase Auth reçoivent des uid fixes (a1, u1, e1…) et le mot de
// passe DEMO_PASSWORD : relancer le script les remet à jour. --reset vide
// d'abord les six collections Firestore (les comptes Auth créés depuis l'app
// restent, à supprimer dans la console). Aucune dépendance : Node 18+ suffit.
// La clé du compte de service donne un accès administrateur : elle reste hors du dépôt.

import { createSign } from 'node:crypto';
import { readFileSync } from 'node:fs';

const [keyPath, ...flags] = process.argv.slice(2);
const password = process.env.DEMO_PASSWORD;
if (!keyPath || !password || password.length < 6) {
  console.error(
    "Usage : DEMO_PASSWORD='6 caractères minimum' node firebase/seed.mjs cle.json [--reset]",
  );
  process.exit(1);
}

const key = JSON.parse(readFileSync(keyPath, 'utf8'));
const project = key.project_id;
const documents = `projects/${project}/databases/(default)/documents`;
const firestoreApi = `https://firestore.googleapis.com/v1/${documents}`;
const authApi = `https://identitytoolkit.googleapis.com/v1/projects/${project}`;

// --- Données de démonstration (dates relatives au jour du seed) ---

const L3_INFO = 'L3 Informatique';
const L3_MATH = 'L3 Mathématiques';
// Identifiant de chaque classe : users.classeId le désigne (base des règles Firestore).
const CLASS_ID = { [L3_INFO]: 'cl1', [L3_MATH]: 'cl2' };

function at(daysAgo, hours, minutes = 0) {
  const d = new Date();
  d.setDate(d.getDate() - daysAgo);
  d.setHours(hours, minutes, 0, 0);
  return d;
}

const staff = (id, role, prenom, nom, email, matricule) =>
  ({ id, nom, prenom, email, role, groupe: null, classeId: null, matricule, biometricConsent: false });

const student = (id, prenom, nom, email, groupe, matricule, biometricConsent) =>
  ({
    id, nom, prenom, email, role: 'etudiant',
    groupe, classeId: CLASS_ID[groupe], matricule, biometricConsent,
  });

const users = [
  staff('a1', 'admin', 'Admin', 'Scolarité', 'admin@example.ma', 'ADM-001'),
  staff('u1', 'prof', 'Prof. Outmane', 'Bourkoukou', 'prof@example.ma', 'ENS-101'),
  staff('u2', 'prof', 'Prof. Nadia', 'Benbrahim', 'benbrahim@example.ma', 'ENS-102'),
  student('e1', 'Salmane', 'Elouzi', 'salmane@example.ma', L3_INFO, '2026001', true),
  student('e2', 'Mohamed Aniss', 'Hach', 'aniss@example.ma', L3_INFO, '2026002', true),
  student('e3', 'Walid', 'Idrissi Labkhati', 'walid@example.ma', L3_INFO, '2026003', false),
  student('e4', 'Rayane', 'Jaouhari', 'rayane@example.ma', L3_INFO, '2026004', true),
  student('e5', 'Mafuleti', 'Luwi', 'mafuleti@example.ma', L3_INFO, '2026005', true),
  student('e6', 'Fatima Zahra', 'Tazi', 'fatima@example.ma', L3_MATH, '2026006', true),
  student('e7', 'Youssef', 'El Amrani', 'youssef@example.ma', L3_MATH, '2026007', false),
  student('e8', 'Kenza', 'Chakib', 'kenza@example.ma', L3_MATH, '2026008', true),
];

const monthStart = new Date(new Date().getFullYear(), new Date().getMonth(), 1);

// L'effectif suit User.classeId, comme dans l'app.
const classe = (id, nom, code, profIds) => ({
  id,
  nom,
  code,
  profIds,
  studentIds: users.filter((u) => u.classeId === id).map((u) => u.id),
  createdAt: monthStart,
});

const classes = [
  classe('cl1', L3_INFO, 'L3-INFO', ['u1']),
  classe('cl2', L3_MATH, 'L3-MATH', ['u1', 'u2']),
];

const session = (id, titre, classeId, debut, fin, salle, dureeMinutes = 120) => ({
  id,
  titre,
  classeId,
  profId: 'u1',
  debut,
  fin,
  dureeMinutes,
  maxDureeMinutes: 180,
  statut: fin ? 'fermee' : 'ouverte',
  salle,
  ouverteJusquaArret: false,
});

const sessions = [
  session('s1', 'TD Algèbre', 'cl1', at(0, 8), null, 'Amphi B'),
  session('s2', 'Cours de Programmation', 'cl1', at(1, 10), at(1, 12), 'Salle 12'),
  session('s3', 'TD Statistiques', 'cl1', at(3, 14), at(3, 16), 'Salle 8'),
  session('s4', 'TP Bases de Données', 'cl1', at(5, 9), at(5, 11), 'Labo Info 2'),
  session('s5', 'Analyse Numérique', 'cl2', at(2, 10), at(2, 11, 30), 'Amphi A', 90),
];

// Même identifiant que Presence.idFor : {seanceId}_{etudiantId}.
const mark = (seanceId, etudiantId, statut, methode, timestamp, score = null) => ({
  id: `${seanceId}_${etudiantId}`,
  etudiantId,
  seanceId,
  statut,
  methode,
  timestamp,
  checkedByHuman: true,
  score,
  modelVersion: methode === 'face' ? 'face_recognition-v1' : null,
});

const attendance = [
  mark('s1', 'e1', 'present', 'face', at(0, 8, 4), 0.95),
  mark('s1', 'e2', 'absent', 'manuel', at(0, 8, 12)),
  mark('s1', 'e3', 'present', 'qr', at(0, 8, 6)),
  mark('s1', 'e4', 'retard', 'manuel', at(0, 8, 22)),
  mark('s1', 'e5', 'present', 'voice', at(0, 8, 7), 0.91),
  mark('s2', 'e1', 'present', 'face', at(1, 10, 5), 0.94),
  mark('s2', 'e2', 'absent', 'manuel', at(1, 10, 10)),
  mark('s2', 'e3', 'present', 'qr', at(1, 10, 8)),
  mark('s2', 'e4', 'present', 'manuel', at(1, 10, 25)), // corrigée par la réclamation r2
  mark('s2', 'e5', 'present', 'voice', at(1, 10, 6), 0.89),
  mark('s3', 'e1', 'absent', 'manuel', at(3, 14, 15)),
  mark('s3', 'e2', 'present', 'face', at(3, 14, 4), 0.92),
  mark('s3', 'e3', 'present', 'manuel', at(3, 14, 5)),
  mark('s3', 'e4', 'present', 'qr', at(3, 14, 3)),
  mark('s3', 'e5', 'retard', 'manuel', at(3, 14, 22)),
  mark('s4', 'e1', 'present', 'voice', at(5, 9, 4), 0.91),
  mark('s4', 'e2', 'present', 'face', at(5, 9, 5), 0.95),
  mark('s4', 'e3', 'excuse', 'manuel', at(5, 9, 10)),
  mark('s4', 'e4', 'present', 'manuel', at(5, 9, 3)),
  mark('s4', 'e5', 'present', 'face', at(5, 9, 6), 0.9),
  mark('s5', 'e6', 'present', 'face', at(2, 10, 4), 0.93),
  mark('s5', 'e7', 'absent', 'manuel', at(2, 10, 12)),
  mark('s5', 'e8', 'present', 'qr', at(2, 10, 5)),
];

const complaints = [
  {
    id: 'r1',
    etudiantId: 'e2',
    seanceId: 's2',
    text: "J'étais présent à la séance de programmation mais le professeur m'a oublié.",
    raison: 'Oubli du professeur',
    statut: 'pending',
    dateReclamation: at(1, 15, 30),
    reviewedBy: null,
    reviewedAt: null,
    reviewReason: null,
  },
  {
    id: 'r2',
    etudiantId: 'e4',
    seanceId: 's2',
    text: "J'avais un retard justifié par un rendez-vous médical.",
    raison: 'Retard justifié',
    statut: 'accepted',
    dateReclamation: at(1, 13, 15),
    reviewedBy: 'u1',
    reviewedAt: at(1, 17),
    reviewReason: 'Justificatif médical accepté.',
  },
  {
    id: 'r3',
    etudiantId: 'e1',
    seanceId: 's4',
    text: "Le QR code ne s'est pas scanné au premier essai, appel vocal validé.",
    raison: 'Problème technique',
    statut: 'accepted',
    dateReclamation: at(4, 11, 20),
    reviewedBy: 'u1',
    reviewedAt: at(4, 16),
    reviewReason: 'Présence confirmée via appel vocal.',
  },
];

const notifications = [
  {
    id: 'n1',
    userId: 'e1',
    type: 'absence',
    title: 'Absence enregistrée — TD Statistiques',
    body: 'Vous avez été marqué absent lors de la séance TD Statistiques. Vous pouvez déposer une réclamation si besoin.',
    entityId: 's3',
    read: false,
    createdAt: at(3, 16, 5),
  },
  {
    id: 'n2',
    userId: 'e1',
    type: 'decision',
    title: 'Réclamation acceptée',
    body: 'Votre réclamation pour TP Bases de Données a été acceptée par Prof. Outmane Bourkoukou.',
    entityId: 'r3',
    read: true,
    createdAt: at(4, 16, 5),
  },
  {
    id: 'n3',
    userId: 'e2',
    type: 'absence',
    title: 'Absence enregistrée — Cours de Programmation',
    body: 'Vous avez été marqué absent lors de la séance Cours de Programmation.',
    entityId: 's2',
    read: false,
    createdAt: at(1, 12, 10),
  },
  {
    id: 'n4',
    userId: 'u1',
    type: 'complaint',
    title: 'Nouvelle réclamation — Mohamed Aniss Hach',
    body: 'Réclamation soumise pour Cours de Programmation (Oubli du professeur).',
    entityId: 'r1',
    read: false,
    createdAt: at(1, 15, 31),
  },
];

const collections = { users, classes, sessions, attendance, complaints, notifications };

// --- Accès aux API Google avec le compte de service ---

async function json(res) {
  const body = await res.json();
  if (!res.ok) throw new Error(body.error?.message ?? JSON.stringify(body));
  return body;
}

// JWT signé avec la clé privée, échangé contre un jeton d'accès OAuth.
async function accessToken() {
  const now = Math.floor(Date.now() / 1000);
  const encode = (part) => Buffer.from(JSON.stringify(part)).toString('base64url');
  const unsigned = `${encode({ alg: 'RS256', typ: 'JWT' })}.${encode({
    iss: key.client_email,
    scope: 'https://www.googleapis.com/auth/cloud-platform',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  })}`;
  const signature = createSign('RSA-SHA256')
    .update(unsigned)
    .sign(key.private_key, 'base64url');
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

// Crée le compte avec son uid fixe, ou le remet à jour s'il existe déjà.
async function upsertAccount(user) {
  const account = {
    localId: user.id,
    email: user.email,
    password,
    displayName: `${user.prenom} ${user.nom}`,
    emailVerified: true,
  };
  const res = await call(`${authApi}/accounts`, account);
  if (res.ok) return;
  const message = (await res.json()).error?.message ?? `HTTP ${res.status}`;
  if (!message.startsWith('DUPLICATE_LOCAL_ID')) {
    // EMAIL_EXISTS : l'email appartient à un autre uid (compte créé à la main ou depuis l'app).
    throw new Error(`${user.email} : ${message}`);
  }
  await json(await call(`${authApi}/accounts:update`, account));
}

// Valeur au format de l'API REST Firestore.
function value(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(value) } };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') {
    return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  }
  return { stringValue: v };
}

// Un commit Firestore accepte 500 écritures au plus.
async function commit(writes) {
  for (let i = 0; i < writes.length; i += 500) {
    await json(await call(`${firestoreApi}:commit`, { writes: writes.slice(i, i + 500) }));
  }
}

async function documentNames(collection) {
  const names = [];
  let pageToken = '';
  do {
    const query = pageToken ? `&pageToken=${encodeURIComponent(pageToken)}` : '';
    const page = await json(await call(`${firestoreApi}/${collection}?pageSize=300${query}`));
    names.push(...(page.documents ?? []).map((d) => d.name));
    pageToken = page.nextPageToken ?? '';
  } while (pageToken);
  return names;
}

// --- Exécution ---

for (const user of users) await upsertAccount(user);

if (flags.includes('--reset')) {
  const deletes = [];
  for (const name of Object.keys(collections)) {
    for (const doc of await documentNames(name)) deletes.push({ delete: doc });
  }
  await commit(deletes);
  console.log(`${deletes.length} document(s) supprimé(s).`);
}

const writes = Object.entries(collections).flatMap(([name, docs]) =>
  docs.map(({ id, ...data }) => ({
    update: {
      name: `${documents}/${name}/${id}`,
      fields: Object.fromEntries(Object.entries(data).map(([k, v]) => [k, value(v)])),
    },
  })),
);
await commit(writes);

console.log(`Projet ${project} : ${users.length} comptes, ${writes.length} documents.`);
for (const u of users) console.log(`  ${u.role.padEnd(8)} ${u.email}`);
