# Utiliser les personnages dans Godot 4

## Sommaire
1. Ce que `ingest` écrit dans le projet
2. Jouer les mouvements
3. Squelette et retargeting
4. Réglages à connaître
5. Réingérer et nettoyer

## 1. Ce que `ingest` écrit dans le projet

Sous `res://<characters_dir>/` (par défaut `characters/`) :

- `character_base.gd` : script commun, copié à chaque ingestion.
- `<id>/<id>.glb` : le premier fichier de mouvement, qui fournit le maillage, le squelette et les textures.
- `<id>/moves_src/<id>_<label>.glb` : les autres fichiers de mouvement (leur maillage est ignoré, seuls leurs clips servent).
- `<id>/<id>_moves.res` : une `AnimationLibrary` avec un clip par mouvement, nommé comme le `label` de la config (idle, walk, run…), boucle déjà réglée pour les noms idle, walk, run, jog, sneak, loop.
- `<id>/<id>.tscn` : racine `Node3D` (script `character_base.gd`) avec un enfant `Model` qui instancie le GLB de base. Le modèle est tourné de 180° autour de Y : glTF regarde vers +Z alors que l'« avant » de Godot (caméra, `look_at`, `CharacterBody3D`) est −Z.
- `<id>/provenance/` : fichiers de provenance d'AssetFurnace, s'ils ont été trouvés à côté des GLB.

Godot est lancé en mode `--headless` : d'abord `--import`, puis un script qui assemble la scène et imprime une ligne `REPORT_JSON` (os, maillages, hauteur, mouvements, avertissements). Les messages « leaked at exit » de Godot en mode headless sont sans conséquence.

## 2. Jouer les mouvements

Instancier `<id>.tscn` dans la scène de jeu. Au `_ready`, `character_base.gd` ajoute la bibliothèque sous le nom `moves` au lecteur d'animations et joue `default_animation` (« idle »).

```gdscript
@onready var perso: Node3D = $Marchand       # instance de marchand_florence.tscn
func _physics_process(_dt):
    perso.play_by_hint("run" if velocity.length() > 3.0 else "walk" if velocity.length() > 0.1 else "idle")
```

`play_by_hint` cherche d'abord dans `moves/` puis ailleurs, et renvoie le nom joué ou une chaîne vide. Pour une collision, envelopper la scène dans un `CharacterBody3D` avec un `CollisionShape3D` capsule d'environ 1,7 m. Pour un objet tenu (épée tirée, torche), ajouter un `BoneAttachment3D` sur l'os de la main du `Skeleton3D` et y instancier l'accessoire ; c'est pourquoi les prompts interdisent les objets dans les mains.

Si le jeu n'a pas d'attente : `perso.play_by_hint("walk")` avec `perso.anim_player.speed_scale = 0.0` fige le personnage sur une pose de marche, ou choisir le mouvement le plus calme disponible dans AssetFurnace.

## 3. Squelette et retargeting

Les noms d'os produits par AssetFurnace (SkinTokens) n'ont pas été vérifiés. Pour partager des animations entre personnages ou en importer d'autres : double-clic sur le `.glb` → Paramètres d'import avancés → nœud `Skeleton3D` → Retarget → Bone Map → nouveau `BoneMap` avec le profil `SkeletonProfileHumanoid`. Vérifier visuellement bras et jambes après le mappage automatique.

Entre les fichiers de mouvement d'un même personnage, le squelette doit être identique : `ingest` compare le nombre d'os et vérifie que chaque piste de chaque clip retrouve son os dans le modèle de base, puis signale tout écart. Le cas typique d'échec : un mouvement fait avant un nouveau rigging, sur un autre squelette. Dans ce cas, refaire les mouvements à partir de la même version du rig.

## 4. Réglages à connaître

- **Échelle et hauteur** : le rapport donne la hauteur du maillage et avertit hors de 0,8 à 2,6 m. Un FBX en centimètres sort à environ 0,02 m si l'échelle n'est pas appliquée à l'import.
- **Boucles** : réglées dans la bibliothèque et au lancement. Pour d'autres noms de clips (« jog », « patrol »), ajouter le mot à `loop_keywords`.
- **Déplacement** : vérifier si les mouvements avancent sur place ou emportent le personnage ; dans le premier cas la vitesse vient du code.
- **Poids** : choisir le niveau de finition d'AssetFurnace selon l'usage (`game` pour des personnages proches, `light` pour une foule).
- **Fichiers FBX** : acceptés par `ingest`, via l'importeur natif de Godot (non testé ici).

## 5. Réingérer et nettoyer

`ingest` peut être relancé à tout moment : il remplace les fichiers copiés et force un nouvel import. Les fichiers de `moves_src/` ne servent qu'à l'assemblage ; une fois la bibliothèque `.res` créée, on peut les supprimer, mais les garder permet de refaire la scène sans repasser par AssetFurnace.
