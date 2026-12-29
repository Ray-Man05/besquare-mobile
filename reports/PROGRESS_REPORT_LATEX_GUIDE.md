# Guide du rapport d'état d'avancement (LaTeX) — quoi capturer, comment l'assembler

**Destinataire principal :** l'agent IA de Walid et toute personne qui produit le rapport.
**Objectif :** produire `reports/progress/rapport_avancement.tex` (et son PDF) avec des preuves vérifiables :
captures d'écran de l'application, captures de terminal des tests, captures de la console Firebase.

> Règle d'or : **une affirmation du rapport = une preuve** (figure ou capture de test) ou la mention « à faire ».
> Ne jamais écrire « fonctionne » sans une sortie exécutée. Utiliser les trois statuts : vérifié / en cours / à faire.

## 1. Où ranger les fichiers

```
reports/
  progress/
    rapport_avancement.tex          # squelette §6
    assets/screenshots/             # captures de l'app et de la console (PNG)
    assets/test-results/            # captures de terminal (PNG) + journaux bruts (.log)
  04-firebase-integration/assets/screenshots/    # captures de la console Firebase (optionnel, copie)
  05-testing-validation/assets/test-results/     # journaux bruts des tests (optionnel, copie)
```

Nommage : `<ID>-<slug>.png` (ex. `S03-teacher-roster-cl1.png`, `T03-rules-54.png`). Les identifiants ci-dessous
sont repris dans le LaTeX (`\evidence{fichier}{légende}{identifiant}`). Journaux bruts : `<ID>-<slug>-AAAAMMJJ.log`.

## 2. Règles de confidentialité des captures (obligatoires)

| À masquer ou éviter | Pourquoi |
|---|---|
| clé API, jetons, contenu d'un fichier de clé de compte de service | secrets |
| adresses e-mail de personnes réelles (floutage) ; les comptes `@example.ma` de démonstration sont acceptables | données personnelles |
| visages réels, photos d'étudiants | données biométriques : utiliser volontaires consentants ou images synthétiques |
| identifiants de projet réel dans les URLs si le dépôt est public | limiter l'exposition |
| mots de passe, y compris `DEMO_PASSWORD` | secrets |

Si un doute existe : ne pas capturer, ou flouter. Ne jamais committer une capture non relue.

## 3. Captures de terminal à produire (tests)

Format : une capture lisible de la **commande et de la ligne de synthèse**, plus le journal brut :

```bash
mkdir -p reports/progress/assets/test-results
cd firebase && npm test 2>&1 | tee ../reports/progress/assets/test-results/T03-rules-$(date +%Y%m%d).log
```

| ID | Commande | À montrer sur la capture | Attendu actuel |
|---|---|---|---|
| T01 | `git log --oneline --decorate --graph -12 --all` | branches `upstream/firebase-integration`, `review/…`, `fix/…` | commits `bb1b9c8`, `84a7c75`, `0c76dd9`, `c0c6b9a`, `281314d` |
| T02 | `cd firebase && npm run test:migration` | `ℹ tests 9`, `ℹ pass 9`, `ℹ fail 0` | 9/9 |
| T03 | `cd firebase && npm run test:rules` | titre de chaque suite et `ℹ tests 54 … pass 54 … fail 0` | 54/54 |
| T04 | `cd mobile/app && flutter test` | `All tests passed!` avec le compteur `+65` | 65/65 |
| T05 | `cd mobile/app && flutter analyze` | dernière ligne `17 issues found` (infos seulement) | 0 erreur |
| T06 | `dart format --output=none --set-exit-if-changed lib test` | liste des fichiers « Changed » éventuels | 3 fichiers hérités non formatés |
| T07 | `cd firebase && npm run test:rules` (début de sortie) | `Firestore Emulator was started`, projet `demo-` | émulateur démarré |
| T08 | `npx firebase deploy --only firestore:rules --project <dev>` | `Deploy complete!` — **projet de dev uniquement** | à faire |
| T09 | `node firebase/seed.mjs <cle-dev>` | comptes et collections créés (sans mot de passe) | à faire |
| T10 | `node firebase/migrate-classe-id.mjs <cle>` (simulation) | bilan par catégorie, « Simulation : rien n'a été écrit » | à faire |
| T11 | `cd mobile/app && flutter build apk --release` | `Built build/app/outputs/…apk` | à faire (voir permission `INTERNET`) |
| T12 | `cd mobile/app && flutter build ios --no-codesign` (Mac) | `Built … Runner.app` | à faire |

Les avertissements `EBADENGINE`, `deprecated` ou `PERMISSION_DENIED` (refus voulus des tests) ne sont pas des échecs :
cadrer la capture sur les lignes de synthèse et expliquer en légende.

## 4. Captures d'écran de l'application (projet Firebase de **développement**, comptes du seed)

Prendre chaque capture sur un appareil ou émulateur, avec l'heure et le nom d'appareil visibles si possible.

| ID | Compte | Écran / action | Ce qui doit être visible |
|---|---|---|---|
| S01 | `admin@example.ma` | connexion puis tableau de bord admin | utilisateurs et classes |
| S02 | `prof@example.ma` | tableau de bord enseignant | classes L3 Informatique et L3 Mathématiques |
| S03 | `prof@example.ma` | liste des étudiants | 8 étudiants |
| S04 | `benbrahim@example.ma` | liste des étudiants | **3** étudiants (L3 Math seulement) |
| S05 | `salmane@example.ma` | accueil étudiant | son historique, ses notifications |
| S06 | `salmane@example.ma` | détail de séance | absence du nom de l'enseignant (limite connue) |
| S07 | `admin@example.ma` | transfert d'un étudiant (L3 Info → L3 Math) | avant / après |
| S08 | `benbrahim@example.ma` | liste après le transfert | l'étudiant transféré apparaît |
| S09 | `admin@example.ma` | retrait d'un enseignant d'une classe | classe mise à jour |
| S10 | `prof@example.ma` | liste après le retrait | étudiants de la classe disparus, sans écran de chargement |
| S11 | `prof@example.ma` | création d'une séance, pointage manuel | présences enregistrées |
| S12 | `prof@example.ma` | feuille « Scan facial » | **mention de simulation** tant que le service IA n'existe pas |
| S13 | `salmane@example.ma` | dialogue de réclamation | texte et envoi |
| S14 | `prof@example.ma` | décision sur la réclamation | acceptée / rejetée |
| S15 | `salmane@example.ma` | consentement biométrique | interrupteur activé |
| S16 | tout | version iOS (iPhone ou simulateur) | écran de connexion et tableau de bord |

Une capture « avant / après » par scénario S07–S10 est préférable à deux captures isolées.

## 5. Captures de la console Firebase (projet de **développement**)

| ID | Page | Ce qui doit être visible | À masquer |
|---|---|---|---|
| F01 | Authentication → Utilisateurs | les 4 comptes de démonstration | adresses réelles éventuelles |
| F02 | Firestore → `users/<uid>` d'un étudiant | `classeId`, `groupe`, `role` | — |
| F03 | Firestore → `classes/cl1` | `profIds`, `studentIds` | — |
| F04 | Firestore → onglet Règles | date de publication, premières lignes `users` | — |
| F05 | IAM et administration → IAM | rôles minimaux de `docs/SETUP_ET_IAM.md` §5 | e-mails des membres |
| F06 | IAM → Comptes de service | `besquare-seed`, `besquare-migrate` | **aucune clé** |
| F07 | Paramètres du projet → Vos applications | applications Android et iOS | clés |

## 6. Squelette LaTeX

Compilation : `pdflatex rapport_avancement.tex` (deux passes). Le squelette a été compilé sans erreur avec
`pdflatex` (4 pages, références résolues) en remplaçant `[french]{babel}` par `[english]{babel}`, faute de
`babel-french` dans l'environnement de test ; **l'option `french` n'a pas été testée**. Les images absentes sont remplacées
par un cadre « Capture à fournir » : le document compile même sans captures.

```latex
% Rapport d'état d'avancement — Mobile MiniP / BeSquare
% Compilation : pdflatex rapport_avancement.tex (deux passes)
% Les images absentes sont remplacées par un cadre « capture à fournir » : le document compile toujours.
\documentclass[11pt,a4paper]{article}
\usepackage[utf8]{inputenc}
\usepackage[T1]{fontenc}
\usepackage[french]{babel}
\usepackage[margin=2.5cm]{geometry}
\usepackage{graphicx,booktabs,longtable,xcolor,fancyhdr,listings,hyperref,float}
\hypersetup{colorlinks=true,linkcolor=black,urlcolor=blue}
\graphicspath{{assets/screenshots/}{assets/test-results/}}
\definecolor{navy}{HTML}{002952}
\definecolor{gold}{HTML}{B89D5C}
\pagestyle{fancy}\fancyhf{}
\lhead{Mobile MiniP --- état d'avancement}\rhead{\thepage}
\lstset{basicstyle=\ttfamily\footnotesize,breaklines=true,frame=single,columns=fullflexible}

% \evidence{fichier}{légende}{identifiant de capture}
\newcommand{\evidence}[3]{%
  \begin{figure}[H]\centering
  \IfFileExists{#1}{\includegraphics[width=.8\linewidth]{#1}}%
  {\fbox{\parbox{.75\linewidth}{\centering\vspace{1.5cm}\textbf{Capture à fournir} : #3\vspace{1.5cm}}}}
  \caption{#2}\end{figure}}
% \status{vérifié|en cours|à faire}
\newcommand{\ok}{\textcolor{green!50!black}{\textbf{vérifié}}}
\newcommand{\wip}{\textcolor{orange}{\textbf{en cours}}}
\newcommand{\todo}{\textcolor{red}{\textbf{à faire}}}

\begin{document}
\begin{titlepage}\centering
{\color{navy}\Huge\bfseries Mobile MiniP / BeSquare\par}\vspace{0.5cm}
{\Large Rapport d'état d'avancement --- intégration Firebase\par}\vspace{1cm}
Faculté des Sciences et Techniques de Marrakech\par Année universitaire 2026--2027\par\vspace{1cm}
Date de l'état : \textbf{JJ/MM/2026}\par
Équipe : ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti
\end{titlepage}
\tableofcontents\newpage

\section{Résumé}
% 5 à 8 lignes : où en est le projet par rapport aux jalons (14/12, 21/12, 28/12).

\section{Architecture retenue}
Flutter + Provider + \texttt{AppState} + \texttt{ChangeNotifier} ; Firebase Authentication et Cloud Firestore ;
service IA FastAPI (reconnaissance faciale, voix) : \todo.
\evidence{architecture.png}{Architecture du système}{S20 -- schéma d'architecture}

\section{Avancement par composant}
\begin{longtable}{p{4.2cm}p{2.3cm}p{7cm}}
\toprule Composant & Statut & Preuve (figure / test)\\ \midrule\endhead
Authentification Firebase & \wip & Fig.~\ref{fig:login}, T04\\
Modèles Firestore & \ok & T04\\
Règles de sécurité (profils) & \ok & T03\\
Migration \texttt{groupe}$\to$\texttt{classeId} & \wip & T02, T10\\
Écrans Flutter & \wip & Fig.~\ref{fig:teacher}\\
Service IA FastAPI & \todo & ---\\
iOS & \todo & T12\\
\bottomrule\end{longtable}

\section{Démonstration de l'application}
\evidence{S01-login-admin.png}{Connexion administrateur}{S01}\label{fig:login}
\evidence{S02-teacher-dashboard.png}{Tableau de bord enseignant}{S02}\label{fig:teacher}

\section{Tests et validation}
\subsection{Tests automatisés}
\begin{table}[H]\centering\begin{tabular}{llrl}\toprule
Suite & Outil & Résultat & Preuve\\ \midrule
Migration & \texttt{node --test} & 9/9 & T02\\
Règles Firestore & émulateur officiel & 54/54 & T03\\
Flutter & \texttt{flutter test} & 65/65 & T04\\
Analyse & \texttt{flutter analyze} & 0 erreur & T05\\
\bottomrule\end{tabular}\caption{Résultats exécutés (à mettre à jour à chaque exécution)}\end{table}
\evidence{T03-rules-54.png}{Tests des règles sur l'émulateur Firestore}{T03}

\section{Sécurité}
% Politique d'accès aux profils, limites connues (présences et réclamations lisibles par tout enseignant).

\section{Problèmes ouverts et risques}
% Reprendre la table de reports/04-firebase-integration/FIREBASE_REPORT.md.

\section{Prochaines étapes}
\begin{enumerate}
\item Projet Firebase de développement et scénarios manuels.
\item Intégration iOS.
\item Service IA et validation humaine.
\end{enumerate}

\appendix
\section{Commandes exécutées}
\begin{lstlisting}
cd firebase && npm test
cd mobile/app && flutter test && flutter analyze
\end{lstlisting}
\end{document}
```

## 7. Ordre de rédaction conseillé

1. Remplir le tableau « Avancement par composant » avec les trois statuts, sans promettre.
2. Insérer les captures T01–T07 (tests), puis S01–S15, puis F01–F07.
3. Dans « Problèmes ouverts », reprendre `reports/04-firebase-integration/FIREBASE_REPORT.md` §7.
4. Dans « Sécurité », reprendre `docs/firebase-profile-access-report.md` §1 et §6.
5. Relire : chaque figure a une légende qui dit **ce qu'elle prouve**, chaque chiffre a une commande.

## 8. Contrôle final avant remise

- [ ] Aucune clé, aucun mot de passe, aucun visage réel, aucune adresse réelle visible.
- [ ] Chaque résultat chiffré est daté et correspond à une capture T0x.
- [ ] Les éléments non faits sont marqués « à faire ».
- [ ] Le PDF compile sur une machine propre (`babel-french` installé).
