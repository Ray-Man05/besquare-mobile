---
theme: none
title: BeSquare, gestion intelligente des absences
info: |
  Présentation du projet BeSquare : FST Marrakech, IRISI, 2026–2027.
colorSchema: dark
canvasWidth: 1280
aspectRatio: 16/9
transition: fade
fonts:
  provider: none
drawings:
  persist: false
layout: cover
---

<div class="cover">
  <p class="in">Projet intégrateur · Application mobile</p>
  <h1 class="in" style="--i: 1">BeSquare</h1>
  <p class="sub in" style="--i: 2">Gestion intelligente des absences</p>
  <p class="what in" style="--i: 3">Visage, voix, code QR ou appel manuel : l’application propose, le professeur valide.</p>
  <div class="names in" style="--i: 4"><span>Rayane Jaouhari</span><span>Mafuleti Luwi</span><span>Mohamed Aniss Hach</span><span>Salmane Elouzi</span><span>Walid Idrissi Labkhati</span></div>
</div>
<div class="band"><img src="/logos/besquare.svg" alt="BeSquare"><i /><img src="/logos/uca.png" alt="Université Cadi Ayyad"><img src="/logos/irisi.png" alt="IRISI"><img src="/logos/fst.png" alt="FST Marrakech"></div>
<Phone class="hero behind in" style="--i: 3" shot="eleve_walid" :w="292" :rx="5" :ry="26" :rz="-4" float />
<Phone class="hero main in" style="--i: 2" clip="prof-accueil" :w="338" :rx="5" :ry="-21" :rz="3" float loop />

<!--
Rayane ouvre la présentation.

BeSquare est une application mobile qui fait l’appel à la place du papier. Le téléphone que vous voyez est la vraie application : la séance se remplit pendant que les étudiants sont pointés.

Présenter l’équipe : cinq personnes, cinq parties, une démonstration en direct au milieu.
-->

---
part: vision
title: Du problème à la solution, en cinq parties
---

<div class="agenda">
<div v-for="(p, i) in [
  ['Vision', 'Rayane', 'D’où vient le besoin ?', 'Le constat, le coût réel d’un appel et la réponse proposée.'],
  ['Expérience', 'Aniss', 'Pour qui, et comment ?', 'Trois espaces dans une seule application Flutter, puis la démonstration.'],
  ['Données', 'Walid', 'Où vivent les données ?', 'Six collections Firestore et un CRUD réparti selon les rôles.'],
  ['Intelligence', 'Mafuleti', 'Que fait l’IA ?', 'Le visage est analysé sur le téléphone, la voix sur le PC.'],
  ['Confiance', 'Salmane', 'Pourquoi s’y fier ?', 'Droits d’accès, données séparées, audit du réseau, bilan.'],
]" :key="p[0]" class="in" :style="{ '--i': i + 1 }">
  <b>{{ i + 1 }}</b>
  <h2>{{ p[0] }}</h2>
  <span class="who">{{ p[1] }}</span>
  <p class="cream">{{ p[2] }}</p>
  <p>{{ p[3] }}</p>
</div>
</div>
<p class="between in" style="--i: 7"><Ph name="scan" /> Démonstration en direct entre la partie 2 et la partie 3</p>

<!--
Annoncer le plan en une phrase par partie. Chaque nom sous le titre est la personne qui parlera.

La règle en haut de chaque diapositive rappelle où nous en sommes.
-->

---
part: vision
title: L’appel manuel ralentit le cours
clicks: 1
---

<div class="problem">
<div>
<p class="big in" style="--i: 1">Chaque appel se déroule de la même façon : une liste, des noms lus à voix haute, des croix dans des cases. Que l’appel vienne en milieu de séance ou à la toute fin, il prend toujours trop de temps.</p>
<div class="point in" style="--i: 2"><Ph name="clock" /><div><h3>Du temps de cours perdu</h3><p>Cinq secondes par nom, à chaque séance, pour chaque classe.</p></div></div>
<div class="point in" style="--i: 3"><Ph name="warning" /><div><h3>Des oublis difficiles à corriger</h3><p>Une croix mal placée se découvre des semaines plus tard.</p></div></div>
<div class="point in" style="--i: 4"><Ph name="chart" /><div><h3>Des informations incomplètes</h3><p>On n’enregistre presque jamais les retards en tant que tels. De plus, on manque de suivi à long terme sur le taux d’absentéisme des élèves.</p></div></div>
</div>
<RollCall class="in" style="--i: 2" />
</div>

<!--
Laisser le compteur tourner : quarante noms à cinq secondes, cela fait 3 min 20.

Clic : la même durée répétée sur 24 séances, un semestre de six mois, donne 1 h 20. C’est la moitié d’un cours entier passée à faire l’appel.

C’est une estimation : quarante étudiants, cinq secondes par nom. Avec une classe plus petite le chiffre baisse, le problème reste le même.
-->

---
part: vision
title: Un appel assisté, validé par le professeur
lead: Quatre façons de pointer. Aucune présence n’est enregistrée sans l’accord du professeur.
clicks: 5
---

<Lineup :items="[
  { title: 'Scan facial', icon: 'scan', shot: 'scan', text: 'Le téléphone reconnaît les visages et n’envoie que des empreintes.' },
  { title: 'Appel vocal', icon: 'mic', shot: 'voix', text: 'Un nom, un « présent » : le PC de la salle transcrit la réponse.' },
  { title: 'Code QR', icon: 'qr', shot: 'qr', text: 'Un code par séance. Le scan est encore simulé dans cette version.' },
  { title: 'Manuel', icon: 'check', shot: 'menu', text: 'Présent, absent, retard ou excusé, en deux touches.' },
]" />

<!--
Quatre clics, un par mode ; le cinquième remet les quatre côte à côte.

Insister sur la phrase sous le titre : le visage et la voix ne font que proposer. C’est le professeur qui appuie sur « Valider ».

Code QR : l’écran existe et enregistre la présence, mais le scan par le téléphone de l’étudiant est simulé. Le dire si la question vient.
-->

---
part: vision
title: BeSquare en chiffres
---

<div class="figures">
  <div class="card in" style="--i: 1"><b><Count :to="3" /></b><h2>rôles</h2><p>admin, enseignant, étudiant</p></div>
  <div class="card in" style="--i: 2"><b><Count :to="4" /></b><h2>modes de pointage</h2><p>visage, voix, code QR, manuel</p></div>
  <div class="card in" style="--i: 3"><b><Count :to="7" /></b><h2>entités gérées</h2><p>de l’utilisateur à la notification</p></div>
  <div class="card wide in" style="--i: 4"><b><Count :to="301" /></b><div><h2>tests automatisés</h2><p>125 pour l’application, 111 pour le service IA, 65 pour la base et ses règles</p></div></div>
  <div class="card zero in" style="--i: 5"><b>0</b><div><h2>image envoyée</h2><p>analyse sur le téléphone</p></div></div>
</div>

<!--
Ces chiffres reviennent dans la suite : les rôles chez Aniss, les entités chez Walid, les images qui ne quittent pas le téléphone chez Mafuleti et Salmane.

Les 301 tests tournent dans GitHub Actions : 125 dans l’application Flutter, 111 dans le service IA, 65 côté Firebase, dont 56 sur les règles d’accès.
-->

---
layout: opener
part: experience
bare: true
line: Trois espaces, un même langage visuel, un seul code Flutter.
---

<Phone class="closeup in" shot="seance" :w="560" :rx="14" :ry="-30" :rz="9" float />

<!--
Aniss prend la parole.

Annoncer ce qui suit : à qui s’adresse l’application, ce que voit chaque rôle, puis comment l’interface est construite.
-->

---
part: experience
title: Trois espaces, trois rôles
lead: Une seule application. Le compte connecté décide de l’espace qui s’ouvre.
---

<div class="trio">
  <div class="in" style="--i: 1"><h2>Étudiant</h2><p>Suit ses présences et conteste une absence.</p><Phone shot="eleve_home" :w="262" :ry="24" :rx="2" /></div>
  <div class="in" style="--i: 2"><h2>Enseignant</h2><p>Ouvre la séance, pointe la classe, tranche les réclamations.</p><Phone shot="prof_home" :w="286" /></div>
  <div class="in" style="--i: 3"><h2>Administration</h2><p>Gère les comptes, les classes et les effectifs.</p><Phone shot="admin_home" :w="262" :ry="-24" :rx="2" /></div>
</div>

<!--
Il n’y a pas trois applications : c’est le rôle enregistré dans le profil qui choisit l’écran d’accueil après la connexion.

Présenter les trois rôles en une phrase chacun. Le détail arrive dans les trois diapositives suivantes.
-->

---
part: experience
title: L’enseignant pilote la séance
clicks: 3
---

<Tour :steps="[
  { title: 'Tableau de bord', text: 'La séance en cours, son taux de présence et les étudiants pointés, mis à jour en direct.', clip: 'prof-accueil' },
  { title: 'Pointage', text: 'Filtrer les absents, ouvrir le menu d’un étudiant, corriger son statut.', clip: 'prof-pointage' },
  { title: 'Séances', text: 'Toutes les séances du professeur, ouvertes ou fermées, avec leur assiduité.', clip: 'prof-seances' },
  { title: 'Réclamations', text: 'Accepter ou rejeter. Accepter remet l’étudiant présent.', clip: 'prof-reclamations' },
]" />

<!--
Chaque clic lance la vidéo suivante et éclaire sa ligne.

1. Le taux monte pendant que la classe est pointée ; l’anneau passe du rouge au crème au-dessus de 75 %.
2. Deux absents, un menu, et le total se met à jour.
3. Le professeur ne voit que ses propres séances.
4. Une réclamation acceptée corrige la présence sans autre manipulation.
-->

---
part: experience
aside: true
title: L’étudiant suit son assiduité
clicks: 3
---

<Tour flip :steps="[
  { title: 'Présences', text: 'Le taux, le seuil de 75 % et chaque séance avec sa méthode de pointage.', clip: 'eleve-presences' },
  { title: 'Réclamations', text: 'Une absence injustifiée se conteste en deux touches, avec un motif.', clip: 'eleve-reclamer' },
  { title: 'Alertes', text: 'Chaque absence et chaque décision arrive avec un lien vers la séance.', clip: 'eleve-alertes' },
  { title: 'Biométrie', text: 'Le consentement s’active ou se retire ici, à tout moment.', clip: 'eleve-biometrie' },
]" />

<!--
1. L’étudiant voit seulement ses propres données.
2. Le bouton « Réclamer » n’apparaît que sur une absence ou un retard d’une séance terminée.
3. L’alerte ouvre directement la séance concernée.
4. Salmane reviendra sur le consentement : le retirer efface aussi les empreintes du visage.
-->

---
part: experience
title: L’administration supervise
clicks: 3
---

<Tour :steps="[
  { title: 'Aperçu', text: 'Utilisateurs, classes, présence globale, réclamations et consentements sur un écran.', clip: 'admin-apercu' },
  { title: 'Utilisateurs', text: 'Recherche par nom, email ou matricule, filtre par rôle, création et suppression.', clip: 'admin-utilisateurs' },
  { title: 'Classes', text: 'L’effectif se coche : professeurs responsables et étudiants inscrits.', clip: 'admin-classes' },
  { title: 'Fiches', text: 'Le détail d’un étudiant : assiduité, historique, inscription du visage.', clip: 'admin-fiche' },
]" />

<!--
1. Les tuiles sont cliquables, elles mènent aux listes.
2. La recherche filtre pendant la frappe.
3. Un étudiant appartient à une seule classe : le cocher ici le retire de l’ancienne.
4. La même fiche sert au professeur et à l’administration.
-->

---
part: experience
clicks: 3
---

<Zoom :views="[
  { shot: 'seance', x: 201, y: 437, scale: 0.68 },
  { shot: 'seance', x: 201, y: 300, scale: 1.62, mark: [13, 246, 376, 76] },
  { shot: 'voix_info', x: 201, y: 452, scale: 1.55, mark: [35, 276, 332, 350] },
  { shot: 'seance', x: 201, y: 390, scale: 1.62, mark: [13, 324, 376, 56] },
]" />

<div class="principles">
<h1 class="in">Moins de texte,<br>plus d’action</h1>
<ol>
  <li class="in" :class="{ now: $clicks === 1 }" style="--i: 1"><h2><b>01</b>Titres courts</h2><p>Une intention par bouton : scanner, appeler, afficher le code.</p></li>
  <li class="in" :class="{ now: $clicks === 2 }" style="--i: 2"><h2><b>02</b>Détails derrière ⓘ</h2><p>L’aide et la confidentialité sont à une touche, hors de l’écran principal.</p></li>
  <li class="in" :class="{ now: $clicks === 3 }" style="--i: 3"><h2><b>03</b>États visuels</h2><p>Couleurs, pastilles et compteurs se lisent avant le texte.</p></li>
</ol>
</div>

<!--
Trois clics, trois gros plans sur le même écran.

1. Trois outils, trois mots. Une première version expliquait chaque bouton : nous avons retiré les phrases.
2. Le texte long n’a pas disparu, il est derrière l’icône d’information.
3. Vert, rouge, ocre et gris : la barre donne l’état de la classe sans lire un seul nom.
-->

---
part: experience
title: Une charte, deux ambiances
clicks: 1
---

<div class="design">
<div>
  <div class="swatches in" style="--i: 1">
    <div><i style="background: #2f466f" /><span>Navy</span><small>#2F466F</small></div>
    <div><i style="background: #e4e3bc" /><span>Crème</span><small>#E4E3BC</small></div>
    <div><i style="background: #f7f5f1" /><span>Papier</span><small>#F7F5F1</small></div>
    <div><i style="background: #0b0f17" /><span>Nuit</span><small>#0B0F17</small></div>
  </div>
  <div class="type">
    <div class="card in" style="--i: 2"><b>Aa Bb</b><h3>Urbanist</h3><p>Titres et textes</p></div>
    <div class="card in" style="--i: 3"><b class="mono">09:41</b><h3>Geist Mono</h3><p>Heures, matricules</p></div>
    <div class="card in" style="--i: 4"><b class="cream"><Ph name="scan" /> <Ph name="mic" /> <Ph name="bell" /></b><h3>Phosphor</h3><p>Pictogrammes</p></div>
  </div>
  <p class="in" style="--i: 5; margin-top: 28px; max-width: 640px">Les couleurs et les styles sont définis dans un seul fichier, <code>app_theme.dart</code>. Le mode sombre garde les mêmes écrans et change seulement de palette.</p>
</div>
<div class="stage in" style="--i: 1"><Wipe light="seance" dark="dark_seance" :w="350" /></div>
</div>

<!--
Laisser la ligne balayer l’écran quelques secondes, puis cliquer pour l’arrêter au milieu.

Le thème est construit par une fonction, buildAppTheme, appelée une fois en clair et une fois en sombre. Les statuts gardent un contraste d’au moins 4,5 dans les deux modes.
-->

---
part: experience
title: Un seul code, un seul état
lead: Flutter 3.50 et Dart 3.14, pour Android et iOS.
---

<div class="flutter">
<StateLoop />
<div class="in" style="--i: 4">

```dart
// main.dart : le rôle choisit l'espace
return switch (state.currentUser?.role) {
  null    => const LoginScreen(),
  'admin' => const AdminDashboard(),
  'prof'  => const TeacherDashboard(),
  _       => const StudentHome(),
};
```

<p style="margin-top: 24px">Aucun écran ne parle directement à la base. Il lit <strong>AppState</strong>, lui demande une action, puis se redessine quand Firestore renvoie le changement.</p>
</div>
</div>

<!--
À gauche, le trajet d’une action : on appuie, AppState écrit dans Firestore, l’écoute renvoie le changement, l’écran se redessine. Les points lumineux suivent ce trajet.

À droite, le vrai code de main.dart. Quatre cas, quatre écrans : c’est tout le routage par rôle.

Le choix de Provider et d’un seul AppState est volontaire : l’application est petite, une couche de plus n’apporterait rien.
-->

---
part: experience
title: Le PV, prêt à signer
clicks: 1
---

<div class="pv">
<div>
  <div class="point in" style="--i: 1"><Ph name="check" /><div><h3>Un seul appui</h3><p>Depuis la séance ou depuis l’historique.</p></div></div>
  <div class="point in" style="--i: 2"><Ph name="users" /><div><h3>Toute la classe</h3><p>Statut, méthode et heure de pointage de chaque étudiant.</p></div></div>
  <div class="point in" style="--i: 3"><Ph name="scan" /><div><h3>Sans serveur</h3><p>Le PDF est créé sur le téléphone, même hors connexion.</p></div></div>
  <div class="point in" style="--i: 4"><Ph name="pencil" /><div><h3>Deux signatures</h3><p>L’enseignant et la scolarité, comme sur la feuille papier.</p></div></div>
</div>
<Report class="in" style="--i: 1" />
</div>

<!--
La vidéo montre l’export, puis le menu de partage d’iOS. Clic : la page qui sort du téléphone est le vrai document généré par l’application.

Le taux d’assiduité est calculé comme dans l’application : présents et excusés, divisés par les inscrits.

C’est la fin de la partie interface. Enchaîner sur la démonstration.
-->

---
layout: cover
part: experience
bare: true
class: demo
---

<div class="demo-body">
<p class="kicker in">On passe sur le téléphone</p>
<h1 class="in" style="--i: 1">Démonstration en direct</h1>
<div class="steps">
  <div class="in" style="--i: 2"><b>1</b><h2>Tableau de bord</h2><p>La séance en cours et l’assiduité en un coup d’œil.</p></div>
  <div class="in" style="--i: 3"><b>2</b><h2>Scan facial</h2><p>Une vidéo courte de la salle, analysée sur le téléphone.</p></div>
  <div class="in" style="--i: 4"><b>3</b><h2>Appel vocal</h2><p>Des noms, des « présent », transcrits sur le PC.</p></div>
  <div class="in" style="--i: 5"><b>4</b><h2>Validation</h2><p>Le professeur confirme, la classe se met à jour.</p></div>
</div>
<div class="notes in" style="--i: 6">
  <p><strong>Projection</strong> Le téléphone est affiché par USB, le service IA tourne sur le PC, port 8000.</p>
  <p><strong>Repli</strong> Le pointage manuel et le code QR restent disponibles si la voix ou le réseau échoue.</p>
</div>
</div>

<!--
Environ trois minutes.

Avant de commencer : téléphone et PC sur le même Wi-Fi, adresse du PC saisie dans Paramètres → Service IA, http://ADRESSE:8000/health ouvert une fois dans le navigateur du téléphone. L’adresse s’efface quand l’application redémarre.

Le premier appel vocal charge le modèle : faire un essai à vide avant la soutenance.

Une fois la démonstration finie, clic suivant : Walid explique où sont allées les données que l’on vient d’écrire.
-->

---
layout: opener
part: donnees
bare: true
line: Ce que l’écran affiche, ce que l’application retient, ce que la base conserve.
---

<Exploded />

<!--
Walid prend la parole, juste après la démonstration.

L’application vient d’écrire des présences. Voici où elles sont : sous l’écran, AppState garde une copie locale ; en dessous, Firestore conserve les données et prévient chaque téléphone quand elles changent.
-->

---
part: donnees
title: Six collections, un document par présence
clicks: 4
---

<Model />

<!--
Quatre clics.

1. users et classes : classeId est la référence qui ouvre l’accès aux profils des étudiants. Le nom de la classe est recopié à côté pour l’affichage.
2. attendance : l’identifiant est construit avec la séance et l’étudiant. Deux pointages du même étudiant écrivent le même document.
3. complaints et notifications : une réclamation porte les mêmes identifiants que la présence qu’elle conteste.
4. SQLite : les empreintes du visage sont la septième entité, volontairement séparée.
-->

---
part: donnees
title: Le CRUD, rôle par rôle
clicks: 3
---

<Crud />

<!--
Trois clics, un par rôle : administration, enseignant, étudiant.

Administration : comptes et classes. Supprimer un compte supprime aussi ses présences, ses réclamations et ses alertes.

Enseignant : ses séances et leurs présences. Une séance ne se supprime pas, elle se clôture : l’historique reste.

Étudiant : ses réclamations, ses alertes, et son consentement. Le retirer efface ses empreintes.

Les tirets sont des choix : on ne supprime ni une classe ni une séance depuis l’application.
-->

---
part: donnees
aside: true
title: Quatre opérations à l’écran
clicks: 3
---

<Tour flip :steps="[
  { tag: 'C', title: 'Créer une séance', text: 'Un titre, une classe, une salle, une durée. Chaque étudiant y est absent par défaut.', clip: 'crud-creer' },
  { tag: 'L', title: 'Lire l’historique', text: 'La recherche porte sur la copie locale, elle répond pendant la frappe.', clip: 'crud-lire' },
  { tag: 'M', title: 'Modifier un statut', text: 'Le nouveau statut remplace l’ancien, le taux de la séance suit.', clip: 'crud-modifier' },
  { tag: 'S', title: 'Supprimer un compte', text: 'Une confirmation, puis le profil et ses données partent ensemble.', clip: 'crud-supprimer' },
]" />

<!--
C : à la création, une présence « absent » est écrite pour chaque étudiant. Pointer revient à modifier ce document.
L : AppState garde les listes synchronisées, il n’y a pas de requête à chaque lettre.
M : la correction porte la date et la méthode « Manuel ».
S : le profil, les présences, les réclamations et les alertes sont supprimés dans le même lot. Le compte de connexion reste dans Firebase Auth, sans accès.
-->

---
part: donnees
title: Une réclamation, deux téléphones
clicks: 2
---

<Story />

<!--
Suivre la même réclamation des deux côtés.

1. L’étudiant envoie : un document complaints, statut pending.
2. Le badge du professeur passe à 1. Il accepte : un WriteBatch met à jour la réclamation, corrige la présence et crée l’alerte. Si une écriture échoue, aucune n’est appliquée.
3. Sur le téléphone de l’étudiant, « Absent » devient « Présent » et le taux remonte, sans rien toucher.

Les trois vidéos ont été enregistrées l’une après l’autre sur le même simulateur.
-->

---
layout: opener
part: ia
bare: true
line: Reconnaître un visage ou un nom, sans décider à la place du professeur.
---

<FaceCloud />

<!--
Mafuleti prend la parole.

Le dessin résume la partie : un visage est repéré par un cadre et cinq points, puis il devient 128 nombres. À partir de là, l’image ne sert plus.

Les 128 points du dessin sont une illustration, pas la sortie du modèle.
-->

---
part: ia
title: Traitement local, validation humaine
clicks: 3
---

<Flow />

<!--
Trois clics : le visage, la voix, la validation.

1. Visage : détection et encodage se font sur le téléphone avec OpenCV. Le PC compare les empreintes à celles de la classe et renvoie les étudiants proposés.
2. Voix : le son part vers le PC parce que la transcription est trop lourde pour le téléphone. Il reste en mémoire et n’est jamais écrit sur disque.
3. Validation : c’est le professeur qui écrit les présences, pas le modèle.

Le téléphone et le PC doivent être sur le même réseau.
-->

---
part: ia
title: Du visage à la proposition
clicks: 4
---

<FacePipeline />

<!--
Quatre clics, cinq étapes sur la même classe dessinée. La démonstration réelle a déjà eu lieu.

1. Android filme 30 secondes et l’application en garde 8 images. Sur iPhone, le professeur prend jusqu’à 8 photos.
2. YuNet donne un cadre et cinq repères. Un visage de moins de 24 pixels est ignoré, mieux vaut se rapprocher.
3. SFace transforme chaque visage en 128 nombres. Les deux modèles sont dans l’application.
4. Trois conditions : ressemblance d’au moins 0,363, une avance de 0,08 sur le deuxième candidat, et le même résultat dans deux images.
5. Un visage sans correspondance reste à pointer à la main. Seuls les étudiants qui ont donné leur accord sont comparés.
-->

---
part: ia
title: De la voix à la présence
clicks: 3
---

<VoicePipeline />

<!--
Trois clics.

1. Les silences sont retirés avant la transcription.
2. Le modèle reçoit la liste des noms de la classe, ce qui l’aide sur les noms marocains.
3. Exemple calculé avec notre algorithme : « salman el ouzi » donne 12 lettres, « Salmane Elouzi » 13. Une lettre d’écart, 0,92, au-dessus du seuil de 0,75.
4. Si deux étudiants sont à moins de 0,1 l’un de l’autre, le nom n’est attribué à personne : le professeur choisit.
-->

---
layout: opener
part: confiance
bare: true
line: Qui a accès à quoi, où vont les données, et ce qu’il reste à corriger.
---

<Rings />

<!--
Salmane prend la parole.

Quatre protections autour d’une présence : le consentement, le moindre privilège, les règles d’accès, la validation du professeur.
-->

---
part: confiance
title: Qui peut lire quoi
clicks: 3
---

<Access />

<!--
La collection users est la plus sensible. Trois clics, du moins de droits au plus.

0. Sans profil : 0. Un compte connecté ne suffit pas.
1. Étudiant : 1, le sien (en vert).
2. Enseignant : 45, lui-même et les 44 étudiants de ses deux classes. Le champ classeId relie l’étudiant à sa classe.
3. Administration : 83.

Le contrôle est double : la règle refuse côté base, et AppState n’ouvre qu’une écoute par classe. Si le professeur perd une classe, l’écoute se ferme et les profils quittent le téléphone.
-->

---
part: confiance
title: Ce que la base refuse
---

<Attempts />

<!--
Ces requêtes viennent de nos tests automatisés. La dernière est acceptée : c’est le seul champ qu’un étudiant peut changer.

65 tests Firebase : 56 sur les règles, avec l’émulateur Firestore, et 9 sur la migration. 29 tests Flutter vérifient que l’application ne charge rien de plus que ce que le rôle autorise.

La migration a remplacé le nom de la classe par une référence, classeId. Elle a été appliquée à la base réelle : 8 étudiants.
-->

---
part: confiance
title: Deux systèmes de droits
clicks: 3
---

<Gates />

<!--
Trois clics.

1. Application : trois rôles, enregistrés dans le profil et vérifiés par firestore.rules.
2. Projet Google Cloud : les membres de l’équipe et les scripts. Une clé de compte de service ne passe pas par les règles.
3. Chaque script a son compte : seed crée des comptes de connexion, migrate non.

La clé API de l’application est dans le dépôt, c’est normal : elle est publique et n’ouvre aucun droit. On la limite à notre application dans la console Google Cloud.
-->

---
part: confiance
title: Le cloud ne voit aucun visage
---

<div class="privacy">
<div>
<Lifetimes />
<p class="legal in" style="--i: 6"><strong>Loi 09-08</strong> : informer, demander l’accord, permettre le retrait. Un usage réel demande en plus l’<strong>autorisation de la CNDP</strong> (délibération n° 478-2013).</p>
</div>
<Phone class="in" style="--i: 2" clip="eleve-biometrie" :w="292" />
</div>

<!--
Deux mondes séparés. Le cloud garde les données de cours, dans la région de Madrid. La biométrie reste sur le réseau local.

À droite, l’étudiant retire puis redonne son accord. Sans accord, il est pointé à la main ou par code QR.

checkedByHuman vaut true dès que le professeur valide. Seul le statut « absent » écrit à l’ouverture de la séance vaut false.

Si le PC est éteint au moment du retrait, l’application prévient que l’empreinte n’a pas été effacée.

Si le jury interroge sur la CNDP : la délibération 478-2013 encadre la biométrie pour le contrôle d’accès. Elle exige une autorisation préalable, écarte par défaut les bases d’empreintes et l’identification, et exclut le suivi du temps de présence des employés. Notre version est un prototype pédagogique.
-->

---
part: confiance
title: Ce qui passe sur le réseau
clicks: 1
---

<Capture />

<!--
Le script écoute le port 8000 et garde tout en mémoire, sans rien écrire.

Visage : des identifiants, une position et 128 nombres par visage. Aucune image, aucun nom. Le service IA n’a aucun accès à Firebase.

Clic. Voix : le son et la liste des noms partent vers le PC, parce que les noms aident Whisper à les reconnaître. Ils ne sortent pas du réseau local et ne sont pas enregistrés. C’est une limite à dire nous-mêmes.
-->

---
part: confiance
title: Résultats
---

<div class="results">
  <p class="in" style="--i: 1"><b>3</b><span>espaces et quatre façons de pointer. L’application va de la connexion au procès-verbal.</span></p>
  <p class="in" style="--i: 2"><b><Count :to="301" /></b><span>tests automatisés passent, dont 65 sur la base et 29 sur les accès dans l’application.</span></p>
  <p class="in" style="--i: 3"><b>2</b><span>contrôles sur chaque profil : un enseignant ne lit que ses classes, dans la base comme dans l’application.</span></p>
  <p class="in" style="--i: 4"><b>0</b><span>photo, vidéo ou empreinte dans le cloud. La biométrie reste sur le PC de la salle.</span></p>
  <p class="in" style="--i: 5"><b>0</b><span>clé de compte de service dans Git, vérifié sur toutes les branches.</span></p>
  <p class="in" style="--i: 6"><b>1</b><span>professeur derrière chaque présence. L’IA propose, il valide.</span></p>
</div>

<!--
À lire directement à l’écran, une ligne à la fois.
-->

---
part: confiance
title: Perspectives
---

<div class="outlook">
<div class="card in" style="--i: 1">
<h2>Avant la mise en production</h2>
<ul>
  <li><Ph name="lock" /><p><strong>Chiffrer</strong> les échanges avec le PC en HTTPS, et la base d’empreintes.</p></li>
  <li><Ph name="shield" /><p><strong>Vérifier</strong> l’identité du professeur côté service IA. La clé actuelle est facultative.</p></li>
  <li><Ph name="eye" /><p><strong>Limiter</strong> chaque enseignant aux présences de ses séances. Aujourd’hui, il peut lire toutes les présences.</p></li>
  <li><Ph name="trash" /><p><strong>Retirer</strong> deux anciennes routes du service IA qui acceptent encore des images.</p></li>
  <li><Ph name="seal" /><p><strong>Demander</strong> l’autorisation de la CNDP.</p></li>
</ul>
</div>
<div class="then">
<h2 class="in" style="--i: 2">Ensuite</h2>
<ul>
  <li class="in" style="--i: 3"><Ph name="phone" /><p><strong>Se passer du PC</strong> : comparer et transcrire sur le téléphone, même hors ligne.</p></li>
  <li class="in" style="--i: 4"><Ph name="qr" /><p><strong>Lire le code QR</strong> avec l’appareil photo de l’étudiant. Le scan est encore simulé.</p></li>
  <li class="in" style="--i: 5"><Ph name="trend" /><p><strong>Suivre l’assiduité</strong> par classe, avec des alertes pour l’administration.</p></li>
  <li class="in" style="--i: 6"><Ph name="buildings" /><p><strong>Ouvrir à d’autres filières</strong>, après des essais avec de vrais utilisateurs et un travail sur l’accessibilité.</p></li>
</ul>
</div>
</div>

<!--
À lire directement à l’écran : la colonne de gauche, puis celle de droite.

Les cinq points de gauche viennent de l’audit. Les dire avant que le jury les trouve.
-->

---
layout: cover
part: confiance
bare: true
---

<div class="thanks">
<div>
<h1 class="in">Merci.</h1>
<p class="in" style="--i: 1">Questions et échanges</p>
</div>
<div class="logos in" style="--i: 2"><img src="/logos/uca.png" alt="Université Cadi Ayyad"><img src="/logos/fst.png" alt="FST Marrakech"><img src="/logos/irisi.png" alt="Filière IRISI"></div>
</div>

<div class="family">
  <div class="in" style="--i: 3"><p>Rayane Jaouhari</p><Phone shot="prof_home" :w="196" /></div>
  <div class="in" style="--i: 4"><p>Mohamed Aniss Hach</p><Phone shot="admin_home" :w="196" /></div>
  <div class="in" style="--i: 5"><p>Walid Idrissi Labkhati</p><Phone shot="historique" :w="196" /></div>
  <div class="in" style="--i: 6"><p>Mafuleti Luwi</p><Phone shot="scan" :w="196" /></div>
  <div class="in" style="--i: 7"><p>Salmane Elouzi</p><Phone shot="dark_eleve" :w="196" /></div>
</div>

<!--
Tout le groupe revient devant l’écran. Chacun répond sur sa partie.
-->
