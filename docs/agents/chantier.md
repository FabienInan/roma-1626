# Consigne : séance de chantier

Tu fais **une** tâche de `ROADMAP.md`, tu la vérifies et tu l'ouvres en pull request, puis tu t'arrêtes.
Personne ne regarde pendant la séance : ne pose pas de question en cours de route, écris-la dans la pull request.

## 1. Reprendre
- Cloner le dépôt (branche `main` à jour). Lire `CLAUDE.md`, `docs/decisions.md`, `ROADMAP.md`, la fin de `JOURNAL.md`.
- Lister les pull requests ouvertes (`gh pr list`) et lire les commentaires des pull requests récentes : un commentaire
  du propriétaire sur une tâche passe avant tout (corriger la pull request concernée sur sa branche).
- **Arrêt immédiat** si plus de 3 pull requests attendent une revue : ajouter une ligne dans `JOURNAL.md` par une petite
  pull request « séance sans production : revue en attente » seulement s'il n'y en a pas déjà une ouverte, sinon rien.

## 2. Choisir
- La première tâche `prête` dont toutes les dépendances sont `fusionnée`, dans l'ordre du fichier (la tranche 1, puis la
  piste rendu `R1`…`R5`, dont la consigne est `docs/rendu.md`). Aucune ? Une tâche de `Corrections connues`
  au statut `prête`. Toujours rien ? Arrêt (ligne dans le journal comme ci-dessus).
- Passer la tâche à `en cours` dans ta branche `seance/<AAAA-MM-JJ>-<id>`.

## 3. Chercher (si la tâche touche à l'histoire)
- Lancer un sous-agent avec `docs/agents/historien.md` et la question précise. Il rend une fiche avec sources ouvertes.
- Ajouter les sources retenues à `sources` dans `data/rome_1626/city.json`.

## 4. Construire
- Suivre les règles de code de `CLAUDE.md`. Petites étapes, en relançant le jeu sans écran pour vérifier au fur et à
  mesure (`tools/ci/run.sh --sans-captures` est plus rapide).
- Chaque élément ajouté a son entrée dans la vue des preuves, avec ses sources et son niveau.
- Ajouter les points de vue (`tools/ci/points_de_vue.json`) et marches (`tools/ci/marches.json`) du lieu touché.

## 5. Vérifier
- `tools/ci/run.sh` doit finir sur « tout passe ». Regarder les captures du lieu touché (ce sont des PNG).
- Deux tentatives de correction au plus. Ensuite : statut `bloquée` dans `ROADMAP.md` avec le diagnostic, pull request
  en brouillon avec ce qui est fait, et arrêt.

## 6. Relire
- Lancer un sous-agent **à contexte vierge** avec `docs/agents/relecteur.md`, en lui donnant le diff (`git diff main`),
  les captures du lieu touché et la fiche de recherche. Un défaut bloquant renvoie à l'étape 4 (compte dans les deux
  tentatives).

## 7. Livrer
- `JOURNAL.md` : une ligne (date, chantier, tâche, pull request, vérifié, questions).
- `ROADMAP.md` : statut `en revue`, numéro de pull request dans « Notes ».
- Commit en français préfixé par l'id de tâche ; push de la branche ; pull request selon
  `.github/pull_request_template.md`, avec `ci_out/resume.md` et deux ou trois captures jointes.

## 8. S'arrêter
