# Scènes

Une fiche par scène : `docs/scenes/<id>.md` (par exemple `P1-1.md`), écrite par la planification ou par la tâche de
recherche correspondante, à partir de `docs/scenario.md` et de `docs/decisions.md`.

## Index

| Id | Phase et jours | Scène | Lieu | Personnages | Mécanique principale | Fiche |
| --- | --- | --- | --- | --- | --- | --- |
| P0 | Prologue | La lettre | couvent Sant'Apollinare | Caterina, frère Lorenzo | lire, cacher la lettre (didacticiel) | à écrire (T2) |
| P1-1 | 1, jours 1 à 7 | Les archives la nuit | palais apostolique, archives | père Giacomo | infiltration de nuit, indices | à écrire (T2) |
| P1-2 | 1 | Les jardins | jardins du Vatican, grotte | Marco | dialogue, confiance par les cadeaux | à écrire (T2) |
| P1-3 | 1, nuit du jour 7 | Première entrée | Passetto et dépôt d'armes | — | exploration, découverte du vol | à écrire (T2) |
| P2-1 | 2, jours 8 à 16 | Le cardinal Barberini | palais Barberini (selon D1) | Francesco Barberini | choix A, B ou C ; faction | |
| P2-2 | 2 | Le Ghetto | Ghetto | Benedetta, Davide | déchiffrage, cristal-clé | |
| P2-3 | 2 | L'Espagnol | palais de l'ambassadeur d'Espagne | Montoya | choix A, B ou C ; faction | |
| P3-1 | 3, jours 17 à 25 | Le pape | appartements pontificaux | Urbain VIII, gardes suisses | révélations, document à trois scénarios | |
| P3-2 | 3 | Wilhelm | Castel Sant'Angelo | Wilhelm | alliance acceptée ou refusée | |
| P3-3 | 3 | Le poison | couvent franciscain (à choisir) | abbé Giordano | preuve, antidote | |
| P4-1 | 4, jours 26 à 35 | La mort du pape | Rome en deuil, palais apostolique | cardinaux | Rome fermée, messagers | |
| P4-2 | 4 | La crypte | grottes vaticanes | Montoya, Millini | écoute cachée, poursuite par l'assassin | |
| P4-3 | 4 | Le contre-complot | palais Barberini | Barberini, Ludovisi | écoute cachée | |
| P5-1 | 5, jours 36 à 40 | La crue | Passetto inondé, rives du Tibre | Marco | crise chronométrée | |
| P5-2 | 5 | Alessio et le document | Vatican, conclave | Alessio | choix majeurs 2 et 3 | |
| P5-3 | 5 | Le Ghetto en danger | Ghetto, Passetto | Benedetta, Davide | évasion, choix majeur 4 | |
| F | 6, jours 41 à 50 | Les fins | Saint-Pierre, Rome | tous | quatre fins selon choix et factions | |

## Personnages nommés

caterina (la religieuse existante), lorenzo, giacomo, marco (dérivé du charpentier), francesco_barberini, benedetta,
davide, montoya, urbano (alité : pose couchée absente d'AssetFurnace), wilhelm, giordano, alessio, ludovisi,
millini (ou leurs remplaçants selon D1) ; figurants : cardinale, guardia_svizzera, sicario, sbirro.

## Modèle de fiche

```markdown
# <Id> — <titre>

- Phase, jour et heure :
- Statut historique (D1) : quels éléments sont `documented`, `inferred`, `typology`, `fiction`

## Lieu
État du lieu à cette date, ce qui existe déjà dans le jeu, ce qui manque. Sources (identifiants de city.json).

## Personnages
Rôle, costume d'époque, id du personnage (roster), animations nécessaires.

## Déroulé jouable
Étapes de mission (types : aller, parler, choisir, écouter, ramasser…), conditions de réussite et d'échec.

## Dialogues et choix
Répliques principales, choix, conséquences (drapeaux, factions, objets, secrets du journal).

## Besoins
- Lieu : …
- Personnage : …
- Système : …
- Recherche : …

## Questions ouvertes
```
