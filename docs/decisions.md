# Décisions

Arbitrages déjà tranchés, pour ne pas les rejouer. Une séance qui veut en changer un ouvre une question dans sa
pull request au lieu de le modifier seule. Les identifiants de sources renvoient à `sources` dans
`data/rome_1626/city.json`.

## En attente

### D1 — Frontière entre histoire et fiction (à trancher avant toute séance de chantier)

Le scénario fait mourir Urbain VIII en 1626 et réunit un conclave. Historiquement, Urbain VIII (baptisé le
5 avril 1568) a 58 ans en 1626 et règne jusqu'au 29 juillet 1644 ; le conclave qui oppose le parti Barberini et
français au parti espagnol est celui du 9 août au 15 septembre 1644 (Innocent X élu).

- **A. Uchronie assumée en 1626** : décor, costumes et institutions fidèles à 1626 ; la mort du pape et le
  conclave sont fictifs et marqués `fiction` ; les personnes réelles à qui l'intrigue prête des actes sont
  remplacées par des personnages inventés. Aucun travail perdu.
- **B. Déplacer à 1644** : intrigue sur le vrai conclave ; Saint-Pierre à refaire dans son état de 1644.
- **C. Rester en 1626 sans conclave** : intrigue sur la Valteline et le traité de Monzón (mars 1626), consécration
  de Saint-Pierre comme sommet ; scénario à réécrire.

Décision : _à remplir par le propriétaire du projet_ (option, date).

### D2 — Lieux hors de la carte (avant la phase 2)

Ghetto, palais Barberini, palais de l'ambassadeur d'Espagne, couvent Sant'Apollinare : étendre la ville au-delà du
Borgo et du rione Ponte, ou les traiter comme des intérieurs atteints par une porte (beaucoup moins coûteux).

Décision : _à remplir_.

### D3 — Machine de référence et cible de performance du rendu

Le rendu photoréaliste (`docs/rendu.md`) se règle sur une machine de référence. Proposition par défaut : le Mac du
propriétaire, **60 images par seconde** au niveau recommandé, budget GPU de 14,5 ms par image, niveau par défaut
« Moyen ». À préciser : modèle du Mac et mémoire, résolution de jeu visée, niveau que le propriétaire veut par défaut
(Moyen, Élevé ou Photo) une fois les mesures de R2 connues.

Décision : _à remplir par le propriétaire_ (machine, cible, niveau par défaut, date).

## Tranchées

### Règles générales

| Id | Décision | Pourquoi |
| --- | --- | --- |
| G1 | Statues et peintures = évocations stylisées, jamais des copies | droits et fidélité : la forme exacte n'est pas reproductible par le code |
| G2 | Le terrain du jeu est à y = 0 : pas de fosse plus profonde que 1,45 m | contrainte technique du monde |
| G3 | Figurants : typologie, jamais des personnes documentées | aucune source sur qui était là tel jour |
| G4 | Personnages fabriqués uniquement sur le Mac (AssetFurnace) | AssetFurnace demande le GPU du Mac |
| G5 | Le rendu photoréaliste ne change jamais le contenu historique : les niveaux de preuve de la vue F3 restent la seule vérité sur ce qui est documenté, et le réalisme visuel ne justifie aucun ajout inventé | un bel éclairage ne rend pas un élément plus vrai |

### Saint-Pierre au 18 novembre 1626 (jour de la consécration)

| Id | Décision | Sources |
| --- | --- | --- |
| S1 | Pas de baldaquin du Bernin (colonnes dévoilées le 29 juin 1627) ; dais provisoire de Paul V porté par quatre anges au-dessus de l'autel de Clément VIII (1594) | spb_altar, lavin_nave |
| S2 | Voûte de la nef blanche (stucs dorés en 1780), niches vides, pas de pavement du Bernin (Innocent X), pas de Chaire (1666), pas de grandes niches à statues dans les piliers de la croisée (1628-1640) | vs_interior, ral_story, lavin_crossing |
| S3 | Cotes : longueur intérieure 186,30 m, transept 137,85 m, nef 25,7 m de large, voûte à 45,5 m, coupole de 42,6 m | spb_measures, spb_tour |
| S4 | Porte de Filarete au portail central (1619), s'ouvre à l'approche ; Porte Sainte murée depuis la fin du jubilé de 1625 | brit_filarete, spb_tour |
| S5 | Confession de Maderno réduite à 1,45 m de profondeur (G2) | spb_confessio |
| S6 | Coupoles des bas-côtés rondes (elles sont ovales) : simplification acceptée | spb_tour |
| S7 | Tombeau de Paul III dans la niche basse du pilier sud-est, avec ses quatre vertus (transféré en 1628) | lavin_crossing, spb_paul3 |
| S8 | Tombeau d'Innocent VIII au deuxième pilier du bas-côté sud, côté intérieur, figures interverties (1621) | spb_innocent, spb_chrono |
| S9 | Saint Pierre de bronze devant le pilier dit de saint Longin, côté nef, sur un socle de marbre (l'albâtre est de 1757) | mbt_peter, spb_peter |
| S10 | La Pietà sur l'autel de la chapelle du Chœur en 1626 (les sources divergent sur la date exacte) | mbt_pieta, spb_choir |
| S11 | Confessionnaux des pénitenciers jésuites (depuis 1569), modèle fermé de Borromée ; nombre, places et langues déduits | jesuits_pen, cath_curia |
| S12 | Tableaux d'autel peints (les mosaïques commencent en 1627) ; pour l'instant des toiles sombres, à remplacer par des évocations peintes | spb_chrono |
| S13 | La Navicella de Giotto au revers de la façade (place déduite) | romanchurches_sp |
| S14 | Sarcophage de Probus comme cuve baptismale (jusqu'en 1694), place déduite | spb_baptistery |

### Scénario : écarts déjà relevés (à appliquer selon D1)

| Élément du scénario | Ce que disent les sources | Piste |
| --- | --- | --- |
| Francesco Barberini, 38 ans | né le 23 septembre 1597 : 29 ans en 1626 ; légat à Paris auprès de Richelieu en 1625, puis en Espagne | corriger l'âge ; la légation est un ressort réel |
| « Nonce d'Espagne », « Nunciatura » | un nonce représente le pape à l'étranger ; l'Espagne a à Rome un ambassadeur, qui loue dès 1622 le palais Monaldeschi | « ambassadeur d'Espagne », un jésuite pour conseiller |
| Palazzo Barberini et ses fresques | terrain acheté en 1625, travaux de 1627 à 1633 ; en 1626 la famille possède le palais ai Giubbonari | rencontre au palais ai Giubbonari |
| Passage souterrain des Thermes | le Passetto di Borgo est un couloir surélevé d'environ 800 m, avec un passage couvert | le vrai Passetto ; caves et dépôt en fiction |
| Cardinaux Ludovisi et Millini | Ludovico Ludovisi, 30 ans en 1626, mort en 1632 ; Giovanni Garzia Mellini, né en 1562, mort en 1629 | cardinaux fictifs |
| « Enregistrer » une rencontre ; pape « démocratique » | anachronismes | écoute cachée ; enjeux reformulés à l'époque |

Sources de ces écarts : [Urbain VIII](https://www.britannica.com/biography/Urban-VIII),
[conclave de 1644](https://en.wikipedia.org/wiki/1644_papal_conclave),
[Francesco Barberini](https://en.wikipedia.org/wiki/Francesco_Barberini_(1597%E2%80%931679)),
[Passetto di Borgo](https://en.wikipedia.org/wiki/Passetto_di_Borgo),
[Palazzo Barberini](https://en.wikipedia.org/wiki/Palazzo_Barberini),
[Palazzo Barberini ai Giubbonari](https://en.wikipedia.org/wiki/Palazzo_Barberini_ai_Giubbonari),
[Palazzo di Spagna](https://en.wikipedia.org/wiki/Palazzo_di_Spagna),
[traité de Monzón](https://en.wikipedia.org/wiki/Treaty_of_Monz%C3%B3n),
[Ludovico Ludovisi](https://en.wikipedia.org/wiki/Ludovico_Ludovisi),
[Giovanni Garzia Mellini](https://en.wikipedia.org/wiki/Giovanni_Garzia_Mellini).
