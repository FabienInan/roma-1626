# Architecture du travail

Version de référence, avec schéma et tableaux : le document « Architecture agentique de Roma 1626 »
(https://claude.ai/artifact/LNJrYx12u2o5UeAKfuv8C1). Ce fichier en garde l'essentiel pour les séances.

## Principe

Le jeu se construit par une suite de séances courtes et indépendantes. Chaque séance relit le dépôt, fait **une**
tâche de `ROADMAP.md`, la vérifie et l'ouvre en pull request. Le propriétaire du projet garde le scénario, les
priorités, la fusion des pull requests et le jugement du rendu sur son Mac.

## Rôles

| Rôle | Où et quand | Consigne | Produit |
| --- | --- | --- | --- |
| Chantier | nuage, 1 à 3 séances par jour | `docs/agents/chantier.md` | une pull request par tâche |
| Historien | sous-agent lancé par le chantier | `docs/agents/historien.md` | fiche de recherche avec sources |
| Relecteur | sous-agent à contexte vierge lancé par le chantier | `docs/agents/relecteur.md` | avis bloquant ou non |
| Planification | nuage, une fois par semaine | `docs/agents/planification.md` | fiches de scène, feuille de route, roster (pull request) |
| Atelier personnages | Mac du propriétaire (AssetFurnace) | `docs/agents/atelier.md` | personnages assemblés (pull request) |
| Bilan | nuage, une fois par semaine | `docs/agents/bilan.md` | résumé dans `JOURNAL.md` |

## Mémoire

Rien ne passe d'une séance à l'autre en dehors du dépôt : `CLAUDE.md` (règles), `ROADMAP.md` (tâches),
`JOURNAL.md` (historique), `docs/decisions.md` (arbitrages), `docs/scenario.md` et `docs/scenes/` (contenu),
`data/rome_1626/city.json` (lieux et sources), `tools/assetfurnace/` (roster des personnages).

## Décisions humaines

Scénario et priorités ; fusion de chaque pull request ; arbitrages historiques quand les sources divergent ;
validation des personnages ; cadence (budget d'utilisation) ; licences avant publication.

## Garde-fous

- Branche `main` protégée : seules les pull requests y entrent.
- Une seule séance de chantier à la fois ; elle s'arrête sans rien produire si plus de 3 pull requests attendent
  une revue.
- Deux tentatives de correction au plus, puis la tâche passe en `bloquée` avec son diagnostic.
- `tools/ci/run.sh` doit passer ; GitHub Actions le relance sur chaque pull request.
