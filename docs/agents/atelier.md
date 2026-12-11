# Consigne : atelier personnages (sur le Mac du propriétaire)

Cette séance tourne sur le Mac, avec AssetFurnace connecté. Sans AssetFurnace ou sans le Mac : arrêt immédiat.

1. Cloner ou mettre à jour le dépôt sur le Mac (`main`). Lire `CLAUDE.md`.
2. Charger le skill `renaissance-characters-godot` (copie dans `.claude/skills/`) et suivre son déroulé :
   `FORGE doctor`, puis `FORGE status` et `FORGE queue`, avec `FORGE` =
   `python3 .claude/skills/renaissance-characters-godot/scripts/forge.py --workdir tools/assetfurnace --roster <roster>`
   (rosters : `roster_conclave.yaml` d'abord, puis `roster_saint_pierre.yaml` ; config locale `config.yaml`, à créer
   à partir de `config.example.yaml` et à régler pour le Mac, non versionnée).
3. Traiter par lots d'étapes (toutes les images, puis toute la 3D…), une étape lourde à la fois. Revues strictes selon
   les listes du skill ; trois refus → « intervention » : s'arrêter et le noter.
4. `FORGE ingest <id>` pour chaque personnage validé : la scène arrive dans `res://characters/<id>/`.
5. Lancer `tools/ci/run.sh --sans-captures` (le Mac peut aussi faire les captures si `xvfb-run` manque : les ignorer).
6. Branche `atelier/<date>`, pull request avec : la liste des personnages, une image d'aperçu de chacun, les avertissements
   d'`ingest`, la classification de licence lue dans chaque fichier de provenance. Ligne dans `JOURNAL.md`.

Le propriétaire jette un œil au premier personnage de chaque lot avant de fusionner.
