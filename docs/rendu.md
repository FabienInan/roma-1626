# Rendu photoréaliste : objectif, état et consigne

Le jeu doit viser un **rendu photoréaliste** de la Rome de 1626, **à des performances raisonnables** sur le Mac du
propriétaire. Ce document est la consigne des séances qui touchent au rendu (tâches R1 à R5 de `ROADMAP.md`).
Il ne change rien aux règles historiques : un rendu plus réaliste ne rend pas plus « vrai » un élément inventé, et
les niveaux de preuve de la vue F3 restent la seule vérité sur ce qui est documenté ou non.

## Objectif et contraintes

- **Photoréalisme** : lumière crédible (soleil, ciel, ombres douces, lumière indirecte), matériaux à la réponse
  physique plausible (pierre, enduit, tuile, pavés), atmosphère (brume légère, rayons de lumière dans la basilique),
  image stable (peu de scintillement sur les façades et les pavés).
- **Performances** : tenir **60 images par seconde** au niveau de qualité recommandé sur la machine de référence
  (décision D3 dans `docs/decisions.md`, à remplir). Budget GPU d'une image : **14,5 ms**. Un effet qui coûte plus de
  1 ms de GPU se range derrière un niveau de qualité, jamais dans le niveau par défaut sans accord.
- **Niveau par défaut** : « Moyen ». Il ne change pas sans accord du propriétaire (D3).
- **Rien d'inventé** : pas de texture ni de photo trouvée sur le web dans le jeu (règle de `CLAUDE.md`). Les textures
  CC0 d'ambientCG déjà utilisées restent la source des matériaux.

## État actuel (décembre 2026)

Déjà en place, à ne pas refaire :

| Élément | Où |
| --- | --- |
| Soleil et lune suivant l'heure, ciel à nuages (shader), brouillard d'atmosphère | `scripts/day_night.gd`, `shaders/sky.gdshader` |
| Trois niveaux de qualité (touche F2) : Bas, Moyen, Élevé | `scripts/day_night.gd` (`apply_quality`) |
| Ombres à 2 ou 4 plans, SSAO, SSR, lueur, MSAA 2x ou 4x | idem |
| SDFGI (4 cascades), SSIL, brouillard volumétrique (rayons de soleil) au niveau Élevé | idem |
| Tonemap ACES, contraste et saturation légèrement relevés | idem |
| Matériaux procéduraux et textures ambientCG : façades, toits, pavés, terre, pierre, travertin, marbre, eau, feuillage | `shaders/*.gdshader`, `tools/textures/` |
| Basilique : sondes de réflexion « intérieures », lumières d'appoint de jour, vitres émissives, cierges | `scripts/monuments/basilica_light.gd` |
| Détail des performances (F4) et diagnostic complet effet par effet (F5, rapport dans `user://perf_report.txt`) | `scripts/hud.gd`, `scripts/perf_probe.gd` |
| Niveaux de détail par distance (visibility range) sur les maisons ; occlusion culling activé | `scripts/world_builder.gd`, `project.godot` |

Ce qui manque ou reste à mesurer :

- aucune exposition automatique : l'entrée dans la basilique ne se fait pas par adaptation de l'œil ;
- anti-crénelage uniquement spatial (MSAA, FXAA) : scintillement possible sur les pavés et les tuiles au loin ;
- pas de résolution adaptative : si une scène dépasse le budget, l'image ralentit au lieu de perdre un peu de netteté ;
- filtrage anisotrope laissé à la valeur par défaut du moteur ;
- aucune mesure de performance consignée sur le Mac (voir R2) ;
- la lumière intérieure de Saint-Pierre n'a jamais été vue sur une vraie carte graphique (C3).

## Limite essentielle des séances dans le nuage

Le nuage n'a **pas de carte graphique**. Les captures de `tools/ci/run.sh` sont un rendu OpenGL logiciel : couleurs
bleutées, pas de SDFGI, pas de SSAO, pas de FSR 2. Une séance de rendu :

1. vérifie que le code charge, que chaque niveau de qualité s'applique sans erreur et que `tools/ci/run.sh` passe ;
2. ne **juge jamais** la lumière ou les matériaux sur ces captures ;
3. écrit dans sa pull request une section « À valider sur le Mac » : touches à presser, endroits à regarder, valeurs
   à relever (F4, F5), et ce qui serait réglé si le résultat ne convient pas ;
4. garde toute valeur esthétique (exposition, intensités, couleurs) dans des constantes nommées et commentées,
   faciles à retoucher après le retour du propriétaire.

## Plan technique recommandé (R1)

Reprendre `apply_quality` dans un module dédié `scripts/render_quality.gd` (classe `RenderQuality`), créé et configuré
par `DayNight`, et ajouter un quatrième niveau.

| Niveau | Contenu |
| --- | --- |
| Bas | ombres à 2 plans, aucun effet d'écran, filtrage anisotrope 2x |
| Moyen (défaut) | comme aujourd'hui : ombres à 4 plans, SSAO, SSR, lueur, MSAA 2x ; ajouter le filtrage anisotrope 8x |
| Élevé | comme aujourd'hui : Moyen + SDFGI, SSIL, brouillard volumétrique, MSAA 4x ; anisotrope 16x |
| Photo | réglages d'Élevé plus fins (SDFGI à 32 rayons, SSAO de qualité haute, ombres douces au maximum, ombres jusqu'à 320 m), **exposition automatique**, **FSR 2 avec résolution adaptative** |

Détails de conception, à confirmer par le code et par les mesures :

- **Résolution adaptative** (niveau Photo seulement) : `scaling_3d_mode = FSR2`, échelle entre 0,67 et 1,0. Toutes les
  0,75 s, comparer le temps GPU moyen (`RenderingServer.viewport_get_measured_render_time_gpu`, mesure à activer avec
  `viewport_set_measure_render_time`) au budget de 14,5 ms : baisser l'échelle par pas de 0,05 ou plus si on dépasse,
  la remonter de 0,02 après 1,5 s de marge (GPU sous 78 % du budget). Régler `texture_mipmap_bias` à log2(échelle) pour
  garder les textures nettes. FSR 2 fait déjà l'anti-crénelage temporel : MSAA et FXAA coupés dans ce niveau.
- **Ne pas basculer MSAA pendant le jeu** dans un niveau adaptatif (recompilation des pipelines, saccade) : MSAA et
  FSR 2 ne sont pas combinables, d'où un niveau Photo distinct d'Élevé.
- **Exposition automatique** (`CameraAttributesPractical`) bornée : sensibilité minimale 100 (jamais plus sombre que la
  référence, l'extérieur reste tel que réglé) et maximale environ 300 (1,6 diaphragme de plus, pour les lieux sombres :
  basilique, nuit). À régler après essai : c'est une valeur esthétique.
- **Globaux du moteur** réservés à Forward+ avec carte graphique (`RenderingServer.get_rendering_device() != null`) :
  qualité des ombres douces, qualité SSAO, nombre de rayons SDFGI. Ne rien appeler d'autre sans carte graphique, pour
  que le jeu et `tools/ci/run.sh` restent valides sans écran.
- **Repli** : si FSR 2 n'est pas disponible (pas de Forward+ ou pas de carte graphique), le niveau Photo retombe sur
  Élevé.
- **Mémorisation** du niveau dans `user://rendu.cfg` ; variable d'environnement `ROMA_QUALITE` (0 à 3) pour forcer un
  niveau (captures, essais).
- **Affichage** : le niveau et l'échelle courante dans le panneau F4.
- **Test** : une scène `tools/ci/rendu.tscn`, appelée par `tools/ci/run.sh`, qui applique chaque niveau, relit les
  réglages posés et vérifie les bornes de l'échelle.

Points à vérifier sur le Mac avant de rendre Photo recommandé : que le pilote Metal de Godot 4.4 prenne bien en
charge FSR 2 et la mesure de temps GPU ; que SDFGI à 4 cascades tienne le budget sur la machine de référence.

## Procédure de validation sur le Mac

À lancer par le propriétaire, ou à lui demander dans la pull request :

1. Lancer le jeu, presser **F2** jusqu'au niveau voulu ; **F4** affiche le niveau, l'échelle, le temps GPU et CPU.
2. Se placer aux trois points de référence : la place devant Saint-Pierre, une rue étroite du Borgo, la nef de la
   basilique (**F6** y téléporte).
3. À chaque point et à chaque niveau, presser **F5** (diagnostic, une quarantaine de secondes, sans bouger) et
   relever le rapport (`perf_report.txt`, menu Projet > Ouvrir le dossier de données du projet).
4. Reporter les chiffres dans le tableau ci-dessous et dire ce qui choque l'œil (scintillement, exposition,
   reflets, ombres).

| Niveau | Point | GPU (ms) | CPU (ms) | Images/s | Remarques |
| --- | --- | --- | --- | --- | --- |
| _à remplir_ | | | | | |

## Pistes ensuite (R3 à R5)

- **Matériaux** : comparer rugosité, relief et reflets de chaque famille de shaders à des références de matériaux
  (échantillons ambientCG, pas de photos de lieux) ; la pierre mouillée ou polie ne s'ajoute que si une source l'étaye.
- **Lumière intérieure de Saint-Pierre** (voir C3) : décider si les sondes et les lumières d'appoint restent, ou si la
  SDFGI et les fenêtres suffisent avec l'exposition automatique.
- **Performances de fond** : la basilique compte 1,24 million de triangles. Étudier les niveaux de détail des
  maillages et la portée de visibilité des petits éléments (mobilier, figurants) avant d'ajouter des effets.
