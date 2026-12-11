# AssetFurnace : ce qu'il faut savoir

Sources : le README du dépôt (https://github.com/Bingeljell/image-to-3dlab), les notes de version 0.4.0 et suivantes, et la demande de fusion #129 qui décrit le serveur MCP. Consultées en novembre 2026 (version 0.5.7 du 3 novembre). Projet jeune, licence Apache-2.0 pour son propre code ; les poids des modèles gardent leurs licences.

## Sommaire
1. Ce que c'est
2. Installer
3. Les étapes et les moteurs
4. Piloter par MCP
5. Durées et mémoire
6. Licences
7. Ce qui reste inconnu

## 1. Ce que c'est

Un studio local, ouvert dans le navigateur, qui enchaîne : image, modèle 3D, finition, rigging, animation. Il tourne sur Apple Silicon, NVIDIA et AMD (Linux). Rien n'est envoyé en ligne, il n'y a ni compte ni crédits. L'auteur recommande 32 Go de mémoire sur Mac.

Deux fonctions anonymes sont actives par défaut : un compteur d'usage quotidien (identifiant aléatoire, version, type de machine, nombre de tâches ; ni images, ni prompts) désactivable dans « About », par `I3D_NO_USAGE=1` ou `DO_NOT_TRACK=1`, et un bouton « News » qui consulte au plus une fois par jour une page de l'auteur (désactivable avec `I3D_NO_NOTICES=1`). En informer l'utilisateur à l'installation.

## 2. Installer

Sur Mac (Apple Silicon) ou Linux :

```
curl -fsSL https://assetfurnace.com/install.sh | bash
```

L'installateur est court : l'utilisateur peut le lire avant de l'exécuter. Il installe le code et Python 3.11, puis ouvre le studio. **Il ne télécharge aucun poids de modèle.** Dans le studio, « Setup & Status » propose chaque moteur avec sa taille et sa licence et demande avant de télécharger. Pour les scripts et les agents : `... | bash -s -- --yes --dir ~/lab` (`--dry-run` montre ce qui serait fait). Le studio tourne dans la fenêtre du terminal ; `./lab` dans le dossier d'installation le relance.

Prérequis sur Mac : Xcode complet (compile les noyaux Metal de Pixal3D et TRELLIS), `uv`, et Blender 4.2 ou plus installé par l'utilisateur (finition et rigging). Pour changer le dossier des modèles (ils pèsent des dizaines de Go) : champ « Models folder » de Setup & Status, ou `ASSETFURNACE_MODELS=/chemin ./lab`.

Connexion à Claude Code : `claude mcp add assetfurnace -- ~/image-to-3dlab/lab mcp` (adapter le chemin si le dossier d'installation est différent). L'installateur affiche cette ligne à la fin.

## 3. Les étapes et les moteurs

1. **Image** : FLUX.2 klein 4B (Apache-2.0) ou Qwen-Image 2.1. Une variante allégée de FLUX.2 klein tient dans environ 5 Go de mémoire au lieu de 9, suggérée sur les machines de 16 Go ou moins.
2. **Modèle 3D** : Pixal3D est le moteur conseillé par l'auteur (une passe, couleurs franches, 8,4 Go de poids ; sur Mac, compilation avec Metal, donc Xcode complet). Autres : TRELLIS.2 (fidélité maximale, mais dérive de couleurs sur les illustrations plates), Hunyuan3D en version Mac (MLX), Stable Fast 3D (le plus rapide, moins fidèle, poids soumis à une licence à accepter). Un mode « devant et dos » dessine aussi le dos du personnage (6,6 Go de plus).
3. **Finition** : retopologie, Pixel Match (recolle les vrais pixels de l'image sur le modèle : texte, motifs, visages restent nets), compression des textures (de 32 Mo à moins de 5). Niveaux de détail : `light`, `game`, `more`, un nombre de faces, ou `full` (toutes les faces, destiné aux rendus : un modèle `full` ne peut pas être rigged).
4. **Rig** : SkinTokens ajoute un squelette et des poids de peau. Le programme demande si le modèle est humanoïde : les créatures peuvent être rigged mais pas animées.
5. **Animation** : 21 mouvements préréglés (marche, course, saut, danse, coups de pied et d'autres), issus de Kimodo, ajustés au personnage : pose de repos redressée, bras gardés hors du corps, pieds au sol. Vitesse et écartement des bras réglables. Le résultat est un GLB utilisable dans Godot, Unity, Unreal, Blender ou three.js.

## 4. Piloter par MCP

D'après la demande de fusion #129 (octobre 2026), l'agent peut :
- créer une image, un accessoire, neuf accessoires ou un personnage animé, à partir d'une idée, d'une image ou d'un GLB ;
- poursuivre un asset (image vers 3D, rig, autre mouvement) et refaire une étape comme nouvelle version ;
- suivre une tâche et l'annuler ;
- voir le résultat : un aperçu sous quatre côtés, ou quatre instants d'un mouvement ;
- ouvrir l'asset dans le studio ;
- installer un moteur, mais seulement après un accord explicite (il annonce téléchargement, taille et licence d'abord).

Il ne peut pas supprimer, masquer ni renommer d'assets, ni toucher au jeton Hugging Face. Noms d'outils cités par le projet : `create`, `continue_asset` (réglages `finish_detail`, `pixel_match`, `again`, et un groupe « avancé » : fondu des bords, ajustement, taille de texture, rig depuis le modèle brut, vitesse, bras écartés, tout garder), `run_status` (renvoie l'identifiant de l'asset produit), `list_assets`, `list_versions`, `preview`, `options`, `status`, `blender_helpers`. Ces noms ne sont pas garantis : se fier au catalogue d'outils du client MCP, et commencer par `options`.

Détails utiles : un mouvement redemandé peut remplacer celui que le personnage avait déjà (l'outil le signale) ; l'étape d'animation enregistre son GLB sous `made.animated` dans le résultat de la tâche.

## 5. Durées et mémoire

Mesures de l'auteur sur un MacBook de base (M5, 32 Go) : image avec Qwen-Image environ 4,5 minutes, Pixal3D environ 6 minutes, Hunyuan3D environ 9, TRELLIS.2 de 15 à 35. Rigging et animation : pas de mesure publiée trouvée. Une seule étape lourde à la fois sur Mac : la mémoire est le facteur limitant, et un lot de 20 personnages se compte en heures plutôt qu'en minutes.

### Mac de 16 à 24 Go (par exemple M4 Pro, 24 Go)

Sous les 32 Go recommandés par l'auteur, mais la situation est meilleure qu'on ne le craindrait pour le moteur 3D conseillé. Le Pixal3D d'AssetFurnace est la version C++/GGML (projet pixal3d.cpp, présenté comme le moteur image vers 3D recommandé de AssetFurnace), avec des poids quantifiés en 8 bits d'environ 7,5 Go. Mesures de tiers, pas les miennes : sur un Apple M5 de 24 Go, une image en résolution 512 devient un GLB texturé en 9 min 21 avec un pic de 5,6 Go de mémoire ; sur un M5 Max de 64 Go, la variante à quatre vues en 1024 prend 146 s pour un pic d'environ 4,5 Go. AssetFurnace utilise la résolution 1024 en mode une image, pour laquelle je n'ai pas de mesure directe : prévoir un pic du même ordre, à vérifier au pilote. D'autres portages de Pixal3D sont bien plus gourmands (version PyTorch/MPS : 24 Go et plus conseillés ; version MLX : 64 Go pour le 1024), mais ce ne sont pas ceux qu'utilise AssetFurnace.

Les postes de mémoire les plus probables sur 24 Go sont donc : le moteur d'images normal (environ 9 Go, contre environ 5 Go pour la variante allégée), Blender pendant la finition et le rigging, et les modèles restés chargés d'une étape à l'autre. TRELLIS.2 et Hunyuan3D sont les plus lourds et les plus lents : à éviter sur cette machine.

Échelle de profils (voir `config.yaml`, clé `profile`) :
1. **standard** : Pixal3D + moteur d'images normal. Pour 32 Go et plus.
2. **light** : Pixal3D + moteur d'images allégé. Profil par défaut de 16 à 31 Go.
3. **minimal** : Stable Fast 3D + moteur d'images allégé + finition légère. Le plus léger et le plus rapide, mais moins fidèle, ce qui se voit surtout sur les visages et les dos. Ses poids sont soumis à une licence à accepter sur Hugging Face (licence communautaire Stability AI, à lire) : l'utilisateur doit le faire lui-même.

Précautions communes : une seule étape lourde à la fois ; fermer navigateur, Xcode et autres applications gourmandes ; surveiller la pression mémoire (Moniteur d'activité, onglet Mémoire) ; si elle passe au jaune ou au rouge, ou si une étape ralentit nettement, arrêter, relancer le studio (`./lab`) pour libérer les modèles, reprendre, puis descendre d'un profil si cela se reproduit. Ne pas activer « devant et dos » au pilote. Prévoir plusieurs dizaines de Go de disque libre, ou déplacer « Models folder » sur un disque externe rapide. Mesurer au pilote les temps réels de chaque étape.

## 6. Licences

- Pixal3D (code et poids) : MIT ; encodeur DINOv3 sous sa propre licence (usage commercial permis sans plafond de revenus, avec interdictions militaires, nucléaires, d'espionnage et d'armes).
- TRELLIS.2 : MIT, plus DINOv3.
- Hunyuan3D 2 et 2.1 (poids) : licence communautaire Tencent, non valable dans l'UE, au Royaume-Uni et en Corée du Sud ; vérifier les termes exacts avant toute redistribution.
- Stable Fast 3D : licence communautaire Stability AI.
- FLUX.2 klein : Apache-2.0 ; Qwen-Image : voir la déclaration de Qwen (« Built with Qwen »).
- Chaque résultat s'accompagne d'un fichier `.provenance.json` (empreintes, réglages, classification, licences des composants).
- Licence du jeu de mouvements (Kimodo) et de SkinTokens : non vérifiée ici ; la lire dans la provenance.

## 7. Ce qui reste inconnu

Qualité sur des personnages réalistes en costume d'époque (les exemples du projet sont surtout stylisés) ; nom des os du squelette produit ; contenu exact des 21 mouvements, dont l'existence d'une attente ; durée du rigging et de l'animation ; nombre de mouvements qu'un même fichier peut contenir ; schémas exacts des outils MCP de la version installée.
