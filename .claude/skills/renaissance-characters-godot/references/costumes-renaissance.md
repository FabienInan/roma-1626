# Costumes Renaissance pour prompts d'image

Guide de travail pour rédiger `outfit_en`, pas un traité d'histoire du costume : il simplifie, et les datations sont des repères larges. Pour un jeu à fortes exigences historiques, faire relire par un spécialiste et s'appuyer sur des portraits d'époque et les collections de costumes des grands musées.

## Sommaire
1. Repères par région
2. Pièces à nommer dans les prompts
3. Tissus, couleurs et classes sociales
4. Anachronismes à écarter
5. Choix compatibles avec le rigging
6. Modèles de `outfit_en` par archétype

## 1. Repères par région (approximatifs)

| Région et période | Traits dominants |
|---|---|
| Italie (Florence, Venise), ~1480–1560 | tenues souples, manches détachables nouées au corsage, lucco (longue robe de bourgeois), berretta (bonnet), couleurs riches en ville |
| France (règne de François Iᵉʳ), ~1515–1560 | pourpoint, chausses, manches bouffantes ou tailladées, toque ou béret plat, souliers à bout large |
| Angleterre Tudor, ~1509–1560 | flat cap en laine, doublet, hose, jerkin, robe à manches fourrées, coiffe en forme de « gable » ou « French hood » pour les femmes |
| Allemagne et Suisse, ~1500–1550 | lansquenets : manches et chausses tailladées et bouffantes, large béret à plumes ; bourgeois en Schaube (manteau fourré) |
| Espagne et sa sphère d'influence, après ~1550 | noir dominant, fraise (ruff) qui grossit avec les décennies, silhouette plus rigide |

Choisir un lieu **et** une année dans chaque fiche : « Florence, 1500 » donne des résultats bien plus cohérents que « Renaissance ». Éviter de mélanger des repères de 1490 et de 1590 dans le même personnage.

## 2. Pièces à nommer dans les prompts

Hommes : linen shirt (chemise), doublet (pourpoint, souvent avec manches tailladées), jerkin (veste sans manches par-dessus), hose / parted hose (chausses), trunk hose (hauts-de-chausses bouffants, plutôt après 1540), over-gown or open gown (robe de dessus), flat cap / berretta / toque (couvre-chef), short cloak, round-toed or broad-toed leather shoes, leather belt, purse, sheathed dagger.

Femmes : linen chemise, kirtle or gown (robe), laced bodice, detachable sleeves tied with laces, apron (tablier, paysannes et artisanes), coif / linen cap / veil / hood (la tête est généralement couverte pour une femme mariée ou respectable), girdle or belt with a pouch.

Militaires : arming doublet, leather jerkin, slashed hose (lansquenets), sallet or morion helmet selon la période, sword or short sword in a scabbard, dagger. Pour l'armure complète à plates, préciser « full plate harness » et la période : les silhouettes changent beaucoup entre 1480 et 1560.

Clercs et savants : cassock or long gown (voir les compromis de rigging), square academic cap, fur-trimmed scholar's gown.

## 3. Tissus, couleurs et classes sociales

- **Paysans, ouvriers** : laine et lin grossiers, non teints ou teints sobres : brun roux (russet), gris, bleu de guède passé, rouge garance terne. Peu d'ornements.
- **Artisans, marchands** : laine teinte de bonne qualité, couleurs plus franches mais dignes, un peu de fourrure en bordure, ceinture et bourse en cuir.
- **Nobles, riches marchands** : velours, soie, damas, brocart, fils d'or, fourrures, rouge cramoisi, bleu profond, noir très prisé (surtout en milieu bourguignon et espagnol).
- Les lois somptuaires de l'époque limitaient le luxe selon le rang : un paysan en velours rouge est un anachronisme social, même si chaque pièce existait.

Écrire les matières dans le prompt (« wool », « linen », « velvet », « leather ») : les modèles d'image rendent mieux les textures quand on les nomme, et le modèle 3D en hérite pour ses matériaux PBR.

## 4. Anachronismes à écarter

Le prompt par défaut interdit déjà les plus courants. À surveiller à la revue :

- fermetures éclair, élastiques, velcro, boutons en plastique, tissus synthétiques ;
- lunettes de soleil, lunettes modernes, montres ;
- chaussures de sport, bottes à talon haut ou talons rouges de cour (plus tardifs), semelles de caoutchouc ;
- bas tricotés à la machine (les bas de maille fine sont plus tardifs) ;
- fraises immenses sur un personnage de 1500 (elles arrivent plus tard) ;
- perruques poudrées, tricornes, hauts-de-forme, crinolines (autres siècles) ;
- épées à garde très élaborée de type rapière sur un personnage antérieur à ~1540 (à vérifier selon le cas) ;
- coiffures et maquillages de style contemporain.

## 5. Choix compatibles avec le rigging

Le rigging automatique fonctionne mieux avec des membres bien dégagés. Pour éviter les régénérations :

- Préférer pourpoint + chausses (hommes) à une longue robe.
- Pour les femmes : jupe jusqu'à mi-mollet ou à la cheville, manches ajustées ou bouffantes mais s'arrêtant au poignet.
- Pas de cape ni de manteau couvrant les bras ; ajouter les capes comme maillages séparés dans Godot si besoin.
- Rien dans les mains : armes au fourreau, bourse à la ceinture. Les objets tenus (épée tirée, torche, livre) se rattachent ensuite dans Godot à l'os de la main.
- Chapeaux et coiffes sont sans danger ; éviter seulement les voiles qui tombent jusqu'aux pieds.

## 6. Modèles de `outfit_en` par archétype

- **Riche marchand** : `dark red wool doublet with slashed sleeves showing the white linen shirt, black wool hose, round-toed leather shoes, dark wool flat cap, knee-length black over-gown open at the front`
- **Noble de cour** : `fitted velvet doublet in deep blue with gold embroidery, short fur-trimmed over-gown, parted silk hose, broad-toed leather shoes, velvet cap with a small feather`
- **Artisan** : `undyed linen shirt with rolled sleeves, brown wool jerkin, grey wool hose, thick leather apron to the knees, plain leather shoes, simple wool cap`
- **Paysanne** : `undyed linen chemise with rolled sleeves, russet wool laced bodice, brown wool skirt ending at mid-calf, white linen coif, plain leather shoes`
- **Bourgeoise aisée** : `dark green wool gown with a squared neckline, detachable sleeves tied with laces over a white linen chemise, skirt ending above the ankles, small headdress with a light veil, leather girdle with a pouch`
- **Lansquenet** : `doublet with heavily slashed and puffed sleeves in red and yellow, slashed knee-length hose, wide flat beret with a large feather, broad round-toed shoes, short sword in a scabbard on a wide belt`
- **Garde ou soldat de ville** : `quilted arming doublet under a leather jerkin, wool hose, sturdy leather boots, simple steel helmet, short sword in a scabbard`
- **Clerc** : `dark wool cassock ending at mid-calf, white linen collar, plain black cap, leather belt with a small book pouch`
