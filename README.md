# Aku — la sorcière de Cotonou

Un rail shooter en 3D, fait avec **Godot 4.7**.
La nuit, une sorcière sur son balai file au-dessus d'une avenue et combat les esprits qui surgissent
du fond de la brume. La caméra est derrière elle. La campagne traverse six niveaux et cinq villes du
Bénin — Cotonou (niveaux 1 et 2), Porto-Novo, Parakou, Ouidah puis Abomey — chacune avec son ambiance
(ciel, lumières, monument) et son grand esprit, qui attaque selon son propre algorithme (CONT-01/02).

## Lancer le jeu

```bash
godot-4 --path .        # jouer
godot-4 -e              # ouvrir dans l'éditeur
```

Au démarrage, **un premier menu** demande comment tu veux jouer (Haut/Bas pour choisir, Entrée pour valider) :

| Action | Clavier **ZQSD** | Clavier **flèches** | **Souris** |
|---|---|---|---|
| Se déplacer (le balai avance tout seul) | Z Q S D | flèches | la sorcière file vers le curseur |
| Lancer un sort (appui court) ; il annule une boule d'esprit qu'il touche | Entrée | Espace | clic gauche |
| Sort chargé (maintenir 1 s puis relâcher) : 5 dégâts, traverse les esprits | Entrée maintenue | Espace maintenu | clic gauche maintenu |
| Activer le bouclier (quand on en a ramassé un) | E | E | clic droit |
| Changer de vue : 3D (derrière la sorcière) ou 2D (de côté, façon R-Type) | P | P | P |

Dans les trois modes : Entrée commence / rejoue ; **Échap met en pause pendant la partie** (voir « Pause et options ») et quitte depuis les menus de départ et de fin. Les menus se parcourent avec les flèches ou Z / S, **ou à la souris** (survoler une ligne la choisit, un clic gauche la valide, on peut aussi cliquer « Entrée pour commencer / rejouer »).
Après la mort ou la victoire, Entrée ne rejoue qu'au bout de 1,5 s (en mode ZQSD, c'est aussi la touche de tir : on ne veut pas sauter l'écran de fin sans le voir).

Le **second menu** propose trois tailles d'écran : **grande fenêtre** (1800 × 1200), **plein écran** ou **mini fenêtre** (960 × 540).
Si l'écran est trop petit pour la grande fenêtre, elle est réduite pour tenir dedans (le menu affiche la taille réelle).
Les deux choix restent valables quand on rejoue. Les commandes sont dans `scripts/control_scheme.gd`, les tailles d'écran dans
`scripts/config.gd` (`SCREEN_MODES`) et `scripts/screen_mode.gd`.

**À la souris**, la sorcière va vers le curseur : plus il est loin d'elle, plus elle va vite, et elle s'arrête quand il est sur elle
(la souris reste dans la fenêtre pendant la partie). À pied, passer le curseur au-dessus d'elle la fait **sauter** ; le garder en haut
la fait **s'envoler**. Les réglages sont dans `scripts/config.gd` (`MOUSE_*`).

Une manette marche aussi, dans tous les modes : stick gauche pour voler, A pour tirer, B pour le bouclier, Start pour commencer.

## Organisation du code

Le découpage reprend celui de notre R-Type :

| Fichier | Rôle | Équivalent R-Type |
|---|---|---|
| `scripts/config.gd` | tous les réglages (vitesses, vies, cadences) | `GameConfig.hpp` |
| `scripts/control_scheme.gd` | les trois modes de commandes (ZQSD, flèches, souris) | `PlayerControlSystem` (touches) |
| `scripts/screen_mode.gd` | la taille de l'écran choisie au démarrage | — |
| `scripts/menu.gd`, `scripts/menu_*.gd` | les écrans de départ et de fin : commandes, taille de l'écran, titre, GAME OVER, VICTOIRE (voir « Les menus ») | — |
| `scripts/patterns.gd` | trajectoires : `linear`, `sine`, `zigzag`, `spiral`, `hover` | `LinearPattern`, `SinePattern`, `HoverPattern` |
| `levels/*.json` | vagues d'esprits de chaque niveau | `assets/levels/*.json` |
| `scripts/game.gd` | états, niveaux, collisions, santé, score | `LevelSystem`, `CollisionSystem`, `HealthSystem` |
| `scripts/witch.gd` | la sorcière : vol, sorts, charge | `PlayerControlSystem`, `ShootingSystem` |
| `scripts/enemy.gd`, `spirit.gd`, `boss.gd`, `boss_*.gd` | les esprits et les cinq boss (un par ville, `boss.gd` = Cotonou, chaque `boss_*.gd` hérite de lui et change de modèle et d'algorithme) | entités Bydos / boss |
| `scripts/city.gd` | l'avenue qui défile vers la caméra, habillée pour chaque ville (`City.THEMES`, `set_theme`) | `Starfield` |
| `scripts/hud.gd`, `scripts/hud_*.gd` | le HUD de jeu : un fichier par élément (score, vies, bonus, orbe, bouclier, boss, titres, messages) | `HudWidgets` |
| `scripts/settings.gd`, `scripts/records.gd` | les réglages du joueur et le meilleur score (fichiers `user://`) | — |
| `scripts/post_fx.gd`, `scripts/speed_fx.gd`, `scripts/ground_shadow.gd`, `scripts/warmup.gd` | post-traitement plein écran, traits de vitesse et traînée, ombre de la sorcière, pré-chauffage des shaders (voir « L'image ») | — |
| `scripts/pause_input.gd` | écoute Échap et les touches de la pause même quand le jeu est en pause | — |
| `scripts/sfx.gd` | les effets sonores (voir « Sons ») | `AudioSystem` |

Le décor, la sorcière et les esprits sont de vrais modèles 3D libres de droits (CC0), voir ci-dessous.
Seuls les sorts, les bonus, le balai, le chapeau, le foulard et les monuments des cinq villes (tous inventés, pour rester
neutres : l'Étoile Rouge à Cotonou, un baobab à Porto-Novo, une tour-horloge à Parakou, un phare à Ouidah, un pan de mur
royal à Abomey) sont construits en code.

## Modèles 3D

Tous viennent de packs CC0 (domaine public) ; les auteurs et les liens sont dans `assets/CREDITS.md`.

| Quoi | Modèle |
|---|---|
| La sorcière | une femme animée (Quaternius), à la **peau foncée**, en **robe wax** (motif de cercles, fait par `shaders/wax.gdshader`). Chapeau pointu noir et or, foulard wax qui flotte, balai à lueur violette, et son **chat noir** aux yeux verts. En vol elle est penchée sur le balai, les mains sur le manche ; à pied elle court, le balai dans le dos. Elle mesure 1,72 m sans le chapeau |
| Les feux follets | un crâne flottant, à la lueur verte |
| Les esprits rouges et les cinq boss | les mêmes squelettes (guerrier, mage), chacun à sa propre lueur ; Abomey convoque en plus deux petits squelettes-mineurs pour sa garde |
| La ville | immeubles, voitures, lampadaires (KayKit) et palmiers (Fábio S.C.) ; les fenêtres s'allument la nuit |

Les outils pour retoucher ou vérifier tout ça sont dans `tools/` :

```bash
godot-4 --headless --path . --script res://tools/make_palettes.gd      # refait le masque qui allume les fenêtres
godot-4 --path . --script res://tools/preview_look.gd                  # la sorcière : assise, de côté, de dos, à pied
godot-4 --path . --script res://tools/preview_spirits.gd               # les esprits de face
godot-4 --path . --script res://tools/preview_assets.gd                # tous les modèles côte à côte
godot-4 --path . --resolution 1280x720 --script res://tools/perf_probe.gd -- --autoplay --level=1 --time=8 --power=4 --secs=12   # images/s, appels de dessin, saccades (HITCH)
godot-4 --path . --resolution 1800x1000 --script res://tools/preview_menu.gd -- capture.png titre 2   # les écrans du menu (commandes, ecran, titre, gameover ou victoire ; mode 0, 1 ou 2)
```

Chaque outil écrit sa capture dans `.godot/shots/` (le Godot installé par snap ne peut écrire que dans le dossier personnel).
Les petits shaders `shaders/ghost.gdshader` et `shaders/city_night.gdshader` gèrent la lueur des esprits et les fenêtres :
l'émission par texture d'un `StandardMaterial3D` éclairait tout en blanc dans ce projet, d'où ces shaders.

## Sons

Les effets sonores (`scripts/sfx.gd`, fichiers dans `assets/audio/sfx/`) : tir, sort chargé, impact, explosion, mort du
boss, ramassage d'un bonus, bouclier, coup reçu, clic de menu. Chaque appel à `Sfx.play(parent, kind)` crée un
`AudioStreamPlayer` éphémère (il se libère tout seul une fois joué, comme un `FxLife` visuel) : deux sons qui se
chevauchent ne se coupent jamais l'un l'autre. Le réglage « Effets sonores » (menu Options) règle leur volume de 0 à
100 %, et `Sfx.play` ne fait rien sans fenêtre (`--headless`, tests) ni à 0 %.
Pas encore de musique, ni de son propre aux écrans de victoire ou de game over (voir `assets/CREDITS.md`).

## Atterrir, courir et sauter

Quand la sorcière descend près du sol, elle **atterrit toute seule et se met à courir** à pied, son balai sur
l'épaule. Elle tire et bouge à gauche/droite (un peu moins vite qu'en vol), mais ne monte plus ni ne descend.

| Commande (à pied) | Effet |
|---|---|
| Haut (flèche haut, ou Z en mode ZQSD), **une fois** | **sauter** (2,6 m de haut, 0,8 s en l'air) |
| Haut, **deux fois vite** (moins de 0,35 s) | **s'envoler** sur son balai : le premier appui lance un saut, le second la fait décoller |
| Souris : curseur **au-dessus** d'elle | **sauter** ; si on le garde en haut plus de 0,35 s, elle **s'envole** |

Les réglages sont dans `scripts/config.gd` (sections « Atterrissage et course » et « Saut »).

## Obstacles et collisions

La sorcière mesure **1,9 m** (chapeau compris) et une voiture **1,6 m** : les tailles sont réalistes.
Tout ce qui est au sol peut la heurter, et **être percutée fait perdre une vie** (puis 2 secondes d'invincibilité) :

| Obstacle | Hauteur | Où |
|---|---|---|
| voiture | 1,6 m | 4 voies : 2 viennent vers nous, 2 s'éloignent, chacune à sa vitesse |
| benne | 1,3 m | trottoirs |
| buisson | 1,0 m | au milieu de la route |
| banc | 0,55 m | trottoirs |
| poteau, tronc de palmier | jusqu'à 2 m | bord de la route |

Pour les éviter : **sauter par-dessus** (les pieds doivent passer plus haut que l'obstacle), se décaler
(un buisson au milieu, des voies libres entre deux voitures), ou **voler** : en vol, on passe au-dessus de tout.
En vue 2D la profondeur n'existe pas, donc la voie du fond compte comme la seule route : celles proches de la caméra
sont cachées, et elles ne comptent pas pour les collisions.
Test automatique : `godot-4 --headless --path . --script res://tests/selftest_obstacles.gd`.

## Bonus

Les esprits vaincus lâchent parfois un bonus (20 % pour un feu follet, 55 % pour un esprit rouge).
Il dérive tout droit vers la caméra comme le reste de l'avenue, mais ne vient jamais vers la sorcière : il faut
voler jusqu'à sa position pour le ramasser. Le texte flottant au-dessus dit ce que c'est.
Se faire toucher (par une attaque ou un obstacle) fait perdre 1 niveau à chaque bonus cumulable encore actif, en plus d'une vie.

| Bonus | Effet | Cumulable |
|---|---|---|
| **Force** (rouge) | +1 dégât par sort, +2 pour le sort chargé | oui, jusqu'à +4 |
| **Boules** (orange) | +1 boule de feu par tir, en éventail | oui, jusqu'à +4 (5 boules) |
| **Vitesse** (bleu) | +15 % de vitesse de vol | oui, jusqu'à +4 |
| **Cadence** (vert) | +25 % de cadence de tir | oui, jusqu'à +4 |
| **Vie** (rose) | +1 vie (5 maximum, sinon +500 points) | — |
| **Bouclier** (violet) | **se garde en réserve** ; on l'active avec **E** (clic droit à la souris) : invincible 6 secondes | oui, jusqu'à +4 en réserve (un de plus au-delà rapporte 200 points) |
| **Fureur** (rouge vif, boss seulement) | ×10 dégâts pendant 10 s | non : ramasser un deuxième relance les 10 s à plein |

Les bonus actifs s'affichent sous les vies, avec leur niveau, et le bouclier en bas à droite (voir « Le HUD »). Un bonus déjà au maximum rapporte des points à la place.
Plus la sorcière est puissante, plus le boss a de vie (+30 % par niveau de bonus), pour que le combat reste un défi.
La difficulté grimpe aussi avec la campagne (CONT-03) : à chaque niveau, la vie de tous les ennemis (esprits et boss)
double par rapport au niveau précédent (`GameConfig.LEVEL_DIFFICULTY_MULT`, voir `level_health_scale`).
Tous les chiffres sont dans `scripts/config.gd` (chercher « Bonus lâchés par les esprits »).

### Fureur et phase 2 des boss (CONT-05)

Pendant un combat de boss, un bonus **Fureur** (rouge vif, jamais lâché par un simple esprit) tombe à intervalles de
vie réguliers : au total 3 fois pour le premier boss (Cotonou), puis le double à chaque boss suivant (6, 12, 24,
48 pour Abomey). Le ramasser multiplie par ×10 les dégâts de tous les sorts (normal et chargé) pendant 10 secondes.

Sous les deux tiers de sa vie, un boss entre pour de bon en **phase 2** : ses cadences d'attaque doublent (tir,
faisceau d'Ouidah, charge de Parakou, garde d'Abomey) et il tire en plus des **missiles** qui corrigent leur
trajectoire vers la sorcière (plus lents qu'une boule normale, mais il faut vraiment s'en écarter). Voir
`scripts/boss.gd` (`stat_mult`, `_enter_phase2`, `_update_fureur_drops`) et les constantes `FUREUR_*`/`PHASE2_*`/
`MISSILE_*` de `scripts/config.gd`.

## Pause et options

**Échap** pendant la partie met le jeu en pause (le temps, la sorcière et les esprits sont figés ; perdre le focus de la fenêtre met aussi en pause). Le menu de pause propose :
*Reprendre*, *Commandes* (changer de mode sans relancer), *Taille de l'écran*, *Options* et *Quitter* ; Échap revient en arrière, ou reprend depuis le menu principal.
Depuis l'écran titre, la touche **O** ouvre les mêmes options. Chaque ligne se change avec ← / → (ou Entrée / clic : valeur suivante), tout de suite et pour toujours
(`user://aku_settings.cfg`, voir `scripts/settings.gd`) :

| Option | Valeurs | Effet |
|---|---|---|
| Qualité | Basse / Normale / Haute | Basse : sans post-traitement ni effets de vitesse ; Haute : ombres de la lune sur les façades et anticrénelage 2× (≈ −28 % d'images/s en OpenGL) |
| Secousse de la caméra | 0 à 100 % | force des tremblements |
| Réduire les flashs | Non / Oui | éclairs et explosions moins forts, plus d'éclair blanc quand on est touchée, bords rouges ÷ 3 |
| Réduire les mouvements | Non / Oui | plus de hit-stop, de ralenti, de traits de vitesse, de flou, de roulis ni d'élargissement du champ ; secousse à 30 % |
| Taille de l'interface | 100 / 125 / 150 % | agrandit les plaques du HUD autour de leur coin |
| Contraste élevé | Non / Oui | plaques presque opaques à bord blanc, halo blanc autour des boules ennemies |
| Visée assistée | Non / Oui | les sorts se courbent un peu vers l'ennemi le plus proche de leur trajectoire |
| Vitesse du jeu | 80 / 90 / 100 % | ralentit tout le jeu |
| Vibration de la manette | Oui / Non | vibration quand on perd une vie |
| Effets sonores | 0 à 100 % | volume des sons de tir, impact, explosion, bonus, bouclier, coup reçu et menu (voir « Sons ») |

Les écrans de fin affichent le niveau atteint, les esprits vaincus et le **meilleur score** (`user://aku_best.cfg`) avec une bannière « Nouveau record ! » ; la victoire donne un rang de 1 à 3 chapeaux selon les vies restantes.
Entre deux niveaux, un **bilan** (esprits vaincus, vies perdues, +1000 points sans coup reçu) reste 2,5 s, puis une bande de wax traverse l'écran.
Les bonus ramassés envolent leur icône vers le HUD ; à partir de trois bonus (ou dans une fenêtre de moins de 1000 px) ils s'affichent en une rangée compacte d'icônes.

## Les menus

Les écrans de départ et de fin (commandes, taille de l'écran, titre, GAME OVER, VICTOIRE) sont dans `scripts/menu.gd` (classe `Menu`, au-dessus du HUD ;
le HUD de jeu est caché pendant ces écrans). Tout est dessiné en code, sans image ni police, avec des motifs **profanes** : pas de divinités,
d'objets cérémoniels ni de symboles sacrés, et aucun mot en langue locale (tout est en français). La ville 3D reste visible derrière un voile léger.

| Idée | Où | Ce que ça montre |
|---|---|---|
| Le logo | `scripts/menu_logo.gd` | « AKU » en lettres peintes comme sur une enseigne ; le A est un chapeau pointu (bande et rebord noir et or), les jambages sont semés de cercles de wax |
| Le cadre | `scripts/menu_frame.gd` | un panneau de terre sombre (les bas-reliefs du palais royal d'Abomey sont faits de terre et de pigments), une frise de triangles et une couture en pointillés (bords et coutures des appliqués) |
| Les bandes | `shaders/menu_wax_band.gdshader` | deux rangées de cercles de wax, en haut et en bas, avec un filet vert / jaune / rouge (couleurs du drapeau du Bénin, en simple filet) |
| L'ambiance | `shaders/menu_backdrop.gdshader` | un voile de nuit plus clair au centre, des lueurs (lucioles, lampes de rue) qui montent ; rouge sombre au GAME OVER, doré et plus lumineux à la VICTOIRE |
| Le marqueur | `scripts/menu_disc.gd` | un disque de wax qui respire, avec des points qui tournent, sur la ligne choisie |

L'interface de `Menu` ressemble à celle de `Hud` : `show_menu(titre, phrase, choix, ligne, commandes)` (« AKU » devient le logo ; une étiquette par commande,
séparées par trois espaces), `show_title(accroche, commandes, invite)`, `show_message(titre, texte)`, `show_game_over(cause, score, délai)`,
`show_victory(score, délai)` et `hide_message()`. `menu.screen` dit quel écran est affiché (`menu`, `title`, `game_over`, `victory`) et `menu.selected` quelle ligne est choisie.
Les couleurs viennent de `scripts/ui_style.gd` (constantes `MENU_*` ajoutées). Pour voir un écran :

```bash
godot-4 --path . --resolution 1280x720 --script res://tools/preview_menu.gd -- capture.png gameover   # écrans : commandes, ecran, titre, gameover, victoire ; puis mode 0, 1 ou 2 et ligne choisie
```

## Le HUD

Tout est dessiné en code (`scripts/hud_*.gd`, `shaders/hud_*.gdshader`), sans image, et reste **sur les bords** : le centre de l'écran et le viseur restent libres.
Les éléments sont ancrés aux coins, donc lisibles de 960 × 540 à 1800 × 1000.

| Où | Quoi |
|---|---|
| en haut à gauche | le **score** (chiffres qui défilent) ; dessous les **vies** en petits chapeaux de sorcière (5 places, les vides sont en creux, la dernière clignote en rouge) ; dessous les **bonus** de puissance : une icône, des pastilles de niveau et « +N » (ou « MAX ») |
| en bas à gauche | l'**orbe du sort chargé** : elle se remplit pendant qu'on maintient le tir, pulse et dit « PRÊT ! » |
| en bas à droite | le **bouclier** : en réserve (médaillon qui pulse + la touche, « E » ou « Clic droit »), puis actif (anneau qui se vide, secondes restantes, clignote à la fin) |
| en haut au centre | la **barre du boss** dans un cadre de bandes wax, avec son nom ; un morceau orange montre les dégâts récents. Dessous (ou tout en haut s'il n'y a pas de boss), le **titre du niveau**, une plaque compacte de 2 s |
| en bas au centre | les **messages** (bonus ramassé, atterrissage, choc : deux au plus, un seul pendant le boss), en plaques de 20 px qui ne recouvrent plus la zone du boss |

Les motifs sont profanes : le wax (les cercles de la robe de la sorcière), la couture pointillée et les aplats des tissus appliqués,
et un filet vert / jaune / rouge, les couleurs pan-africaines du drapeau du Bénin. Les couleurs communes sont dans `scripts/ui_style.gd`.
Pour voir un état difficile à obtenir en jouant (bouclier prêt ou actif, dernière vie, bonus au maximum, boss presque vaincu) :

```bash
godot-4 --path . --resolution 1280x720 --script res://tools/preview_hud.gd -- capture.png reserve 0   # états : debut, reserve, actif, max, boss, boss_bas ; mode 0, 1 ou 2
```

L'interface de `scripts/hud.gd` : `update_stats(score, vies, charge, boss)` à chaque image, `set_power(witch.power)`, `set_shield(en_réserve, secondes, touche)`,
`toast(texte, couleur, genre_de_bonus)` (le genre est facultatif : il ajoute l'icône) et `flash(titre)`. `set_bonuses(texte)` garde l'ancien résumé en texte dans `bonus_summary`.

## L'image : la nuit, le post-traitement, la lumière

Tout est fait en code et en shaders, valable en rendu Compatibility (OpenGL) comme en Forward+.

| Quoi | Où | Ce que ça fait |
|---|---|---|
| Étalonnage de nuit | `City._build_environment`, `shaders/city_night.gdshader` | contraste un peu plus fort, couleurs moins saturées, façades assombries et bleuies, brume plus proche et plus violette, bloom plus net : les lampadaires et les fenêtres ressortent |
| Post-traitement | `scripts/post_fx.gd`, `shaders/post_fx.gdshader` | un seul shader plein écran **sous** le HUD et les menus : vignette, aberration chromatique légère, grain d'un 255e contre les bandes du ciel ; il porte aussi (par uniforms) les bords rouges de dégâts, le flou de vitesse, l'éclair, la désaturation et l'onde de choc. Coupé en qualité 1 |
| Ciel | `City._build_sky`, `shaders/sky_*.gdshader` | lune avec « mers » et halo, étoiles de plusieurs teintes qui scintillent, dôme de lumière orangé derrière les toits |
| Route | `shaders/street_pool.gdshader`, `shaders/road_asphalt.gdshader` | une flaque de lumière chaude et un reflet allongé sous chaque lampadaire ; asphalte bleuté au bruit doux qui défile avec la ville |
| Ombre de la sorcière | `scripts/ground_shadow.gd` | une tache sombre sur la route, portée **vers l'avant** (la caméra est trop près pour voir le point juste en dessous) ; elle s'étale et pâlit quand la sorcière monte |
| Contour | `shaders/outline.gdshader`, `WitchLook.outline()` | fin liseré chaud autour de la peau, des cheveux, des chaussures et du chapeau, plus une lumière de bord froide : la silhouette se détache des façades sombres |
| Boules des esprits | `Shot._build_curse` | halo sombre, cœur blanc-vert, quatre pointes qui tournent, taille minimale à distance et disparition tout près de la caméra |
| Pré-chauffage | `scripts/warmup.gd` | au lancement, sous un rideau noir de quelques images, tous les effets, sorts, esprits, bonus et éléments du HUD sont dessinés une fois : le rendu OpenGL compile ses shaders à la première apparition (saccades de 50 à 500 ms sinon) |
| Réglages | `scripts/settings.gd` | `Settings` : secousse, flashs, mouvement, qualité, taille et contraste du HUD, visée assistée, vitesse, conseils déjà vus ; lus dans `user://aku_settings.cfg` (rien n'est lu sans fenêtre ni en mode capture) |

## Le toucher : inertie, caméra, retours

La sorcière a de l'**inertie** : elle atteint sa vitesse en ≈ 0,14 s et s'arrête en ≈ 0,11 s (`GameConfig.ACCEL`, `DECEL`). Elle n'atterrit que si elle reste sous le
seuil 0,15 s (`LAND_DELAY`) ; un appui sur « haut » juste avant de toucher le sol déclenche quand même le saut.

| Quand | Ce qu'on voit | Où |
|---|---|---|
| sort chargé prêt, vitesse, sort chargé tiré | le champ de la caméra s'élargit puis revient ; la caméra reprend 12 % du roulis de la sorcière et regarde un peu en avance | `Game._follow_camera`, `GameConfig.FOV_*` |
| un coup reçu | bords rouges qui s'éteignent en 0,45 s, aberration ×3 (0,15 s), éclair blanc de 40 ms, caméra poussée dans le sens du coup, hit-stop de 90 ms, vibration de la manette ; à 1 vie : bords rouges doux qui pulsent, cadre des vies qui tremble, message « DERNIÈRE VIE ! » | `PostFx.hurt`, `set_low_life` |
| la mort | ralenti à 35 % pendant 0,8 s et image qui se grise derrière l'écran GAME OVER | `Game.slowmo`, `PostFx.start_death` |
| un esprit vaincu | son score flotte à l'endroit du kill ; hit-stop de 50 ms pour un esprit rouge ; un sort chargé qui touche arrête le temps 70 ms | `HudPopups`, `Game.hitstop` |
| un sort touche | petite croix blanche sur le viseur | `HudAim` |
| un ennemi dans la ligne de tir | le viseur passe au blanc chaud et un crochet entoure l'ennemi ; pendant la charge, un anneau se resserre autour du viseur | `Game._update_aim` |
| un esprit à moins de 12 m | un arc rouge autour du viseur | `HudAim` |
| un tir ennemi hors de vue qui va te toucher | un chevron au bord de l'écran ; de petits triangles en haut pour les esprits qui arrivent | `HudThreats` |
| un tir ennemi sur le bouclier | il est arrêté, avec un anneau bleu | `Game._absorb_shots` |
| deux sorts qui s'annulent | « +10 » (et 10 points) | `GameConfig.CLASH_SCORE` |
| vitesse | traits de vitesse, léger flou radial et traînée violette du balai (coupés par « Mouvements réduits ») | `SpeedFx` |

Le hit-stop (`GameConfig.HITSTOP_*`) ne dure jamais plus de 120 ms, ne se cumule pas, n'existe pas dans les menus, et `Engine.time_scale` revient toujours à la vitesse normale
(y compris quand on rejoue). Les réglages `Settings.shake`, `reduce_motion`, `reduce_flashes` et `aim_assist` (visée assistée : les sorts se courbent de 5°/s vers l'ennemi le plus proche)
s'appliquent déjà ; leur écran d'options arrive au lot suivant.

## La sorcière : posture et gestes

En vol elle n'est plus « assise sur une chaise » : le buste est penché vers l'avant (≈ 14°), les mains tiennent le manche, les genoux sont pliés et les pieds posés sur le balai
(`scripts/witch_pose.gd` : un petit solveur à deux os maison, qui travaille en coordonnées du monde parce que le squelette FBX est à l'échelle ×100). Le balai relève sa proue de 8° et ses brins sont plus petits ;
le chat noir (vraiment noir, yeux verts plus gros) est assis sur les brins. Elle porte des boucles d'oreilles dorées et des tresses sous le chapeau (en code, sans asset).

| Quand | Ce qu'on voit | Où |
|---|---|---|
| elle se déplace | roulis à ressort (≈ 33° au virage maximum, retombe en moins d'une demi-seconde), lacet, buste qui se penche à l'opposé du roulis, chapeau qui se penche (la pointe en retard), bout du foulard qui reste en arrière | `Witch._update_banking`, `_update_actions` |
| un sort | le balai et les mains reculent, le chapeau sursaute, le chat se baisse ; sort chargé : recul plus fort | `Witch._recoil` |
| elle charge | le buste se penche encore, le foulard ondule davantage | `WitchPose.lean` |
| le bouclier s'active | les bras s'écartent 0,25 s | `Witch._spread_t` |
| un choc en vol | un tonneau complet, des étincelles rouges, le chat fait le dos rond (la caméra ne roule pas avec) | `Witch.hurt` |
| la mort | elle tourbillonne et tombe 0,6 s derrière l'écran GAME OVER, puis disparaît | `Witch.die` |
| à pied | la caméra est un peu plus basse (on voit ses pieds), le tir joue le geste de lancer, l'atterrissage soulève de la poussière rouge et l'écrase un instant, le conseil de saut n'apparaît que les deux premières fois | `Game._follow_camera`, `Effects.dust` |

Pour la regarder : `godot-4 --path . --script res://tools/preview_look.gd` (vues de côté, de dos, de trois quarts, à pied).

## Vue 2D (touche P)

La caméra glisse sur le côté et le jeu devient un shoot'em up classique : les esprits arrivent de la
droite, **←/→ font avancer et reculer** la sorcière, ↑/↓ la montent et la descendent.
La profondeur n'existe plus : les collisions et la visée l'ignorent (un esprit placé à `x = 4`
reste touchable). Les trajectoires `sine` et `spiral` bougent en partie dans la profondeur,
elles paraissent donc plus calmes en 2D. On peut changer de vue à tout moment, même en plein combat.

## Les effets des attaques

Tout est fabriqué en code (aucune image) avec les shaders `shaders/fx_*.gdshader` et `scripts/effects.gd`.
Les effets s'additionnent à l'image et dépassent la luminosité maximale, donc la lueur (bloom) de la ville les fait briller.

| Quoi | Effet |
|---|---|
| **Sort de la sorcière** | une goutte de flamme qui vibre (blanc chaud au cœur, orange puis rouge sur les bords) avec sa traîne, un halo, et une vraie lumière qui éclaire la rue |
| **Sort chargé** | une grosse boule d'énergie rose et blanche qui crache des braises sur sa trajectoire ; l'orbe de charge devant la sorcière a le même aspect |
| **Boule d'esprit** | une boule violette qui crépite |
| **Départ d'un sort** | un éclair et des étincelles au bout du balai |
| **Sort qui touche un esprit** | éclair blanc, anneau, étincelles renvoyées vers la caméra, et l'esprit s'illumine un instant |
| **Esprit vaincu** | éclair, boule de feu qui bouillonne puis se dissout, onde de choc, étincelles qui retombent, braises, fumée, et un flash de lumière sur les façades |
| **Boss vaincu** | neuf explosions de plus en plus fortes autour de lui (une toutes les 0,34 s, soit moins de 3 éclairs par seconde), puis un grand éclat joué au ralenti |
| **Deux sorts qui s'annulent** | un éclat et une petite onde |
| **Bonus ramassé** | une onde douce et des étincelles qui montent |
| **Bouclier** | une bulle qui brille sur les bords, avec de l'énergie qui circule, et une onde à l'activation |
| **Secousse de la caméra** | sort chargé, esprit vaincu, coup reçu, mort du boss (`GameConfig.SHAKE_*`) |

Pour les regarder dans une vraie fenêtre (un scénario, plusieurs captures à des instants précis) :

```bash
godot-4 --path . --resolution 1280x720 --script res://tools/preview_fx.gd -- /home/shabda/aku_game/.godot/shots/fx explosion
# scénarios : tirs | charge | impact | explosion | grosse | boss | bouclier | jeu    (ajouter « pres » : caméra de près)
godot-4 --headless --path . --script res://tests/selftest_effects.gd   # les effets se fabriquent et se détruisent tout seuls
```

## Ajouter un niveau ou une vague

Chaque fichier de `levels/*.json` (listés dans `GameConfig.LEVELS`, dans l'ordre de la campagne) a un `"name"`, une `"city"`
(une clé de `City.THEMES` : `cotonou`, `porto_novo`, `parakou`, `ouidah` ou `abomey`) et ses `"waves"`. Dans `levels/level1.json` :

```json
{ "time": 12.0, "type": "esprit_rouge", "count": 3, "x": 0.0, "y": 2.0, "pattern": "hover", "formation": "row" }
```

- `time` : seconde d'apparition depuis le début du niveau. Les esprits naissent au fond de l'avenue et mettent environ 6 s à arriver.
- `type` : `feu_follet`, `esprit_rouge` ou `boss`.
- `count` : nombre d'esprits.
- `x` : position gauche/droite, de `-9` à `9`. `y` : hauteur, de `-4` à `7`.
- `pattern` : `linear` (tout droit), `sine` (vague gauche-droite), `zigzag` (haut-bas), `spiral` (en cercle), `hover` (s'arrête devant la sorcière pour tirer, puis fonce).
- `formation` : `column` (l'un derrière l'autre, par défaut) ou `row` (côte à côte).

Une vague `"boss"` est toujours la dernière du niveau, et porte en plus un champ `"boss"` (une clé de `GameConfig.BOSS_DATA` et de
`game.gd` : `BOSS_CLASSES`) qui choisit son nom, sa vie, sa taille, son modèle et son algorithme d'attaque :

```json
{ "time": 38.0, "type": "boss", "count": 1, "x": 0.0, "y": 2.0, "pattern": "hover", "boss": "porto_novo" }
```

## Mode test

Le jeu peut jouer tout seul et enregistrer une capture d'écran :

```bash
godot-4 --path . -- --screenshot=$HOME/capture.png --level=2 --time=31 --delay=7
```

`--level` et `--time` démarrent directement à un endroit du jeu (ici, le boss de Cotonou : il arrive à **32 s** du niveau 2,
donc `--time=31`). Avec `--level=6 --time=50`, la vague du boss d'Abomey (dernier niveau) est sautée et on tombe directement
sur VICTOIRE.
`--quality=1|2|3` force la qualité (1 : sans post-traitement ; 2 : normal ; 3 : haut), pour comparer ou mesurer.
Le jeu choisit lui-même son moteur de rendu (Forward+ si la carte graphique gère Vulkan, sinon Compatibility/OpenGL) ;
pour forcer le rendu OpenGL, qui est le plus exigeant pour les effets : `godot-4 --rendering-method gl_compatibility --path . ...`.
`--view=2d` démarre en vue de côté. `--power=3` démarre avec tous les bonus cumulables au niveau 3.
`--drop-all` fait lâcher un bonus à chaque esprit vaincu. `--run` démarre avec la sorcière à pied.
`--no-fire` empêche le pilote automatique de tirer (pour regarder les esprits arriver).

Tests automatiques (ils envoient de vraies pressions de touches ; la dernière ligne doit dire « OK » ou « TOUS LES TESTS PASSENT ») :

```bash
godot-4 --headless --path . --script res://tests/selftest_run.gd          # atterrissage et décollage
godot-4 --headless --path . --script res://tests/selftest_screen_menu.gd  # les menus de départ, le titre, GAME OVER et VICTOIRE
godot-4 --headless --path . --script res://tests/selftest_controls.gd     # ZQSD, flèches, souris, bouclier en réserve
godot-4 --headless --path . --script res://tests/selftest_shield.gd       # le bouclier ramassé puis activé en jeu
godot-4 --headless --path . --script res://tests/selftest_effects.gd      # les effets se fabriquent et se détruisent tout seuls
godot-4 --headless --path . --script res://tests/selftest_obstacles.gd    # collisions, saut
godot-4 --headless --path . --script res://tests/selftest_hud_fit.gd      # chaque texte du HUD tient dans sa place (trois modes de commandes)
godot-4 --headless --path . --script res://tests/selftest_settings.gd     # les réglages du joueur (lecture, écriture, bornes)
godot-4 --headless --path . --script res://tests/selftest_feel.gd         # inertie, atterrissage, hit-stop, caméra, dégâts, scores flottants
godot-4 --headless --path . --script res://tests/selftest_pause.gd        # Échap = pause, options, reprise, perte du focus
godot-4 --headless --path . --script res://tests/selftest_menu_mouse.gd   # la souris dans les menus (survol, clic)
godot-4 --headless --path . --script res://tests/selftest_levels.gd       # les niveaux JSON (types, dates, ville et boss connus, un par niveau)
godot-4 --headless --path . --script res://tests/selftest_endings.gd      # bilan de niveau, écrans de fin, record, rang
godot-4 --headless --path . --script res://tests/selftest_pose.gd         # posture de vol, roulis, tonneau, mort, geste de lancer
godot-4 --headless --path . --script res://tests/selftest_restart.gd 2>&1 | grep -c ERROR   # rejouer : doit afficher 0
```
Le Godot installé par snap ne peut pas écrire dans `/tmp` : enregistre la capture dans ton dossier personnel.
