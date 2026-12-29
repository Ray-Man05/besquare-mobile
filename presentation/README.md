# BeSquare, diaporama de soutenance

Présentation Slidev du projet, en 33 diapositives.

## Lancer

```bash
cd presentation
npm install      # une seule fois
npm run dev
```

Le diaporama s'ouvre sur <http://localhost:3030>. La flèche droite ou la barre d'espace fait avancer
d'une étape : beaucoup de diapositives en ont plusieurs, une par vidéo ou par point à commenter.

- **Notes des orateurs** : ouvrir <http://localhost:3030/presenter> sur l'écran du PC et le diaporama sur le
  projecteur. Les deux fenêtres avancent ensemble.
- **Aller à une diapositive** : `g`, puis son numéro. **Vue d'ensemble** : `o`. **Plein écran** : `f`.
- **Copie de secours** : `npm run export` crée `BeSquare-Presentation.pdf`, sans les vidéos.

Tout est local (polices, images, vidéos) : aucune connexion n'est nécessaire une fois `npm install` fait.

## Qui parle quand

| Partie | Orateur | Diapositives |
|---|---|---|
| Vision : le problème, la réponse | Rayane | 1 à 5 |
| Expérience : interfaces, frontend | Aniss | 6 à 14 |
| Démonstration en direct | à décider | 15 |
| Données : modèle, CRUD | Walid | 16 à 20 |
| Intelligence : visage, voix | Mafuleti | 21 à 24 |
| Confiance : droits, données, audit, résultats, perspectives | Salmane | 25 à 33 |

Pour raccourcir, ajouter `hide: true` dans l'en-tête d'une diapositive. Les numéros 12 (charte graphique) et
14 (procès-verbal PDF) peuvent partir sans casser le fil.

## Captures

Les écrans viennent de l'application, filmée sur le simulateur iPhone 17 Pro avec une classe de
démonstration gardée en mémoire. Rien n'a été écrit dans la base BeSquare. Les images sont dans
`public/screens`, les vidéos dans `public/clips`.

## Modifier

- `slides.md` : les textes, l'ordre et les notes.
- `components/` : le téléphone (`Phone.vue`) et les schémas animés.
- `style.css` : les couleurs et les polices, reprises de l'application.
