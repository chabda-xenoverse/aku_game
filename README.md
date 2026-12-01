# Aku — la sorcière de Cotonou

Un rail shooter en 3D, fait avec **Godot 4.7**.
La nuit, une sorcière sur son balai file au-dessus d'une avenue de Cotonou et combat les esprits
qui surgissent du fond de la brume. La caméra est derrière elle.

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

Dans les trois modes : Entrée commence / rejoue, Échap quitte. Les menus se parcourent avec les flèches ou Z / S.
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
| `scripts/enemy.gd`, `spirit.gd`, `boss.gd` | les esprits et le boss | entités Bydos / boss |
| `scripts/city.gd` | l'avenue de Cotonou qui défile vers la caméra | `Starfield` |
| `scripts/hud.gd`, `scripts/hud_*.gd` | le HUD de jeu : un fichier par élément (score, vies, bonus, orbe, bouclier, boss, titres, messages) | `HudWidgets` |

Le décor, la sorcière et les esprits sont de vrais modèles 3D libres de droits (CC0), voir ci-dessous.
Seuls les sorts, les bonus, le balai, le chapeau, le foulard et le monument de l'Étoile Rouge sont construits en code.

## Modèles 3D

Tous viennent de packs CC0 (domaine public) ; les auteurs et les liens sont dans `assets/CREDITS.md`.

| Quoi | Modèle |
|---|---|
| La sorcière | une femme animée (Quaternius), à la **peau foncée**, en **robe wax** (motif de cercles, fait par `shaders/wax.gdshader`). Chapeau pointu noir et or, foulard wax qui flotte, balai à lueur violette, et son **chat noir** aux yeux verts. En vol elle est assise sur le balai ; à pied elle court, le balai dans le dos. Elle mesure 1,72 m sans le chapeau |
| Les feux follets | un crâne flottant, à la lueur verte |
| Les esprits rouges et le boss | des squelettes (guerrier, mage) à la lueur rouge ou bleue |
| La ville | immeubles, voitures, lampadaires (KayKit) et palmiers (Fábio S.C.) ; les fenêtres s'allument la nuit |

Les outils pour retoucher ou vérifier tout ça sont dans `tools/` :

```bash
godot-4 --headless --path . --script res://tools/make_palettes.gd      # refait le masque qui allume les fenêtres
godot-4 --path . --script res://tools/preview_look.gd                  # la sorcière : assise, de côté, de dos, à pied
godot-4 --path . --script res://tools/preview_spirits.gd               # les esprits de face
godot-4 --path . --script res://tools/preview_assets.gd                # tous les modèles côte à côte
godot-4 --path . --resolution 1800x1000 --script res://tools/preview_menu.gd -- capture.png titre 2   # les écrans du menu (commandes, ecran, titre, gameover ou victoire ; mode 0, 1 ou 2)
```

Chaque outil écrit sa capture dans `.godot/shots/` (le Godot installé par snap ne peut écrire que dans le dossier personnel).
Les petits shaders `shaders/ghost.gdshader` et `shaders/city_night.gdshader` gèrent la lueur des esprits et les fenêtres :
l'émission par texture d'un `StandardMaterial3D` éclairait tout en blanc dans ce projet, d'où ces shaders.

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
Il dérive vers la sorcière : vole dedans pour le ramasser (il est attiré quand tu t'en approches).
Le texte flottant au-dessus dit ce que c'est.

| Bonus | Effet | Cumulable |
|---|---|---|
| **Force** (rouge) | +1 dégât par sort, +2 pour le sort chargé | oui, jusqu'à +4 |
| **Boules** (orange) | +1 boule de feu par tir, en éventail | oui, jusqu'à +4 (5 boules) |
| **Vitesse** (bleu) | +15 % de vitesse de vol | oui, jusqu'à +4 |
| **Cadence** (vert) | +25 % de cadence de tir | oui, jusqu'à +4 |
| **Vie** (rose) | +1 vie (5 maximum, sinon +500 points) | — |
| **Bouclier** (violet) | **se garde en réserve** ; on l'active avec **E** (clic droit à la souris) : invincible 6 secondes | non : un seul en réserve (un deuxième rapporte 200 points) |

Les bonus actifs s'affichent sous les vies, avec leur niveau, et le bouclier en bas à droite (voir « Le HUD »). Un bonus déjà au maximum rapporte des points à la place.
Plus la sorcière est puissante, plus le boss a de vie (+30 % par niveau de bonus), pour que le combat reste un défi.
Tous les chiffres sont dans `scripts/config.gd` (chercher « Bonus lâchés par les esprits »).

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
| en haut au centre | la **barre du boss** dans un cadre de bandes wax, avec son nom ; un morceau orange montre les dégâts récents. Dessous, le **titre du niveau**, puis les **messages** (deux au plus) |

Les motifs sont profanes : le wax (les cercles de la robe de la sorcière), la couture pointillée et les aplats des tissus appliqués,
et un filet vert / jaune / rouge, les couleurs pan-africaines du drapeau du Bénin. Les couleurs communes sont dans `scripts/ui_style.gd`.
Pour voir un état difficile à obtenir en jouant (bouclier prêt ou actif, dernière vie, bonus au maximum, boss presque vaincu) :

```bash
godot-4 --path . --resolution 1280x720 --script res://tools/preview_hud.gd -- capture.png reserve 0   # états : debut, reserve, actif, max, boss, boss_bas ; mode 0, 1 ou 2
```

L'interface de `scripts/hud.gd` : `update_stats(score, vies, charge, boss)` à chaque image, `set_power(witch.power)`, `set_shield(en_réserve, secondes, touche)`,
`toast(texte, couleur, genre_de_bonus)` (le genre est facultatif : il ajoute l'icône) et `flash(titre)`. `set_bonuses(texte)` garde l'ancien résumé en texte dans `bonus_summary`.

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
| **Boss vaincu** | neuf explosions de plus en plus fortes autour de lui, puis un grand éclat |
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

## Ajouter une vague

Dans `levels/level1.json` :

```json
{ "time": 12.0, "type": "esprit_rouge", "count": 3, "x": 0.0, "y": 2.0, "pattern": "hover", "formation": "row" }
```

- `time` : seconde d'apparition depuis le début du niveau. Les esprits naissent au fond de l'avenue et mettent environ 6 s à arriver.
- `type` : `feu_follet`, `esprit_rouge` ou `boss`.
- `count` : nombre d'esprits.
- `x` : position gauche/droite, de `-9` à `9`. `y` : hauteur, de `-4` à `7`.
- `pattern` : `linear` (tout droit), `sine` (vague gauche-droite), `zigzag` (haut-bas), `spiral` (en cercle), `hover` (s'arrête devant la sorcière pour tirer, puis fonce).
- `formation` : `column` (l'un derrière l'autre, par défaut) ou `row` (côte à côte).

## Mode test

Le jeu peut jouer tout seul et enregistrer une capture d'écran :

```bash
godot-4 --path . -- --screenshot=$HOME/capture.png --level=2 --time=36 --delay=8
```

`--level` et `--time` démarrent directement à un endroit du jeu (ici, le boss).
`--view=2d` démarre en vue de côté. `--power=3` démarre avec tous les bonus cumulables au niveau 3.
`--drop-all` fait lâcher un bonus à chaque esprit vaincu. `--run` démarre avec la sorcière à pied.
`--no-fire` empêche le pilote automatique de tirer (pour regarder les esprits arriver).

Tests automatiques (ils envoient de vraies pressions de touches ; la dernière ligne doit dire « OK » ou « TOUS LES TESTS PASSENT ») :

```bash
godot-4 --headless --path . --script res://tests/selftest_run.gd          # atterrissage et décollage
godot-4 --headless --path . --script res://tests/selftest_screen_menu.gd  # les menus de départ, le titre, GAME OVER et VICTOIRE
godot-4 --headless --path . --script res://tests/selftest_controls.gd     # ZQSD, flèches, souris, bouclier en réserve
godot-4 --headless --path . --script res://tests/selftest_shield.gd       # le bouclier ramassé puis activé en jeu
godot-4 --headless --path . --script res://tests/selftest_restart.gd 2>&1 | grep -c ERROR   # rejouer : doit afficher 0
```
Le Godot installé par snap ne peut pas écrire dans `/tmp` : enregistre la capture dans ton dossier personnel.
