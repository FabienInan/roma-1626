# Tâches planifiées

Les quatre tâches planifiées qui font tourner la boucle. Chaque exécution démarre une séance vierge : la consigne
doit se suffire à elle-même. Remplacer `<compte>` par le compte GitHub qui héberge le dépôt.

| Tâche | Où | Cadence de départ | Cadence visée |
| --- | --- | --- | --- |
| Chantier | nuage | 1 par jour (rodage, une semaine) | 2 à 3 par jour |
| Planification | nuage | lundi matin | lundi matin |
| Bilan | nuage | vendredi soir | vendredi soir |
| Atelier personnages | Mac (« exige cet ordinateur ») | une nuit sur deux, Mac branché | selon le roster en attente |

Réglage d'approbation : une séance qui attend une approbation s'arrête, personne n'étant là pour répondre. Activer
« Approuver automatiquement » sur chaque tâche si l'organisation le permet.

## Consigne : Chantier

```
Tu travailles sur le jeu Roma 1626, dépôt GitHub <compte>/roma1626. Ajoute ce dépôt à la séance avec l'accès en
écriture, clone-le, puis suis à la lettre docs/agents/chantier.md : une seule tâche de ROADMAP.md, vérifiée par
tools/ci/run.sh, relue par un sous-agent à contexte vierge, livrée en pull request. N'écris jamais sur main.
Écris en français. Personne ne suit la séance : mets toute question dans la pull request.
```

## Consigne : Planification

```
Tu travailles sur le jeu Roma 1626, dépôt GitHub <compte>/roma1626. Ajoute ce dépôt à la séance avec l'accès en
écriture, clone-le, puis suis docs/agents/planification.md. Une seule pull request de planification. N'écris jamais
sur main. Écris en français.
```

## Consigne : Bilan

```
Tu travailles sur le jeu Roma 1626, dépôt GitHub <compte>/roma1626. Ajoute ce dépôt à la séance avec l'accès en
écriture, clone-le, puis suis docs/agents/bilan.md. N'écris jamais sur main. Écris en français.
```

## Consigne : Atelier personnages (Mac)

```
Tu travailles sur le jeu Roma 1626, dans le dossier du dépôt <compte>/roma1626 sur ce Mac (fais d'abord git pull sur
main). Vérifie qu'AssetFurnace est connecté ; sinon arrête-toi en le notant. Suis docs/agents/atelier.md avec le
skill renaissance-characters-godot. Livre en pull request sur une branche atelier/<date>. Écris en français.
```
