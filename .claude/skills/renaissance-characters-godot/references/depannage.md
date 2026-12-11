# Dépannage

## Sommaire
1. Connexion et installation d'AssetFurnace
2. Génération : mémoire, image, modèle
3. Rig et mouvements
4. Assemblage dans Godot
5. Reprendre un lot

## 1. Connexion et installation d'AssetFurnace

| Symptôme | Cause probable | Remède |
|---|---|---|
| Les outils d'AssetFurnace n'apparaissent pas dans Claude Code | serveur MCP non connecté | `claude mcp add assetfurnace -- ~/image-to-3dlab/lab mcp`, puis nouvelle session ; `FORGE doctor` vérifie |
| `options` ne liste aucun moteur 3D | aucun moteur installé | demander l'accord de l'utilisateur, puis installer Pixal3D depuis « Setup & Status » (8,4 Go) |
| L'installation de Pixal3D ou de TRELLIS échoue sur Mac | Xcode complet absent (compilation Metal) | installer Xcode depuis l'App Store, puis `sudo xcode-select -s /Applications/Xcode.app` |
| `xcrun metal` répond « cannot execute tool 'metal' due to missing Metal Toolchain » | composant Metal Toolchain non installé (Xcode récent) | `xcodebuild -downloadComponent MetalToolchain` ; contrôle : `xcrun metal --version` |
| ce téléchargement échoue avec « Failed to load code for plug-in IDESimulatorFoundation » et « Library not loaded … CoreSimulator » | contenu système d'Xcode pas encore installé (premier lancement non terminé) | `sudo xcodebuild -runFirstLaunch` (après `sudo xcodebuild -license accept` si la licence est demandée), puis relancer le téléchargement ; si cela échoue encore, comparer `sw_vers -productVersion` et `xcodebuild -version` : la version de macOS doit satisfaire Xcode |
| Accès refusé à un poids (TRELLIS, Stable Fast 3D) | poids soumis à une demande d'accès sur Hugging Face | l'utilisateur demande l'accès lui-même et se connecte (`hf auth login`) ; Claude ne touche pas à ce jeton |
| Pas assez de place sur le disque | modèles de dizaines de Go | changer « Models folder » dans Setup & Status ou `ASSETFURNACE_MODELS=/chemin ./lab` |
| Les aperçus échouent | Blender introuvable | installer Blender 4.2 ou plus ; Setup & Status indique s'il est détecté |

## 2. Génération : mémoire, image, modèle

- **Mémoire saturée ou machine qui rame** (pression jaune ou rouge, étape qui ralentit, erreur mémoire) : arrêter, fermer les autres applications, relancer le studio avec `./lab` pour libérer les modèles chargés, reprendre. Si cela se reproduit, descendre d'un profil dans `config.yaml` (`standard`, puis `light`, puis `minimal`) ; `light` utilise la variante allégée de FLUX.2 klein (environ 5 Go), `minimal` Stable Fast 3D.
- **Stable Fast 3D refusé au téléchargement** : ses poids sont soumis à l'acceptation d'une licence sur Hugging Face ; l'utilisateur l'accepte lui-même et se connecte (`hf auth login`). Les visages et les dos y sont moins fidèles : rester sur Pixal3D si la mémoire le permet.
- **Image avec jambes cachées, mains en poing, décor autour** : refuser la revue avec `--hint` précis (« Open hands with spread fingers », « Legs clearly visible, skirt ending at mid-calf »). Si trois refus de suite, simplifier la tenue.
- **Couleurs qui dérivent avec TRELLIS.2** : fréquent sur les illustrations plates ; privilégier un rendu 3D doux (c'est le style des prompts par défaut) ou changer de moteur.
- **Dos incohérent** : activer « devant et dos » (6,6 Go de plus) ou fournir sa propre image de dos.
- **Visages ou motifs flous** : vérifier que Pixel Match est actif ; l'option d'ajustement peut déplacer un visage (visible sur une tête tournée) : la désactiver dans les réglages avancés.

## 3. Rig et mouvements

| Symptôme | Cause probable | Remède |
|---|---|---|
| Rig refusé sur un modèle | finition `full` | refaire la finition en `game`, puis rigger |
| Rig très déformé aux jambes ou aux bras | robe longue, manche collée, pose fermée | revenir à l'image avec une tenue plus dégagée (voir SKILL.md) ; ou rigger depuis le modèle brut (réglage avancé) |
| « Les créatures ne s'animent pas » | modèle non humanoïde | seuls les humanoïdes sont animables ; répondre « humanoïde » au rig |
| Bras qui traversent le torse ou les vêtements | mouvement mal ajusté | augmenter l'écartement des bras dans les réglages du mouvement |
| Pieds qui glissent | vitesse du mouvement | ajuster la vitesse du mouvement |
| Le dernier mouvement a remplacé le précédent | comportement signalé par l'outil | enregistrer le GLB de chaque mouvement dès qu'il est fini ; retrouver un fichier ancien avec `list_versions` |
| Aucun mouvement « idle » | les 21 préréglages n'en contiennent pas forcément | corriger `moves` dans la config avec les mouvements existants |

## 4. Assemblage dans Godot

| Symptôme (rapport de `ingest`) | Cause probable | Remède |
|---|---|---|
| « Godot n'a pas produit de rapport » | mauvais binaire ou import impossible | `FORGE doctor`, vérifier `godot.bin` (Godot 4.x) ; ouvrir le projet une fois dans l'éditeur |
| « modèle non importé ou illisible » | fichier absent ou import raté | relancer `ingest` ; vérifier que le fichier s'ouvre dans Blender |
| « aucun Skeleton3D » ou « aucune animation » | GLB sans rig, ou mauvais fichier | vérifier qu'il s'agit du fichier animé ; pour un modèle statique voulu, `--allow-static` |
| « N piste(s) ne trouvent pas leur os » | mouvement fait sur un autre squelette que le modèle de base | refaire ce mouvement à partir de la même version du rig |
| « squelette différent du modèle de base » | idem | idem |
| « poses de repos différentes, mouvements probablement déformés » (mouvements repris d'un autre personnage) | les deux squelettes n'ont pas le même repos, les rotations des clips ne s'appliquent pas telles quelles | animer ce personnage lui-même ; ou retargeter dans Godot (BoneMap, voir `godot-import.md` §3) |
| « os du personnage de référence absents ici » | squelettes de formes différentes | animer ce personnage lui-même |
| « le personnage de référence n'est pas encore assemblé » | `ingest` de la référence manquant | assembler d'abord le personnage nommé dans `reuse_moves_from` |
| « hauteur inattendue » | échelle (FBX en centimètres) ou modèle mal proportionné | corriger l'échelle à l'import ; vérifier le modèle |
| Le personnage marche à reculons | convention d'axe | le modèle est déjà tourné de 180° ; si votre jeu prend +Z comme avant, remettre la rotation de `Model` à 0 |
| Clips qui ne bouclent pas | nom de clip sans mot-clé connu | ajouter le mot à `loop_keywords` dans `character_base.gd` |

## 5. Reprendre un lot

- L'état de chaque personnage est dans `build/state/<id>.json` : on peut interrompre et reprendre, `status` dit où l'on en est.
- Corriger une fiche dans `roster.yaml` : elle fait foi à chaque commande. Pour reprendre depuis une étape antérieure, `review <id> <étape> reject --redo-from <étape>`.
- Les refus répétés (trois par défaut) mettent le personnage en « intervention » : ne pas insister, en parler à l'utilisateur.
- Pour tout recommencer sur un personnage, supprimer son fichier d'état ; les assets restent dans la bibliothèque d'AssetFurnace.
