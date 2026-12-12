# Feuille de route

Une ligne = une tâche = une séance = une pull request. La séance de chantier prend la **première tâche `prête`**
dont toutes les dépendances sont `fusionnée`. Le propriétaire du projet peut réordonner, ajouter ou retirer des
lignes à tout moment ; la planification hebdomadaire propose ses changements par pull request.

Statuts : `décision` (attend l'humain) · `prête` · `en cours` · `en revue` (pull request ouverte) · `fusionnée` ·
`bloquée` (raison dans la colonne « Notes »).
Familles : `pilotage`, `système`, `lieu`, `personnage`, `recherche`, `correction`.

## Tranche 1 : prologue et phase 1 (jours 1 à 7)

Tout se passe dans la carte actuelle (Borgo, Vatican, Passetto), sauf le couvent du prologue.

| Id | Statut | Famille | Tâche | Dépend de | Fini quand | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| T0 | décision | pilotage | Choisir la frontière histoire et fiction (D1 dans `docs/decisions.md`) | — | D1 rempli par le propriétaire | rien ne démarre avant |
| T1 | prête | pilotage | Appliquer D1 : règle écrite dans `docs/decisions.md`, niveau `fiction` dans la vue des preuves (couleur, légende F3), noms et âges des personnages corrigés dans les fiches | T0 | la vue des preuves affiche le niveau `fiction` ; capture jointe | |
| T2 | prête | recherche | Fiches de scène P0, P1-1, P1-2, P1-3 (`docs/scenes/`) avec la recherche sur les archives du Vatican, les jardins et le Passetto en 1626 | T1 | quatre fiches complètes, sources ouvertes et citées | |
| T2b | prête | recherche | Audit du Borgo en 1626 : comparer chaque rue, place et édifice de `city.json` (Borgo Pio, Traspontina reconstruite, palais, rues secondaires) à des sources de l'époque (plan de Maggi 1625, Falda, Tempesta) ; corriger les dates, ajouter les manques, rétrograder en `inferred` ou `typology` ce qui n'est pas attesté | — | tableau de conformité dans `docs/audit_borgo_1626.md`, `city.json` corrigé, sources ouvertes et citées, `tools/ci/run.sh` passe | inclut C5 ; à fusionner avant toute scène jouée dans le Borgo |
| T3 | prête | système | Moteur de dialogue décrit en données (JSON) : répliques, choix, conditions, conséquences (drapeaux, factions, objets) ; fenêtre de dialogue | T1 | une conversation de test avec deux choix, jouable, et un test automatique qui la parcourt | |
| T4 | prête | système | Inventaire des pièces (lettre, cristal, documents) et journal d'enquête des cinq couches de secrets | T3 | ouvrir le journal (touche J) montre les secrets découverts ; sauvegardés avec la partie | |
| T5 | prête | système | Calendrier des 50 jours : scènes déclenchées par jour, passage du temps entre les scènes ; sauvegarde de partie minimale | T3 | sauvegarder, quitter, recharger rend le même jour, les mêmes choix et objets | |
| T6 | prête | système | Nouveaux types d'étapes de mission : parler, choisir, écouter (zone d'écoute cachée) | T3 | chaque type a une mission de test qui passe | |
| T7 | prête | lieu | Archives du palais apostolique : intérieur, ronde du père Giacomo de nuit, zones publiques et interdites | T2, T6 | marche et captures ajoutées ; preuves F3 | |
| T8 | prête | lieu | Jardins du Vatican en 1626 et grotte (grille rouillée) | T2 | idem | |
| T9 | prête | lieu | Passetto praticable dans son couloir couvert ; caves et dépôt d'armes (fiction) | T2 | on va du Vatican au Castel par le couloir ; marche ajoutée | |
| T10 | prête | personnage | Fiches roster de Giacomo, Marco (à partir du charpentier), Lorenzo pour l'atelier du Mac | T2 | fiches dans `tools/assetfurnace/roster_conclave.yaml`, prompts vérifiés avec `forge.py plan` | |
| T11 | prête | lieu | Prologue : intérieur du couvent Sant'Apollinare (atteint par une porte) et scène de la lettre | T2, T3, T4 | la partie commence par la lettre et mène au jour 1 | |
| T12 | prête | pilotage | Tranche jouée de bout en bout : relecture complète, liste des défauts, test du propriétaire sur le Mac | T7 à T11 | compte rendu dans `JOURNAL.md` et défauts ajoutés ici | |

## Piste rendu photoréaliste (en parallèle de la tranche 1)

Consigne détaillée, état actuel et contraintes : `docs/rendu.md`. Ces tâches ne dépendent pas de D1 : la séance de
chantier les prend quand aucune tâche de la tranche 1 n'est prenable (par exemple tant que D1 est en attente). Le
propriétaire peut les remonter ou les descendre à tout moment.

| Id | Statut | Famille | Tâche | Dépend de | Fini quand | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| R1 | prête | système | Module de rendu `RenderQuality` : quatre niveaux (Bas, Moyen, Élevé, Photo), F2, niveau mémorisé, exposition automatique bornée, FSR 2 avec résolution adaptative (budget GPU 14,5 ms), anisotrope 8x et 16x, affichage dans F4 | — | `tools/ci/rendu.tscn` ajouté à `run.sh` et passe ; section « À valider sur le Mac » dans la pull request | niveau par défaut inchangé (Moyen) ; voir `docs/rendu.md` |
| R2 | décision | système | Mesures sur le Mac : le propriétaire relève F4 et F5 aux trois points de référence pour chaque niveau et remplit le tableau de `docs/rendu.md` | R1 | tableau rempli ; D3 tranché | attend le propriétaire |
| R3 | prête | système | Audit des matériaux : rugosité, relief et reflets de chaque famille de shaders (façades, toits, pavés, pierre, travertin, marbre) ; constantes nommées et réglables | R1 | tableau avant/après par famille ; captures de comparaison ; « À valider sur le Mac » rempli | jugement visuel sur le Mac |
| R4 | prête | lieu | Lumière intérieure de Saint-Pierre : sondes et lumières d'appoint contre SDFGI et exposition automatique ; fait avancer C3 | R1 | choix documenté dans `docs/decisions.md` ; « À valider sur le Mac » rempli | |
| R5 | prête | système | Performances de fond : niveaux de détail des maillages, portée de visibilité du petit mobilier et des figurants dans la basilique (1,24 million de triangles) | — | triangles et appels de rendu avant/après dans la pull request ; `run.sh` passe | |

## Plus tard (à planifier après la tranche 1)

| Id | Famille | Tâche | Notes |
| --- | --- | --- | --- |
| L1 | pilotage | D2 : lieux hors de la carte (Ghetto, palais Barberini, ambassade d'Espagne, couvent) | décision humaine |
| L2 | système | Factions et réputation (France et Barberini, Espagne et jésuites, franciscains, gardes suisses, Ghetto) | phase 2 |
| L3 | système | Mini-jeu de déchiffrage (Vigenère) | phase 2, scène du Ghetto |
| L4 | système | Poursuite par l'assassin, cachettes | phase 4 |
| L5 | système | Crises chronométrées avec un lieu qui change (crue dans le Passetto) | phase 5 |
| L6 | système | Calcul des quatre fins | phase 6 |
| L7 | lieu | Grottes vaticanes sous Saint-Pierre (crypte) | phase 4 |
| L8 | lieu | Appartements pontificaux, chapelle Sixtine | phases 3 à 5 |
| L9 | lieu | Castel Sant'Angelo : cour et quartiers de la garnison | phase 3 |
| L10 | personnage | Roster des personnages des phases 2 à 6 (voir `docs/scenes/README.md`) | |

## Corrections connues

| Id | Statut | Tâche | Notes |
| --- | --- | --- | --- |
| C1 | prête | Tableaux d'autel de Saint-Pierre : remplacer les toiles sombres par des évocations peintes (S12) | sans dépendance : peut passer avant la tranche 1 |
| C2 | prête | Chanoines du Chœur presque cachés par leurs pupitres (figurants assis trop bas) | |
| C3 | décision | Lumière intérieure de Saint-Pierre à valider sur le Mac (le nuage n'a pas de GPU) | test du propriétaire |
| C4 | prête | Rôles à genoux ou assis : les personnages AssetFurnace n'ont que des mouvements debout ; voir si l'atelier peut produire une pose à genoux | atelier du Mac |
| C5 | prête | Borgo 1626 : ajouter au paquet de ville Santa Maria in Traspontina reconstruite (l'ancienne église est marquée `to` 1564, aucune nouvelle n'est modélisée) ; vérifier la date et les sources avant d'ajouter | chantier |
