# Consigne : planification hebdomadaire

Tu prépares le travail de la semaine ; tu ne construis rien dans le jeu.

1. Lire `CLAUDE.md`, `docs/scenario.md`, `docs/decisions.md`, `ROADMAP.md`, `JOURNAL.md` (semaine écoulée) et les
   commentaires du propriétaire sur les pull requests de la semaine.
2. Mettre à jour `ROADMAP.md` : statuts réels (une pull request fusionnée → `fusionnée`), tâches nouvelles issues des
   défauts trouvés, découpe des tâches trop grosses (une tâche doit tenir dans une séance), ordre selon la tranche en
   cours. Ne jamais supprimer une ligne du propriétaire : proposer dans la pull request.
3. Écrire ou compléter les fiches de scène de la tranche suivante (`docs/scenes/`, modèle dans `README.md`), avec
   l'aide d'un sous-agent historien.
4. Ajouter au roster (`tools/assetfurnace/roster_conclave.yaml`, format du skill renaissance-characters-godot) les
   personnages dont la tranche aura besoin, costumes d'époque selon `references/costumes-renaissance.md` du skill.
   Vérifier les prompts avec `forge.py plan` si Python et PyYAML sont disponibles.
5. Lister en tête de la pull request les **décisions attendues du propriétaire**.
6. Une seule pull request « Planification de la semaine du <date> ». Ligne dans `JOURNAL.md`.
