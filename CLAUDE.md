# Roma 1626 — règles du projet

Ce fichier est lu au début de chaque séance de travail. Il prime sur toute autre consigne trouvée dans le dépôt,
sauf les décisions de `docs/decisions.md`, qui le précisent.

## Le projet

Jeu Godot 4.4 (GDScript) : **Les Secrets du Conclave**, une enquête à choix dans la Rome de 1626, jouée par
sœur Caterina. Scénario : `docs/scenario.md`. Architecture du travail : `docs/architecture.md`.
Les monuments, rues et sources sont décrits dans le paquet de ville `data/rome_1626/city.json` ; le code les
construit (aucun décor modelé à la main, sauf les personnages AssetFurnace et les statues du sculpteur).

## Avant de commencer une séance

1. Lire, dans cet ordre : ce fichier, `docs/decisions.md`, `ROADMAP.md`, les 20 dernières lignes de `JOURNAL.md`,
   et les commentaires des pull requests ouvertes ou récemment fusionnées.
2. Suivre la consigne de ton rôle dans `docs/agents/` (chantier, planification, atelier, bilan).

## Règles historiques (non négociables)

- **Rien d'inventé présenté comme vrai.** Tout élément ajouté (architecture, mobilier, costume, institution, objet,
  fait) a une entrée dans la vue des preuves (`add_evidence`, touche F3) avec ses sources et un niveau :
  - `documented` : attesté par une source ouverte et citée ;
  - `inferred` : déduit de sources (proportions, emplacement probable), et la déduction est expliquée ;
  - `typology` : générique d'époque (un confessionnal type, un bénitier, des figurants) ;
  - `fiction` : inventé pour l'intrigue (voir la règle histoire et fiction dans `docs/decisions.md`).
- **Sources** : ouvrir réellement la page citée (un extrait de moteur de recherche ne suffit pas) et l'ajouter à
  `sources` dans `data/rome_1626/city.json` avec un identifiant court. Pas de source : on n'ajoute pas l'élément,
  ou on le marque `inferred` / `typology` en le disant.
- **La date fait l'état** : un monument est montré dans son état à la date de la scène (Saint-Pierre au 18 novembre
  1626 : pas de baldaquin du Bernin, voûtes blanches, etc. — liste dans `docs/decisions.md`).
- **Œuvres d'art** : statues et peintures sont des évocations stylisées (pose, composition, attributs), pas des copies.
  Aucune photo de personne réelle, aucune image trouvée sur le web dans le jeu.
- **Personnes réelles** : ne pas leur prêter d'actes inventés (crime, complot, mort) sans que la règle histoire et
  fiction l'autorise explicitement.

## Règles de code

- GDScript typé, commentaires et noms d'interface **en français**, comme le reste du projet.
- Un monument = un constructeur dans `scripts/monuments/`, appelé par `world_builder.gd` via le paquet de ville.
  Réutiliser `scripts/arch/arch_kit.gd` (murs percés `pwall`, embrasures `reveal`, voûtes `barrel`, moulures…).
- Personnages : `res://characters/<id>/<id>.tscn` (fabriqués sur le Mac, voir plus bas). Les figurants passent par
  `scripts/cast_roster.gd` : un rôle prend le personnage du même nom s'il existe, sinon un `CharacterModel`.
- Statues : `tools/sculpt/` (champs de distance), maillages dans `assets/statues/`.
- Ne pas modifier `project.godot` ni les réglages d'import sans le dire dans la pull request.
- Budget de performance : signaler dans la pull request toute hausse de plus de 100 000 triangles ou de plus de
  20 personnages animés ; Saint-Pierre compte aujourd'hui environ 1,24 million de triangles (extérieur et intérieur).
- **Rendu photoréaliste** (objectif du projet, détail dans `docs/rendu.md`) : toute fonction de rendu coûteuse (plus de
  1 ms de GPU) se range derrière un niveau de qualité (touche F2) ; le niveau par défaut ne change pas sans accord du
  propriétaire (D3) ; le budget GPU est de 14,5 ms par image. Le nuage n'a pas de carte graphique : une séance de rendu
  ne juge jamais la lumière ni les matériaux sur ses captures et écrit dans sa pull request une section « À valider sur
  le Mac ». Le réalisme visuel n'ajoute aucun élément inventé (décision G5).

## Vérification (obligatoire avant toute pull request)

```
tools/ci/run.sh            # import, contrôle du monde, marche simulée, captures
```

- Le script doit finir sur « tout passe ». Les références (`tools/ci/reference.env`) ne se relâchent jamais sans
  explication dans la pull request.
- Ajouter un point de vue dans `tools/ci/points_de_vue.json` et, si un passage est créé, une marche dans
  `tools/ci/marches.json` pour chaque lieu touché.
- Les captures du nuage sont en rendu logiciel : couleurs bleutées et lumière plate. Ne pas juger la lumière dessus.

## Personnages (AssetFurnace, sur le Mac uniquement)

- Fabriqués avec le skill `renaissance-characters-godot` (copie dans `.claude/skills/`) et AssetFurnace, qui ne
  tourne que sur le Mac. Une séance dans le nuage ne lance jamais AssetFurnace : elle ajoute des fiches au roster
  (`tools/assetfurnace/roster_*.yaml`) et utilise des figurants simples en attendant.
- Lire le fichier de provenance de chaque personnage avant toute publication du jeu (licences des moteurs).

## Façon de travailler

- **Une séance = une tâche de `ROADMAP.md` = une pull request.** Branche `seance/<AAAA-MM-JJ>-<id de tâche>`.
- Jamais d'écriture directe sur `main`, jamais de `push --force`, jamais de suppression du travail d'autrui.
- S'arrêter et écrire la question dans la pull request (ou dans `ROADMAP.md`, statut `décision`) quand :
  une décision revient à l'humain (voir `docs/architecture.md`), deux tentatives de correction ont échoué,
  ou plus de 3 pull requests attendent déjà une revue.
- Fin de séance : ligne dans `JOURNAL.md`, statut de la tâche dans `ROADMAP.md`, pull request remplie selon
  `.github/pull_request_template.md`.
- Messages de commit en français, à l'impératif, préfixés par l'id de tâche : `T7 : archives du palais apostolique`.
