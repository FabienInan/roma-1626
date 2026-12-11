---
name: renaissance-characters-godot
description: Fabrique en local, sur un Mac Apple Silicon, des personnages 3D réalistes de la Renaissance (riggés, animés) avec AssetFurnace piloté par son serveur MCP, puis les assemble en scènes Godot 4. À utiliser dès que l'utilisateur parle de personnages ou PNJ 3D générés par IA en local pour un jeu Godot, de figurants d'époque (Renaissance, XVIᵉ siècle, médiéval tardif), d'un roster de personnages à produire en lot, d'AssetFurnace, de Pixal3D, TRELLIS ou Hunyuan3D, d'auto-rig ou d'animations locales, ou d'importer des GLB ou FBX dans Godot, même s'il ne dit pas « skill ». Fournit aussi le glossaire de costumes d'époque et les checklists de revue qualité.
---

# Personnages Renaissance, en local : AssetFurnace vers Godot

Ce skill produit des personnages réalistes de la Renaissance, riggés et animés, sur le Mac de l'utilisateur, sans compte, sans crédits et sans rien envoyer en ligne. Trois acteurs se partagent le travail :

- **AssetFurnace** fabrique l'image, le modèle 3D, le squelette et les mouvements. Claude le pilote par ses outils MCP.
- **Claude** rédige les tenues d'époque, lance chaque étape, regarde les aperçus et décide de valider ou de refaire.
- **`forge.py`** (dans `scripts/`) tient le suivi de chaque personnage et assemble le résultat dans le projet Godot.

Dans la suite, `FORGE` désigne `python3 <dossier-du-skill>/scripts/forge.py --workdir <dossier-de-travail>`. Le dossier de travail contient `roster.yaml` et `config.yaml` et reçoit `build/` (un fichier d'état par personnage).

## Avant de commencer

Il faut un Mac Apple Silicon (32 Go de mémoire recommandés), Xcode complet, `uv`, Blender 4.2 ou plus, Godot 4.x et AssetFurnace. Le script `forge.py` n'a besoin que de Python 3 et de PyYAML : le plus simple est de le lancer par `uv run --with pyyaml python3 <chemin>/forge.py ...` (ou `python3 -m pip install --user pyyaml`). Lancer `FORGE doctor` : il vérifie le reste et indique la commande qui manque. Pour installer AssetFurnace, lire `references/assetfurnace.md` (section « Installer »). Le point le plus important : l'installateur ne télécharge aucun poids de modèle, chaque moteur s'installe depuis l'écran « Setup & Status » du studio, qui annonce la taille et la licence et demande l'accord de l'utilisateur. Claude ne doit jamais lancer un téléchargement de moteur sans ce « oui » explicite.

Vérifier ensuite que les outils MCP d'AssetFurnace sont bien disponibles dans la session. S'ils ne le sont pas, donner à l'utilisateur la ligne de connexion (`claude mcp add assetfurnace -- ~/image-to-3dlab/lab mcp`) au lieu d'improviser. Les noms et paramètres exacts des outils évoluent avec les versions du projet : toujours se fier aux schémas affichés par le client MCP, et appeler d'abord l'outil `options`, qui liste les moteurs installés, les mouvements disponibles et les réglages. Lire aussi `AGENTS.md` dans le dossier d'AssetFurnace s'il existe : c'est la notice que l'auteur destine aux agents.

## Déroulé

1. **Roster.** `FORGE init` crée `roster.yaml` et `config.yaml`. Renseigner `godot.project` et `godot.bin`. Pour chaque personnage, Claude rédige les champs en anglais (`outfit_en`, `role_en`, `culture_en`, `class_en`, `accessories_en`) à partir de `references/costumes-renaissance.md` : des noms de pièces précis (« slashed doublet », « flat wool cap ») donnent de meilleures images que des adjectifs, et c'est ce qui évite les anachronismes.

2. **Adapter les mouvements.** AssetFurnace propose 21 mouvements préréglés (marche, course, saut, danse, coups de pied…), et rien ne garantit qu'un « idle » en fasse partie. Après `options`, corriger la liste `moves` de la config avec les mouvements réellement disponibles, en gardant dans chaque `label` un mot que le script Godot reconnaît (idle, walk, run, jog, sneak) pour que la boucle et la lecture par mot-clé fonctionnent. S'il n'y a pas d'attente, choisir le mouvement le plus calme ou prévoir de jouer la marche à vitesse nulle.

3. **Pilote d'abord.** Traiter un ou deux personnages de bout en bout avant tout lot. Chaque étape lourde prend plusieurs minutes (de l'ordre de 4 à 6 minutes pour l'image et pour le modèle sur un Mac de base à 32 Go, d'après l'auteur ; rigging et animation non mesurés ici) : le pilote donne les vrais temps de la machine et révèle les problèmes de tenue avant de lancer 30 personnages. La mémoire de la machine fixe le profil (voir « Profils mémoire »).

4. **Boucle par personnage.** Une seule étape lourde à la fois, car la mémoire du Mac est le goulot. Au début de chaque personnage, `FORGE record <id> --status in_progress` lance le chronomètre ; à chaque étape, Claude note ce qu'il vient de produire avec `FORGE record`, puis regarde l'aperçu et tranche avec `FORGE review`. `FORGE times` donne ensuite les durées réelles par étape.

   a. **Image.** `FORGE plan --only <id>` donne le prompt (consignes des revues passées incluses). Créer l'image seule, en s'arrêtant après cette étape (voir dans `options` comment limiter `create`). `FORGE record <id> --asset-id ...`, regarder l'image, puis `FORGE review <id> picture approve|reject`.

   b. **Modèle 3D.** Continuer l'asset vers la 3D avec le moteur de la config, la finition `game` et Pixel Match activé. Demander l'aperçu sous quatre côtés, le regarder, puis `FORGE review <id> model ...`.

   c. **Rig.** Rigger comme humanoïde (un modèle en détail maximal est refusé : rester en `game`). Regarder l'aperçu du squelette, puis `FORGE review <id> rig ...`.

   d. **Mouvements.** Un mouvement à la fois, un fichier par mouvement. Dès qu'un mouvement est fini, relever le chemin du GLB animé dans le résultat de `run_status` et le noter : `FORGE record <id> --move walk=/chemin/fichier.glb`. Ne pas compter sur l'asset pour garder tous les mouvements : l'outil signale quand un nouveau mouvement en remplace un précédent. Regarder l'aperçu des quatre instants de chaque mouvement, puis `FORGE review <id> moves ...`.

   e. **Assemblage.** `FORGE ingest <id>` copie les fichiers dans le projet Godot, les importe et crée `res://characters/<id>/<id>.tscn`, avec une bibliothèque de mouvements où chaque clip porte le nom choisi dans la config. Le rapport donne les os, la hauteur et les avertissements (squelette incompatible entre mouvements, échelle).

5. **Contrôle dans Godot.** Le script valide la structure mais ne juge pas le rendu des déformations. Ouvrir chaque scène une fois, jouer marche et course, regarder coudes, genoux, mains et vêtements.

`FORGE status` montre à tout moment l'avancement et la prochaine action de chaque personnage. Après trois refus à une même étape, le personnage passe en « intervention » : s'arrêter et demander à l'utilisateur plutôt que d'insister (voir `references/depannage.md`).

## Profils mémoire

La clé `profile` de `config.yaml` règle le poids de la chaîne : `standard` (32 Go et plus), `light` (16 à 31 Go, choisi par `FORGE init` d'après la machine) et `minimal` (moins de 16 Go, ou en dernier recours). `light` garde Pixal3D, déjà léger d'après les mesures de tiers (de l'ordre de 5 à 6 Go de pic), et allège seulement le moteur d'images. `minimal` passe à Stable Fast 3D, plus léger et plus rapide mais moins fidèle. `FORGE plan` affiche le profil retenu, le moteur d'images, le moteur 3D et le moteur de repli. Les noms de moteurs sont des repères : les faire correspondre aux choix de l'outil `options`.

Escalade si la mémoire sature (pression jaune ou rouge dans le Moniteur d'activité, étape qui ralentit nettement, erreur mémoire) : arrêter l'étape, relancer le studio (`./lab`) pour libérer les modèles, reprendre ; si cela se reproduit, passer au profil suivant dans `config.yaml`. Avant d'installer Stable Fast 3D, prévenir l'utilisateur : ses poids exigent d'accepter une licence sur Hugging Face, ce que lui seul peut faire. Après un changement de moteur, refaire le pilote avant de reprendre le lot : mélanger deux moteurs donne des personnages de finesse inégale. Détails et mesures : `references/assetfurnace.md` (§5).

## Aller plus vite

Seules l'image et le modèle 3D ont une durée mesurée par l'auteur ; le rigging et les mouvements n'en ont pas. Avant d'optimiser, laisser `FORGE times` donner les vrais chiffres du pilote. Leviers, du plus sûr au plus risqué :

1. **Traiter par lots d'étapes.** `FORGE queue` montre qui attend quoi. Faire l'image de tous les personnages à la suite, puis la 3D de tous, et ainsi de suite : on évite de recharger les modèles à chaque personnage, et les revues d'images (l'étape la moins chère à refuser) se font toutes d'un coup, avant de dépenser du temps en 3D. Pour que la machine ne s'endorme pas pendant un lot, la brancher et lancer le studio par `caffeinate -i ./lab`.
2. **Moins de mouvements.** Chaque mouvement est un fichier à fabriquer par personnage. Pour des figurants, deux suffisent souvent (marche et course) ; l'attente peut être la marche à vitesse nulle dans Godot.
3. **Réutiliser les mouvements.** Avec `reuse_moves_from: <id>` dans la config, un personnage de référence est animé normalement et les autres reprennent ses mouvements : l'étape d'animation est sautée (`ingest <id> --glb <modèle rigged>`). Le gain n'est pas chiffrable tant que la durée d'une animation n'est pas mesurée, mais c'est probablement le plus gros pour un lot. Risque : les mouvements sont ajustés à un squelette précis. `ingest` compare les os et les poses de repos et avertit si elles diffèrent (« poses de repos différentes »). Ne pas l'utiliser pour des personnages principaux ; regarder chaque figurant dans Godot au moins une fois.
4. **Un moteur plus rapide pour les figurants.** Stable Fast 3D (profil `minimal`) est le plus rapide, au prix de visages et de dos moins fidèles. Pixal3D tourne déjà avec son réglage rapide par défaut sur Mac (8 pas d'échantillonnage) : rien à gagner de ce côté.
5. **Refuser tôt.** Une image refusée coûte quelques minutes, un modèle refusé bien plus : la revue d'image doit être la plus stricte.
6. **Le nuage, hors skill.** L'auteur propose AssetFurnace Cloud à 20 centimes le personnage (README, tarif de lancement à vérifier). Ce n'est plus local ni privé, et le pilotage par MCP n'est pas documenté pour ce service : à étudier à part si le local reste trop lent.

## Checklists de revue

Rejeter au moindre doute sur les premiers points de chaque liste : un défaut laissé passer se paie à l'étape suivante, plus longue.

**Image**
- Un seul personnage, en pied, pieds visibles, sans socle ni décor.
- Pose en A franche, bras légèrement écartés, mains ouvertes avec doigts séparés, rien dans les mains.
- Bras et jambes visibles et séparés du corps : pas de longue jupe cachant les jambes, pas de manteau couvrant les bras.
- Aucun anachronisme (fermeture éclair, lunettes, chaussures modernes, talons hauts avant 1590). Rendu doux et peu contrasté, pas d'illustration plate.
- Tenue conforme à la fiche et visage plausible.

**Modèle (quatre vues)**
- Membres et mains distincts, sans fusion avec le torse ni entre eux.
- Dos cohérent avec l'avant : si le dos est mauvais, refaire avec le dos dessiné (`front_back`).
- Pas de trous, texture sans taches ni étirements, motifs et visage nets (Pixel Match).
- Vêtements à leur place, pas fondus dans la peau.

**Rig**
- Squelette complet et centré : colonne, bras, jambes, mains, tête, sans os en dehors du corps.
- Bras et jambes dans le bon sens, pose de repos redressée.

**Mouvements (quatre instants)**
- Les bras ne traversent pas le torse ni les vêtements ; régler « bras écartés » si besoin.
- Les pieds restent au sol, sans glisser ni s'enfoncer.
- La vitesse est crédible pour le mouvement (marche, course).

En refusant l'image, rédiger `--hint` en anglais, court et concret (« Arms angled further from the body, sleeves ending at the wrist. ») : les consignes s'accumulent dans les prompts suivants.

## Robes longues et tenues qui cachent les membres

Le rigging automatique fonctionne mieux avec des bras et des jambes dégagés. Une robe de cour jusqu'au sol, une houppelande ou une grande cape le font échouer ou déforment les jambes. Pistes, de la plus simple à la plus lourde :

1. Ourlet à mi-mollet ou à la cheville : compromis historique acceptable pour des figurants, et c'est ce que prévoit le prompt par défaut.
2. Pour les rares personnages principaux en grande robe : générer le corps avec une robe courte, puis ajouter la jupe longue comme maillage séparé, avec simulation de tissu dans Godot, à la main.
3. Prévenir l'utilisateur de ce compromis dès le pilote plutôt que de le découvrir à la livraison.

## Licences et traçabilité

AssetFurnace écrit pour chaque résultat un fichier de provenance (`.provenance.json`) qui consigne les réglages et la classification de licence ; `ingest` le copie à côté de la scène. Le lire avant toute publication ou vente du jeu. Points connus : les poids de Hunyuan3D relèvent d'une licence communautaire Tencent qui n'autorise pas l'UE, le Royaume-Uni ni la Corée du Sud ; Pixal3D et TRELLIS.2 sont classés utilisables commercialement, avec les restrictions d'usage de DINOv3. La licence du jeu de mouvements et du moteur de rigging n'a pas été vérifiée ici : la lire dans le fichier de provenance.

## Commandes de `forge.py`

| Commande | Rôle |
|---|---|
| `init [dir]` | crée `roster.yaml` et `config.yaml` d'exemple |
| `doctor` | vérifie le Mac, AssetFurnace, la connexion MCP, Godot, le projet |
| `plan [--only ids] [--json]` | prompt d'image et réglages de chaque personnage |
| `status` | avancement et prochaine action |
| `record <id> [--asset-id] [--move label=chemin] [--file nom=chemin] [--stage] [--note]` | note ce qui vient d'être produit |
| `review <id> <picture\|model\|rig\|moves> <approve\|reject> [--note] [--hint] [--redo-from]` | enregistre une revue |
| `queue [--stage]` | personnages en attente de chaque étape, pour traiter par lots |
| `times` | durées réelles par étape, moyennes et estimation du lot restant |
| `ingest <id> [--move label=chemin ...] [--glb chemin] [--moves-from id] [--allow-static]` | assemble la scène Godot ; sans argument, utilise les mouvements enregistrés ; `--moves-from` reprend ceux d'un autre personnage |

`ingest` accepte aussi un fichier venu d'ailleurs, par exemple un modèle statique avec `--glb fichier --allow-static`, ou un FBX.

## Ce qui a été vérifié, et ce qui ne l'a pas été

Vérifié avec Godot 4.7 : toute la partie `forge.py` (suivi, revues, refus répétés, `ingest` de plusieurs mouvements en une bibliothèque de clips, détection d'un squelette incompatible ou d'une mauvaise échelle, réingestion d'un fichier remplacé, lecture par mot-clé à l'exécution), sur des fichiers de test synthétiques.

**Non vérifié** : tout ce qui touche AssetFurnace. L'environnement de création n'est pas un Mac et n'a pas de GPU, donc aucun moteur n'a été lancé. Les noms d'outils MCP cités viennent des notes de version du projet, pas d'un appel réel. Le premier lancement réel est le test : le pilote est obligatoire. Restent aussi à contrôler la qualité des visages et des vêtements réalistes, le nom des os du squelette produit (retargeting Godot), et le format exact des fichiers de mouvement.

AssetFurnace est un projet jeune (rigging et animation arrivés en octobre 2026) : ses interfaces peuvent changer. Si un outil ou un réglage ne correspond plus à ce skill, suivre l'outil et corriger `config.yaml`, pas l'inverse.

Références : `references/assetfurnace.md` (le projet, installation, MCP, licences, limites), `references/godot-import.md` (utiliser les personnages dans Godot), `references/depannage.md`, `references/costumes-renaissance.md`.
