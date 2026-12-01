# Aku — rapport d'amélioration (agent n°1, recherche et audit)

Date de l'audit : 2026-12-01. Jeu audité : `/home/shabda/aku_game` (Godot 4.7.2, GDScript, rendu **OpenGL Compatibility** sur cette machine : Mesa Intel RPL-P, pas de Vulkan).
Ce document est écrit pour l'agent n°2 (qui implémente sans connaître le projet) et l'agent n°3 (qui juge avec ce document comme grille).
Rien n'a été modifié dans le jeu. Seuls ce rapport (`docs/`) et des captures / outils de mesure (`.godot/shots/`, dossier ignoré par git) ont été créés.

Table des matières : 1. Résumé et état actuel · 2. Contexte technique · 3. Les améliorations (60) · 4. Plan en lots · 5. À ne PAS faire · 6. Pistes non retenues · 7. Sources.

---

## 1. Résumé exécutif

1. Le jeu est déjà **solide et cohérent** : menus très soignés (wax, appliqué, filet tricolore), HUD thématique lisible de 960×540 à 1800×1000, effets d'attaque additifs avec bloom, 6 tests headless + 1 contrôle d'erreurs au rechargement, tous verts, 190+ images/s en Compatibility.
2. Le plus gros écart avec un « vrai » rail shooter n'est **pas le rendu des menus** mais : (a) l'**ambiance de nuit** encore « jour bleuté » (façades saturées, ciel noir plat, lune sans halo, route sans lumière), (b) la **sorcière vue de dos** (posture « assise sur une chaise », silhouette sombre sur façades sombres, balai énorme au premier plan), (c) les **ennemis** (aucune télégraphie, mort instantanée, rouges peu lisibles), (d) le **retour d'information** (pas de hit-stop, pas de vignette de dégâts, pas de score flottant, pas de pause, pas d'options), (e) la **durée** (≈ 1 min 30 de jeu au total).
3. Mesuré en vrai dans une fenêtre 1280×720 (vsync coupé) : 194 à 209 images/s en moyenne, p99 = 10 à 11 ms ; mais **des saccades de 45 à 133 ms à la première apparition de chaque effet** (pas d'ubershader en Compatibility, documenté par Godot) : à corriger par un pré-chauffage.
4. Techniques **vérifiées dans cette machine en Compatibility** (captures `rapport_exp_*.png`) : étalonnage (`Environment.adjustment_*`), post-traitement plein écran (ColorRect + `hint_screen_texture` : vignette, aberration chromatique), ombres de lumière directionnelle, ombre « tache » sous la sorcière, halo de lune, flaques de lumière sous les lampadaires. Coût mesuré de l'ensemble : −28 % d'images/s (211 → 152 à 720p) ; les ombres directionnelles seules coûtent −26 %, tout le reste −4 à −8 % chacun.
5. **Ne marche pas / à éviter en Compatibility** : Decal, brouillard volumétrique, SSR/SSAO/SDFGI, CompositorEffect (Forward+ seulement) ; une « route mouillée » par simple spéculaire n'a **aucun effet visible** (`rapport_exp_wet.png`) : utiliser des quads additifs.
6. Bogues trouvés : étiquette « BOUCLIER ACTIF » tronquée (« ACTI », `rapport_hud_actif.png`) ; la pile de plaques du haut (barre du boss + titre + 2 messages) recouvre la zone où apparaît le boss (`rapport_hud_boss_bas.png`) ; l'exemple du README `--level=2 --time=36` saute le boss (il apparaît à 32 s) et affiche directement VICTOIRE (`rapport_boss.png`, `rapport_boss_b.png`) ; à pied les pieds sont coupés par le bas de l'écran (`rapport_run.png`) ; aucune souris dans les menus ; Échap quitte sans pause ; on ne peut plus changer de commandes après le premier menu.
7. Les 5 plus gros gains attendus : **GFX-01/02/04/05** (ambiance nocturne, 1 passe), **TEC-01** (fin des saccades), **JEU-02/FX-02/FX-03** (caméra, vignette de dégâts, hit-stop), **SOR-01/SOR-02** (posture et silhouette), **ENN-01/ENN-04/ENN-08** (télégraphie, mort par dissolution, boss à phases).
8. **60 améliorations** réparties : Graphisme 8 · Sorcière 8 · Ennemis et boss 8 · Effets 6 · HUD 8 · Menus 5 · Interactions 8 · Technique 4 · Authenticité 5. Plus une liste audio (non appliquée dans cette passe).
9. Le plan en **7 lots** commence par un lot 1 (≈ 1 journée) qui change radicalement l'image sans toucher au gameplay.
10. Garde-fous : respect culturel (motifs profanes seulement, pas de vodun, pas de mots fon/yoruba/goun, **ne pas lier la sorcellerie à la religion ni aux accusations réelles de sorcellerie**), tests existants intacts, pas de commit.

### État actuel — ce qui est déjà bon

- **Menus** (`rapport_menu_commandes.png`, `rapport_menu_ecran.png`, `rapport_menu_titre.png`, `rapport_menu_gameover.png`, `rapport_boss.png` pour VICTOIRE) : logo « AKU » peint avec un chapeau en A, bandes de wax haut et bas, cadre en terre avec frise de triangles, étiquettes de commandes, marqueur disque-wax, voile qui change d'humeur (rouge au GAME OVER, doré à la VICTOIRE). Rien à refaire, seulement à compléter (souris, pause, options).
- **HUD** (`rapport_vol_n1.png`, `rapport_960.png`, `rapport_1800.png`, `rapport_hud_actif.png`) : bords seulement, centre libre, mise à l'échelle correcte (stretch `canvas_items`, ancres), icônes de bonus distinctes par FORME (pas seulement par couleur), score qui défile, vies en chapeaux, orbe de charge en verre, barre du boss avec morceau « dégâts récents ».
- **Effets** (`rapport_fx_*.png`) : explosion à étages (éclair, boule de feu à shader bruité, onde, étincelles, braises, fumée, lumière sur les façades), sorts avec traîne, bouclier à fresnel, secousse de caméra par « trauma au carré ». Tout est en code, sans image.
- **Ville** (`rapport_vol_n1.png`) : modèles CC0 KayKit, fenêtres allumées par masque d'émission, lampadaires avec vraie lumière, palmiers, voitures sur 4 voies, obstacles au sol, monument de l'Étoile Rouge au fond (étoile rouge visible).
- **Sorcière** (`rapport_look_*.png`) : peau foncée, robe wax en cercles, chapeau noir et or, foulard wax ondulant, chat noir aux yeux verts, balai ; animation de course, saut, choc.
- **Code** : très commenté en français, config centralisée (`GameConfig`), couleurs dans `UiStyle`, 6 tests headless + outils de prévisualisation.

### État actuel — ce qui l'est moins (détails dans les fiches)

- Image : nuit peu convaincante, lune plate, route sans lumière, façades trop saturées, vue 2D illisible (`rapport_2d.png` : un mur de façades derrière une sorcière minuscule).
- Sorcière : de côté elle est assise « comme sur une chaise » bras le long du corps et jambes pendantes (`rapport_look_vol_cote.png`) ; de dos, chapeau marine + peau foncée sur façades sombres = silhouette perdue, le balai (brins orange) occupe le bas de l'écran (`rapport_vol_n1.png`), le chat est un bloc brun qui masque la robe (`rapport_aa_compare.png`, vignette de gauche).
- Ennemis : minuscules et noyés dans la brume à 60–130 m (`rapport_esprits_a.png`, `rapport_esprits_b.png`), esprit rouge brun-rouge boueux (`rapport_esprits.png`), aucun signe avant de tirer, disparition instantanée, boss qui porte un chapeau de sorcier comme l'héroïne (`rapport_boss_a.png`), combat de boss très court (tué en moins de ~10 s par le pilote automatique à puissance 2).
- Interactions : mouvement instantané (aucune inertie), caméra à FOV fixe, pas de hit-stop ni de flash de dégâts, aucun message flottant de score, pas de didacticiel, ≈ 36 s (niveau 1) + ≈ 50 s (niveau 2).

### Mesures de performance (fenêtre réelle, vsync coupé, Intel RPL-P, Compatibility)

Outil de mesure fourni : `/home/shabda/aku_game/.godot/shots/rapport_mesure.gd` (voir §2.5). Moyennes sur 12 à 20 s après démarrage.

| Scénario (1280×720) | images/s | p95 / p99 / pire (ms) | objets dessinés moy (max) | appels de dessin moy (max) | nœuds | OmniLight3D visibles |
|---|---|---|---|---|---|---|
| `--level=1 --time=8 --power=0` | 209 | 7,5 / 10,0 / 62,9 | 3149 (5300) | 1594 (1626) | 2262 | 37 |
| `--level=1 --time=8 --power=4` | 194 | 7,0 / 11,1 / 90,5 | 3797 (5824) | 2016 (2106) | 2369 | 38 |
| boss `--level=2 --time=31 --power=4` | 174 | 8,2 / 11,6 / 21,4 | 4493 (6523) | 1993 (2057) | 2344 | 39 |
| 1800×1000 `--power=4` (base) | 155 | — | 3372 | 1974 | — | — |

- **Objectif « 60 images/s minimum avec `--power=4` » : atteint avec une grande marge** (194 images/s, p99 11 ms ≈ 90 images/s).
- Saccades de **première apparition** (`HITCH`, niveau 1 depuis t=0, `--power=1`, 20 s) : 133 ms (t=0,13 s), 67, 33, 49 ms (premier ennemi, t=1,6 s), 44 ms (t=10,8 s), 49 ms (t=12,0 s), 59 ms (t=16,1 s). En prévisualisation d'effets, la première explosion met ≈ 500 ms (« 2 images/s » dans `preview_fx`, 3 images/s pour la mort du boss). Cause documentée : Compatibility n'a ni ubershader ni précompilation de pipelines (doc Godot « Reducing stutter from shader (pipeline) compilations »).
- **Coût mesuré des propositions** (script d'expériences `rapport_exp.gd`, 720p, `--power=4`, base = 211 images/s ; ce script n'est pas comparable en valeur absolue au tableau ci-dessus, seuls les écarts comptent) : étalonnage 0 % · vignette + aberration 194 (−8 %) · flaques de lumière 203 (−4 %) · halo de lune 201 (−5 %) · **ombres directionnelles 156 (−26 %)** · MSAA 4× 160 (−24 %) · tout (étalonnage + vignette + ombres + flaques + lune) 152 (−28 %). À 1800×1000 : base 155 → tout 114 (−26 %), MSAA 4× 105 (−32 %). Marge confortable ici, mais prévoir un réglage « Qualité » (MEN-02) pour les machines plus faibles.
- Pics de charge à surveiller : 10 144 objets dessinés au maximum pendant des explosions (niveau 1, 20 s), 2864 appels de dessin.

---

## 2. Contexte technique pour l'agent n°2 (lis ceci en entier)

### 2.1 Le jeu en bref

« Aku — la sorcière de Cotonou » : rail shooter 3D (Godot 4.7, GDScript, UI et textes en **français**). Une sorcière béninoise vole sur un balai, vue de dos, au-dessus d'une avenue de Cotonou la nuit ; la ville défile vers la caméra (rien ne bouge « vers l'avant » sauf le décor : la sorcière reste en z = 0). Elle tire des sorts (appui court), un sort chargé (maintenir 1 s), active un bouclier mis en réserve, ramasse des bonus (force, boules, vitesse, cadence, vie, bouclier). Elle peut **atterrir** (descendre sous y = −3,3), courir, sauter, redécoller (double appui haut). Touche **P** : vue 2D de côté. 3 modes de commandes (ZQSD / flèches / souris), choisis dans un 1er menu ; 2e menu = taille de l'écran ; puis écran titre. 2 niveaux JSON (`levels/level1.json`, `level2.json`), boss à 32 s du niveau 2. Aucun son.

### 2.2 Fichiers clés

| Fichier | Rôle (lignes approximatives) |
|---|---|
| `scripts/game.gd` (705) | Boucle : états (`State.CONTROLS, SCREEN, TITLE, PLAYING, LEVEL_CLEAR, GAME_OVER, VICTORY`), caméra et secousse (`_follow_camera` ~182, `_apply_shake` ~205), niveaux JSON (`_load_level`, `_run_level`, `_spawn_wave`), collisions (`_check_collisions` ~385, `_cancel_shots`), obstacles (`_check_obstacles`), bonus (`_collect`), `_hurt_player` (~575), tirs ennemis (`enemy_fire/spread/ring`), mode test CLI (`_read_cli`, `_autoplay_step`, `_take_screenshot`) |
| `scripts/witch.gd` (404) | La sorcière : modes `FLYING/LANDING/RUNNING/TAKING_OFF`, `steer()`, `mouse_steer()` (statique), tir et charge, bouclier, saut, animations à pied |
| `scripts/witch_look.gd` (161) | Apparence : `woman()`, `hat()`, `scarf()`, `broom()`, `cat()`, `riding()`, `running()` (modèle FBX Quaternius, échelle 0,376) |
| `scripts/city.gd` (383) | Environnement (`_build_environment` ~88 : sky, brouillard, glow, lune directionnelle), lune/étoiles (`_build_sky`), sol, immeubles, lampadaires (OmniLight3D), palmiers, voitures, obstacles enregistrés (`_register`), défilement dans `_process` |
| `scripts/spirit.gd`, `boss.gd`, `enemy.gd`, `patterns.gd` | Esprits (« feu_follet » = crâne vert 1 PV ; « esprit_rouge » = squelette guerrier 3 PV), boss (mage squelette, 60 PV × (1 + 0,3 × niveaux de bonus)), trajectoires `linear/sine/zigzag/spiral/hover` |
| `scripts/shot.gd` | Projectiles : styles `fire`, `arcane` (chargé), `curse` (esprit) ; groupes `player_shots`, `enemy_shots` |
| `scripts/effects.gd` (307), `fx_life.gd`, `fx.gd` | Effets composés (`muzzle`, `impact`, `clash`, `pickup`, `shockwave`, `explosion`, `boss_death`), matériaux (`glow_material`, `bolt_material`, `shield_material`), particules (`sparks`, `embers`, `smoke`) ; `Fx` = petites formes 3D |
| `shaders/fx_*.gdshader`, `ghost`, `city_night`, `wax` | Shaders spatial ; `fx_glow`/`fx_ring`/`fx_smoke` se tournent vers la caméra dans `vertex()` (billboard maison) |
| `scripts/hud.gd` + `hud_*.gd` (score, lives, bonuses, orb, shield, boss, banner, toast, draw, wax) | HUD de jeu, `CanvasLayer` couche 1, dessiné en code ; ancres aux bords (`MARGIN = 24`) ; `HudDraw` = formes communes |
| `scripts/menu.gd` + `menu_*.gd`, `shaders/menu_*.gdshader` | Écrans de départ et de fin, `CanvasLayer` couche 2 ; `show_menu`, `show_title`, `show_game_over(cause, score, délai)`, `show_victory(score, délai)`, `hide_message` ; `menu.screen` ∈ {`menu`,`title`,`game_over`,`victory`,`message`} |
| `scripts/ui_style.gd` | Couleurs. **Règle écrite dans le fichier : on peut AJOUTER des constantes, jamais changer ni retirer** |
| `scripts/config.gd` | `GameConfig` : tous les réglages (caméra, secousse, vitesses, bonus, boss...). Nouvelles constantes ici avec commentaire en français |
| `scripts/control_scheme.gd`, `screen_mode.gd` | Commandes et taille de fenêtre (états statiques `chosen`) |
| `scripts/models.gd`, `bone_follower.gd` | Chargement des modèles, `paint`, `ghostify`, `light_windows`, `play` ; `BoneFollower` (le squelette FBX est à l'échelle ×100 : ne pas utiliser `BoneAttachment3D`) |
| `tools/preview_*.gd`, `tests/selftest_*.gd` | Prévisualisations en vraie fenêtre ; tests headless |
| `assets/CREDITS.md` | Crédits obligatoires des modèles (CC0) |

Assets déjà présents mais **inutilisés** (utile pour la variété sans télécharger) : `assets/models/characters/Skeleton_Minion.glb`, `halloween/pumpkin_orange_jackolantern.gltf`, `lantern_standing.gltf`, `skull_candle.gltf`, `candle_triple.gltf`, `tree_dead_large.gltf`, `gravemarker_A.gltf`, `crypt.gltf`. Les GLB Skeleton_* contiennent ~90 animations dont seulement 3 sont utilisées (`Idle_Combat`, `Running_A`, `Spellcasting`) : `Spawn_Air`, `Spawn_Ground`, `Hit_A/B`, `Death_A/B/C_Skeletons`, `Spellcast_Shoot/Raise/Summon/Long`, `Taunt`, `Cheer`, `Dodge_*`, `Block*`, `Jump_Idle`, `Idle_B`. Le modèle de la femme a : `Female_Clapping, Death, Idle, Jump, Punch, Run, RunningJump, Sitting, Standing, SwordSlash, Walk` ; son squelette a des os `UpperArm.L/R`, `LowerArm.L/R`, `Palm.L/R`, `Torso`, `Abdomen`, `Neck`, `Head`, `UpperLeg/LowerLeg/Foot.L/R`, `PoleTarget.L/R`. Le chat n'a que `Idle` et `Walking`.

### 2.3 Contraintes (non négociables)

1. **Ne rien commiter** (pas de `git commit`, `stash`, `checkout`, `reset`, `clean`). Le dépôt a déjà beaucoup de modifications non commitées (voir `git status`) : ne pas les « nettoyer ».
2. **Rendu** : cette machine retombe en **Compatibility** (OpenGL). N'utiliser que des techniques valables en Compatibility **et** en Forward+. Les fiches indiquent `[C✔F✔]` (vérifié en Compatibility ici, Forward+ non testable ici faute de Vulkan mais réputé identique) ou signalent un risque. Interdits : Decal, FogVolume / brouillard volumétrique, SSR, SSAO, SDFGI, VoxelGI, Compositor/CompositorEffect, `hint_depth_texture` non vérifié.
3. **Godot installé par snap** : il ne peut écrire que dans le dossier personnel (pas `/tmp`). Captures dans `/home/shabda/aku_game/.godot/shots/` ; `user://` fonctionne pour les réglages.
4. **Tout texte et toute interface en français.** Pas de mot fon / yoruba / goun sans source fiable.
5. **Assets** : pas d'asset externe sauf **CC0 ou OFL clairement licencié**, avec crédit dans `assets/CREDITS.md`. Chaque fichier téléchargé va dans un **dossier neuf**, est traité comme **non fiable** (aucun script exécuté depuis ce dossier, ne jamais lancer d'interpréteur depuis lui). Préférer fabriquer en code (c'est la règle du projet pour le chapeau, le foulard, le balai, les effets, le HUD).
6. **Tests à garder verts** (ils lisent des noms précis, §5) :
   ```
   cd /home/shabda/aku_game
   godot-4 --headless --path . --script res://tests/selftest_run.gd          # dernière ligne : "---- TOUS LES TESTS PASSENT"
   godot-4 --headless --path . --script res://tests/selftest_screen_menu.gd  # "OK"
   godot-4 --headless --path . --script res://tests/selftest_controls.gd     # "OK"
   godot-4 --headless --path . --script res://tests/selftest_shield.gd       # "OK"
   godot-4 --headless --path . --script res://tests/selftest_obstacles.gd    # "---- TOUS LES TESTS PASSENT"
   godot-4 --headless --path . --script res://tests/selftest_effects.gd      # "OK"
   godot-4 --headless --path . --script res://tests/selftest_restart.gd 2>&1 | grep -c ERROR   # doit afficher 0
   ```
   État au moment de l'audit : **tous passent** (les 6 premiers « OK / TOUS LES TESTS PASSENT », `restart` → 0).
7. Les shaders ne sont compilés qu'avec une vraie fenêtre : **tout changement visuel se vérifie avec une capture réelle** (§2.4), jamais seulement en headless.
8. Style de code existant : commentaires `##` en français, constantes dans `GameConfig`, une classe par fichier avec `class_name`, `.uid` générés par Godot (laisser Godot créer les `.uid`).

### 2.4 Commandes de vérification (captures)

```
cd /home/shabda/aku_game
S=/home/shabda/aku_game/.godot/shots
# jeu en vol (options : --view=2d, --run, --level=2, --time=<s>, --drop-all, --no-fire, --power=0..4)
godot-4 --path . --resolution 1280x720 -- --screenshot=$S/x.png --level=1 --time=10 --delay=5 --power=2
# BOSS : le boss apparaît à 32 s du niveau 2. Utiliser --time=31 (PAS 36 : le README se trompe, la vague du boss est sautée et on obtient VICTOIRE)
godot-4 --path . --resolution 1280x720 -- --screenshot=$S/x.png --level=2 --time=31 --delay=7 --power=2
# la sorcière de près / les esprits / les modèles
godot-4 --path . --script res://tools/preview_look.gd -- $S/look            # écrit $S/look_vol_cote.png, _vol_arriere, _vol_trois_quarts, _course_cote, _course_arriere
godot-4 --path . --script res://tools/preview_spirits.gd -- $S/esprits.png
godot-4 --path . --script res://tools/preview_assets.gd
# menus et HUD (mode 0 ZQSD, 1 flèches, 2 souris) ; écrans : commandes ecran titre gameover victoire / états HUD : debut reserve actif max boss boss_bas
godot-4 --path . --resolution 1280x720 --script res://tools/preview_menu.gd -- $S/m.png titre 2
godot-4 --path . --resolution 1280x720 --script res://tools/preview_hud.gd -- $S/h.png actif 0
# effets : tirs charge impact explosion grosse boss bouclier jeu (+ « pres » : caméra de près)
godot-4 --path . --resolution 1280x720 --script res://tools/preview_fx.gd -- $S/fx explosion
```
Tailles à contrôler pour tout changement de HUD/menus : `--resolution 960x540`, `1280x720`, `1800x1000`.

### 2.5 Outils de mesure laissés par l'audit (hors dépôt, dans `.godot/shots/`)

- **Performances** : `godot-4 --path . --resolution 1280x720 --script /home/shabda/aku_game/.godot/shots/rapport_mesure.gd -- --autoplay --level=1 --time=8 --power=4 --secs=12`. Coupe le vsync, démarre le jeu en pilote automatique, affiche `MESURE fps_moyen / p95 / p99 / pire / images>33ms`, `objets / appels de dessin / primitives / nœuds / lumières`, et une ligne `HITCH` pour chaque image de plus de 25 ms. À utiliser comme critère « 60 images/s minimum avec `--power=4` » et « pas de saccade > 40 ms après 3 s ».
- **Expériences de rendu** : `godot-4 --path . --resolution 1280x720 --script /home/shabda/aku_game/.godot/shots/rapport_exp.gd -- <sortie.png> <grade|tuned|vignette|shadow|pools|moon|wet|msaa|fxaa|all> --autoplay --level=1 --time=10 --power=2` : applique à chaud les techniques proposées (code de référence pour GFX-01 à GFX-05) et affiche les images/s moyennes.
- `rapport_classes.gd` : liste des classes Godot disponibles (toutes présentes en 4.7.2 : `TwoBoneIK3D`, `SpringBoneSimulator3D`, `LookAtModifier3D`, `SkeletonModifier3D`).

### 2.6 Remarques de lecture des captures de l'audit

- `--autoplay` rend le joueur **invincible** (`_hurt_player` ne fait rien) et fait bouger la sorcière en sinus : les captures varient d'une exécution à l'autre ; comparer des ambiances, pas des pixels. Pour comparer à l'identique, passer par `tools/preview_*.gd`.
- `--power=4` fait tirer 5 boules en éventail à cadence × 2 : c'est le pire cas pour les objets dessinés.

---

## 3. Les améliorations (60 fiches)

Légende : **Effort** S ≤ 1 h · M ≤ 4 h · L plus. **Impact** 1 à 5. **Risque** : faible / moyen / élevé (régression ou incertitude technique). `[C✔F✔]` = vérifié ici en Compatibility par une expérience, réputé identique en Forward+ (non testable ici : pas de Vulkan). Les captures citées sont dans `/home/shabda/aku_game/.godot/shots/`. Les numéros de ligne sont indicatifs.
Priorité = impact / effort ; l'ordre de mise en œuvre est dans §4.

### A. Graphisme et ambiance (GFX)

**GFX-01 — Étalonnage nocturne (couleurs, lumière ambiante, brume, bloom)** · Effort S · Impact 4 · Risque faible
- *Constat* : `rapport_vol_n1.png`, `rapport_enemies.png`, `rapport_power4.png` : façades KayKit très saturées et claires (rouge, vert, orange) comme en plein jour, ciel presque noir, peu de contraste avec les vraies lumières (lampadaires, fenêtres) → ambiance « jour bleuté ». L'expérience `rapport_exp_tuned.png` (valeurs ci-dessous) donne une nuit plus lisible : lampadaires et fenêtres ressortent, façades calmées.
- *Pourquoi* : l'ambiance de nuit est la promesse du jeu ; le bloom ne se voit que si le reste est sombre.
- *Proposition* `[C✔F✔]` — dans `City._build_environment()` (`scripts/city.gd` ~88) : `env.adjustment_enabled = true`, `adjustment_brightness = 1.0`, `adjustment_contrast = 1.08`, `adjustment_saturation = 0.86` ; `ambient_light_energy` 0.7 → 0.6 ; `glow_intensity` 1.0 → 1.1 ; `glow_bloom` 0.08 → 0.10 ; `fog_light_color = Color(0.17, 0.09, 0.19)` ; `fog_depth_begin` 35 → 18 ; `fog_depth_end` 290 → 240. Dans `shaders/city_night.gdshader` : `ALBEDO = texture(albedo_tex, UV).rgb * vec3(0.78, 0.82, 0.95)` (assombrir et bleuir) et `window_energy` 1.6 → 2.0 pour compenser. Ne pas toucher aux couleurs des effets (additifs).
- *Coût mesuré* : 0 % (211 → 211 images/s à 720p, `--power=4`).
- *Vérification* : capture `--level=1 --time=10 --delay=5 --power=2` comparée à `rapport_vol_n1.png` : façades visiblement plus sombres et moins saturées, fenêtres et lampadaires dominants ; HUD inchangé ; `rapport_mesure.gd` ≥ 60 images/s ; aucun test modifié. (Mesure indicative sur les expériences : part de pixels très clairs L > 0,8 de 1,8 % à 3,5 %.)

**GFX-02 — Passe de post-traitement : vignette, aberration chromatique légère, grain anti-banding (et socle des effets FX-01/02/04)** · Effort M · Impact 4 · Risque faible
- *Constat* : aucun post-traitement. `rapport_exp_vignette.png` / `rapport_exp_tuned.png` : la vignette resserre l'image sur la sorcière ; avec un coefficient trop fort (0,0025 × 12) l'aberration sépare nettement le rouge et le bleu sur les bords des fenêtres (visible à droite de `rapport_exp_vignette.png`) : à réduire.
- *Pourquoi* : donne un « look » cinéma, concentre le regard, et surtout fournit **un seul shader plein écran** que les autres fiches pilotent par uniforms (`damage`, `speed`, `shock`). En Compatibility la précision des couleurs est la plus basse (pas de HDR) : le ciel dégradé peut présenter du banding ; un grain d'1/255 le masque.
- *Proposition* `[C✔F✔]` — nouveau `scripts/post_fx.gd` (`class_name PostFx extends CanvasLayer`, `layer = 0` : **sous** le HUD (couche 1) et les menus (couche 2) pour qu'ils restent nets) contenant un `ColorRect` plein écran, `mouse_filter = IGNORE`, matériau `shaders/post_fx.gdshader` :
  ```glsl
  shader_type canvas_item;
  uniform sampler2D screen : hint_screen_texture, filter_linear;
  uniform float vignette : hint_range(0.0, 1.0) = 0.35;
  uniform float aberration = 0.014;        // 0.03 (testé) était trop fort
  uniform float damage = 0.0;              // FX-02 : rouge sur les bords
  uniform float speed = 0.0;               // FX-01 : flou radial
  uniform vec2 shock_center = vec2(0.5);   // FX-04
  uniform float shock = 0.0;
  float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
  void fragment() {
      vec2 uv = SCREEN_UV; vec2 d = uv - 0.5; float r2 = dot(d, d);
      vec2 off = d * r2 * aberration;
      vec3 c = vec3(texture(screen, uv + off).r, texture(screen, uv).g, texture(screen, uv - off).b);
      float v = smoothstep(0.18, 0.62, r2);
      c *= 1.0 - v * vignette;
      c = mix(c, vec3(0.9, 0.1, 0.08), v * damage);
      c += (hash(FRAGCOORD.xy + TIME) - 0.5) / 255.0;
      COLOR = vec4(c, 1.0);
  }
  ```
  Ce code exact a été chargé et testé en Compatibility : `rapport_exp_postfx.png` (avec `damage = 0.5` : bords rouges, centre net, HUD parfaitement net, 193 images/s). Il est aussi enregistré dans `.godot/shots/rapport_post_fx.gdshader`. Instancié par `Game._ready()` (avant `Hud`) ; exposer `Game.post_fx` (ou `PostFx.instance`) pour que les autres fiches pilotent les uniforms. Cacher pendant la pause si besoin.
- *Coût mesuré* : −8 % (211 → 194 images/s à 720p). Désactivable via qualité « basse » (MEN-02).
- *Vérification* : capture en jeu : bords légèrement assombris, aucune frange colorée visible au centre, HUD et score parfaitement nets ; `rapport_mesure.gd` ≥ 60 images/s ; `selftest_screen_menu` vert (menu au-dessus).

**GFX-03 — Ombre sous la sorcière (lecture de l'altitude) et ombres directionnelles en option** · Effort S (tache) + M (ombres) · Impact 3 · Risque faible / performance
- *Constat* : la sorcière vole à 2–10 m au-dessus de la route sans aucun repère de hauteur (`rapport_vol_n1.png`, `rapport_esprits_a.png`) ; aucune lumière ne projette d'ombre (`Fx.mesh` coupe `cast_shadow` et la lune n'a pas `shadow_enabled`) → la ville est « plate ». L'expérience `rapport_exp_shadow.png` montre le gain : volumes des façades, ombre de la sorcière sur la chaussée. Repère théorique : une ombre portée donne l'information de profondeur de l'objet par rapport à la surface (Kersten et al., recherche en perception) ; je n'ai trouvé aucune source confirmant l'usage d'une ombre du joueur dans Space Harrier ou Star Fox, donc c'est un choix de conception justifié par la perception, pas une citation de genre.
- *Pourquoi* : en rail shooter 3D le plus dur est de juger la hauteur et l'alignement.
- *Proposition* : (a) **tache d'ombre** `[C✔F✔]` : un `MeshInstance3D` (`QuadMesh` 2,4 × 2,4 m orienté `FACE_Y`) à `y = GameConfig.GROUND_Y + 0.08` sous `witch.position.x/z`, shader `spatial` `unshaded, blend_mix, depth_draw_never, fog_disabled`, `ALBEDO = vec3(0)`, `ALPHA = smoothstep(1.0, 0.2, length(UV - 0.5) * 2.0) * 0.55` ; l'échelle grandit et l'alpha baisse avec la hauteur (`scale = clamp(1 + h*0.15, 1, 2.2)`, `alpha *= 1/(1 + 0.08*h)`) ; visible aussi à pied. (b) **ombres directionnelles** `[C✔F✔]` : `moonlight.shadow_enabled = true`, `directional_shadow_max_distance = 60.0`, uniquement quand `Settings.quality >= 3` (coût mesuré **−26 %**, +180 appels de dessin). Aucune ombre pour les `Fx.mesh` (déjà coupées).
- *Vérification* : (a) capture : une ellipse sombre sur la route sous la sorcière qui suit sa position x et s'étale quand elle monte ; (b) capture qualité haute : ombres des façades et des lampadaires visibles ; `rapport_mesure.gd` : ≥ 60 images/s avec ombres.

**GFX-04 — Lune, étoiles et ciel** · Effort M · Impact 3 · Risque faible
- *Constat* : la lune est un disque blanc plat sans halo (`rapport_vol_n1.png`, `rapport_power4.png`), les 400 étoiles sont des sphères statiques ; le ciel est un dégradé sombre ; la lueur de la ville à l'horizon est discrète.
- *Proposition* `[C✔F✔]` — dans `City._build_sky()` (~128) : (1) halo : `MeshInstance3D` avec `QuadMesh` 1×1 mis à l'échelle 260, position de la lune + `Vector3(0, 0, 25)`, matériau `Effects.glow_material(Color(0.7, 0.8, 1.0), 0.8, 2.2, 0.0)` (le shader `fx_glow` se tourne déjà vers la caméra, `fog_disabled`) → testé : `rapport_exp_moon.png` montre un halo doux ; (2) lune : `albedo (0.92, 0.93, 0.85)` + quelques « mers » par un petit shader de bruit (2 octaves) pour casser le disque ; (3) étoiles : `MultiMesh.use_colors = true` + couleur aléatoire par instance, matériau spatial `unshaded` avec `ALBEDO *= 0.6 + 0.4 * sin(TIME * 2.0 + COLOR.r * 40.0)` (scintillement) et 60 étoiles plus grosses ; (4) dôme de lumière : grand quad additif orange-rose (0.9,0.35,0.25) à l'horizon derrière la ligne des toits, énergie 0.5.
- *Coût mesuré* : halo −5 %.
- *Vérification* : capture : halo visible autour de la lune, étoiles qui scintillent entre deux captures espacées de 1 s, horizon réchauffé ; fps ≥ 60.

**GFX-05 — Lumière de rue au sol et fausses réflexions sur la chaussée** · Effort M · Impact 4 · Risque faible
- *Constat* : la route est une surface plate (0.09, 0.09, 0.10) : les lampadaires éclairent bien les façades mais ne laissent aucune flaque de lumière ; une tentative de « route mouillée » par rugosité 0,12 + spéculaire (`rapport_exp_wet.png`) ne change **rien de visible** en Compatibility. Les reflets d'une chaussée de nuit sont l'un des marqueurs forts du genre.
- *Proposition* `[C✔F✔]` — dans `City._street_furniture()` (~297), pour chaque lampadaire : un `QuadMesh` 1 × 1 `FACE_Y`, échelle (7, 1, 7), `y = 0.06` au-dessus du sol, décalé de `-side * 2.2` vers la route, shader spatial `unshaded, blend_add, depth_draw_never, fog_disabled` : `vec2 p = (UV - 0.5) * 2.0; p.y *= 0.45; float d = length(p); ALBEDO = col * 1.6; ALPHA = pow(clamp(1.0 - d, 0.0, 1.0), 2.0) * 0.5;` avec `col = (1.0, 0.6, 0.25)`. Testé : `rapport_exp_pools.png` (flaques ambre bien lisibles). Ajouter : (a) **traînées de reflet** : sous chaque lampadaire et chaque vitrine allumée, un quad additif vertical étiré (0,5 × 6 m, dégradé vers le bas, alpha 0,25) posé à plat dans l'axe de la route (effet de reflet allongé) ; (b) asphalte : albedo légèrement bleuté avec bruit léger (shader spatial simple : `ALBEDO = base * (0.9 + 0.2 * noise)`) pour éviter l'aplat. Les flaques défilent avec le décor (enfants de l'item du lampadaire dans `_scrolling`).
- *Coût mesuré* : −4 % (203 images/s).
- *Vérification* : capture : une flaque chaude sous chaque lampadaire visible, reflets allongés ; pas d'impact sur les collisions (`selftest_obstacles` vert) ; fps ≥ 60.

**GFX-06 — Façades et vitrines : variété des fenêtres, vitrines surexposées** · Effort M · Impact 3 · Risque moyen
- *Constat* : `rapport_vol_n1.png` (en bas à gauche) et `rapport_dropall.png` : certaines vitrines sont des rectangles blanc pur surexposés ; toutes les fenêtres d'un immeuble sont allumées de la même façon (masque d'émission unique `citybits_emission.png`), aucune scintillement, aucune enseigne.
- *Proposition* : dans `shaders/city_night.gdshader`, moduler le masque par fenêtre : `float cell = hash(floor(UV * 64.0) + NODE_POSITION_WORLD.xz);` → fenêtre éteinte si `cell < 0.35`, scintillement lent sur 5 % (`sin(TIME*3.0 + cell*40.0)`) ; plafonner l'émission des vitrines à 1,3 et la teinter (1.0, 0.82, 0.55) ; ajouter à `window_energy` un uniform `shop_cap`. Les fenêtres allumées en nombre variable donnent de la vie. *Attention* : ne pas utiliser `instance uniform` (non vérifié en Compatibility) ; les UV sont ceux d'un atlas, régler `64.0` à l'œil avec `tools/preview_assets.gd`.
- *Vérification* : capture : fenêtres éteintes et allumées mélangées, plus aucun rectangle blanc pur de vitrine (pixels à 255,255,255 en bloc ≥ 30×30 px : aucun) ; `selftest_*` verts.

**GFX-07 — Profondeur et particules d'ambiance (brume basse, lucioles, poussière)** · Effort M · Impact 3 · Risque faible
- *Constat* : la profondeur repose sur le seul brouillard ; l'avenue est « propre » : pas de brume au sol, rien dans l'air (`rapport_vol_n1.png`).
- *Proposition* `[C✔F✔]` : (1) 3 à 4 bancs de brume : quads 40 × 6 m (`fx_smoke`-like, `blend_mix`, alpha 0,10–0,14, teinte (0.17,0.09,0.19)) à `y = GROUND_Y + 1.5`, enfants de `_scrolling` (recyclés avec le décor) ; (2) lucioles : un `GPUParticles3D` (60 particules, `fx_glow` jaune-vert, taille 0,06–0,12, vitesse +Z égale à `SCROLL_SPEED` pour paraître immobiles dans le monde, durée 4 s, boîte 30×10×40 m devant la caméra) ; (3) quelques papillons de nuit autour de 3 lampadaires (3 quads qui orbitent) ; (4) poussière/pollen très discret (30 particules). Total ≤ 120 particules.
- *Vérification* : capture : bancs de brume au pied des immeubles et petits points lumineux ; ≤ +30 appels de dessin ; fps ≥ 60.

**GFX-08 — Vue 2D lisible (touche P)** · Effort M · Impact 3 · Risque moyen
- *Constat* : `rapport_2d.png` : la sorcière est minuscule (≈ 120 px) devant un mur de façades chargées, aucun ciel, les lueurs de sorts énormes ; difficile de repérer les ennemis ; le HUD se superpose aux façades.
- *Proposition* : en vue 2D (`City.set_side_view(true)` / `Game._set_side_view`) : (1) brume proche de la rangée du fond (fog_depth_begin = 10, fog_depth_end = 60, transition en 0,6 s avec `_view_blend`) pour estomper les façades ; (2) remonter la visée : `SIDE_LOOK.y` −0,8 → +1,5 et `SIDE_CAMERA.y` 1,0 → 0,0 pour montrer le ciel et la lune sur le tiers supérieur ; (3) assombrir de 30 % la rangée d'immeubles de fond (multiplicateur dans `city_night` piloté par un uniform global `side_dim`) ; (4) contour SOR-02 ; (5) réduire les halos des sorts à 70 % en 2D. Garder `SIDE_*` dans `GameConfig` (constantes modifiables, pas renommées).
- *Vérification* : `--view=2d` : ciel visible sur ≥ 25 % de la hauteur, façades estompées derrière la sorcière, contour lisible ; `selftest_obstacles` (« vue 2D : une voiture cachée… ») vert.

### B. La sorcière (SOR)

**SOR-01 — Posture de vol : penchée en avant, mains sur le manche, jambes repliées ; balai moins envahissant** · Effort L · Impact 5 · Risque moyen/élevé
- *Constat* : `rapport_look_vol_cote.png` : torse droit, bras le long du corps, poings posés sur les cuisses, jambes pendantes verticales → « assise sur un banc » (pose `Female_Sitting` figée à 0,35 s dans `WitchLook.riding`). De dos (`rapport_look_vol_arriere.png`, `rapport_vol_n1.png`) : silhouette en « poteau » et les brins du balai (cône orange, 0,15 m de rayon, à 3,4 m de la caméra) occupent ≈ 12 % de la hauteur de l'écran, cachent la route et rappellent un crayon ; une boule blanche (bout du manche) apparaît à la hanche gauche (`rapport_aa_compare.png`).
- *Pourquoi* : c'est le personnage qu'on regarde 100 % du temps.
- *Proposition* : (1) garder la pose assise comme base ; (2) ajouter des modificateurs de squelette (`SkeletonModifier3D`, présents en 4.7.2) : **`TwoBoneIK3D`** pour chaque bras (`UpperArm.L/R` → `LowerArm.L/R` → `Palm.L/R`, `setting_count = 2`, `set_root_bone_name(i, …)`, `set_middle_bone_name`, `set_end_bone_name`, `set_target_node(i, chemin)`) avec deux `Marker3D` sur le manche (x = ±0,12, y = `SEAT + 0.03`, z = `BROOM_Z − 0.55`) ; même chose pour les jambes (`UpperLeg` → `LowerLeg` → `Foot`) vers deux repose-pieds invisibles (x = ±0,14, y = `SEAT − 0.12`, z = `BROOM_Z − 0.15`) ; (3) buste : `Skeleton3D.set_bone_pose_rotation` sur `Abdomen`/`Torso` chaque image (après l'animation, `process_priority` plus grand) : inclinaison −0,28 rad (≈ −16°) vers l'avant, tête relevée de +0,2 rad ; (4) balai : incliner la proue de +8° vers le haut (`rotation.x` du nœud balai), réduire le cône de brins (`Fx.cylinder` bas 0,15 → 0,11, hauteur 0,55 → 0,45) pour libérer le bas de l'écran, supprimer ou réduire la boule blanche (0,07 → 0,035) ; (5) vérifier avec `tools/preview_look.gd`. **Repli** si l'IK se comporte mal à cause de l'échelle du squelette FBX (×100, modèle à 0,376) : poser directement des rotations d'os (`set_bone_pose_rotation`) sans IK, plus fiable.
- *Vérification* : `preview_look` : `vol_cote` montre le tronc incliné (≥ 12° par rapport à la verticale), deux mains sur le manche, genoux pliés ; `vol_arriere` : le cône de brins occupe ≤ 8 % de la hauteur de l'image ; `selftest_run` et `selftest_obstacles` verts (`feet_y()`, `witch.mode`, `witch.position` inchangés).

**SOR-02 — Silhouette de dos : contour et lumière de bord** · Effort M · Impact 4 · Risque faible
- *Constat* : chapeau marine (0.07, 0.05, 0.14) et peau (0.27, 0.15, 0.09) se confondent avec les façades sombres ; seule la robe wax et la bande dorée ressortent (`rapport_exp_grade.png`, `rapport_2d.png`, `rapport_aa_compare.png`). La peau foncée est belle mais manque de lumière.
- *Proposition* `[C✔F✔]` : (1) **contour** par `next_pass` : un `ShaderMaterial` `render_mode cull_front, unshaded` avec `VERTEX += NORMAL * 0.012` et `ALBEDO = (1.0, 0.85, 0.55)` posé en `next_pass` sur Skin, Hair, Shoes (via `Models.paint` en passant des matériaux complets) et sur le feutre du chapeau ; épaisseur ≈ 1–1,5 cm monde (≈ 1,5 px à 720p) ; (2) **lumière de bord** : un `OmniLight3D` froid (0.55, 0.65, 1.0), énergie 2.0, portée 5 m, à `(0, 1.5, −1.5)` relatif à la sorcière (éclaire épaules/chapeau par l'avant-haut) en plus de l'aura orange existante ; (3) feutre du chapeau éclairci (0.16, 0.12, 0.30) ; (4) peau : `roughness` ~0,55 pour de la brillance sur les joues/épaules. **Ne pas éclaircir l'albédo de la peau** (pas de blanchiment pour la lisibilité).
- *Vérification* : capture `--level=1 --time=10` et `--view=2d` : contour continu autour du chapeau et des épaules, la silhouette se détache d'une façade sombre ; peau toujours foncée (albedo inchangé) ; fps ± 3 %.

**SOR-03 — Inclinaisons en virage : banking à ressort, lacet, contrepoids** · Effort M · Impact 3 · Risque moyen
- *Constat* : `witch.gd:186-188` : roulis = −dir.x × 0,55 rad (31°) appliqué à tout `_tilt` (sorcière, balai, chat, orbe, aura) comme un bloc rigide, lissé par `1 − exp(−8 dt)` ; pas de lacet, pas de rebond ; la caméra ne roule pas.
- *Proposition* : après JEU-01 (vitesse lissée `vel`), roulis cible = −`vel.x / move_speed()` × 0,5 avec un ressort amorti (`roll_v += (cible − roll) * 90 * dt; roll_v *= exp(−12 dt)`) pour un petit dépassement ; lacet `rotation.y = −0.18 * vel.x/speed` ; contrepoids : le buste (SOR-01) se penche en sens inverse de 30 % du roulis ; l'orbe de charge et l'aura restent hors du pivot qui roule (enfants de `self`, pas de `_tilt`). **Conserver `_tilt` comme nom** (peut être lu ailleurs).
- *Vérification* : `selftest_controls`, `selftest_run` verts ; capture à virage max (poser `witch.position.x = 8`) : roulis ≥ 25° + lacet visible ; l'oscillation retombe en < 0,4 s.

**SOR-04 — Secondaires : foulard, chapeau, tresses, queue du chat** · Effort M · Impact 3 · Risque faible/moyen
- *Constat* : le foulard est un ruban `PlaneMesh` rigide incliné à 45° avec une ondulation sinusoïdale fixe (`rapport_look_vol_cote.png` : plat, raide) ; le chapeau est un bloc rigide ; rien ne réagit à la vitesse ou au virage.
- *Proposition* : (1) `wax.gdshader` : uniforms `lag` (vec2) et `flutter` ; `VERTEX.x += lag.x * t * t; VERTEX.y += lag.y * t * t;` où `lag = −vitesse_locale * 0.04`, mis à jour chaque image par `witch.gd` (`set_shader_parameter`) ; ruban plus long (0,95 → 1,2 m), effilé, avec un 2e pan plus court en contre-phase ; (2) chapeau : pivot `hat_root` avec ressort (`rotation.z = −0.35 * vel.x_lissée`, pointe `tip` retardée, rebond à chaque tir) ; (3) tresses (SOR-08) et queue du chat qui balance ; (4) **option avancée** : `SpringBoneSimulator3D` (existe en 4.7.2 ; la doc avertit qu'il ne faut pas mettre le `Skeleton3D` à l'échelle : ici FBX ×100 + modèle 0,376 → comportement imprévisible) : n'y recourir qu'après essai avec `preview_look`.
- *Vérification* : `preview_look` (`vol_arriere`, `vol_trois_quarts`) : foulard courbé, déplacé à l'opposé du virage de ≥ 5 cm ; deux captures à 0,2 s d'écart : chapeau et foulard à des angles différents ; fps inchangé.

**SOR-05 — Le chat : visible de dos, vraiment noir, plus vivant** · Effort S · Impact 2 · Risque faible
- *Constat* : de dos le chat est un bloc brun (éclairé par l'aura orange) qui masque le bas de la robe wax (`rapport_aa_compare.png` à gauche, `rapport_look_vol_arriere.png`) ; de côté il est très bien (`rapport_look_vol_cote.png`) ; il ne joue que `Idle`.
- *Proposition* : le reculer sur les brins du balai, assis (`c.position = Vector3(0, SEAT + 0.12, BROOM_Z + 0.95)`, échelle 0,9) pour qu'il apparaisse sous le dos et pas devant le motif ; albedo (0.015, 0.015, 0.02), roughness 0,45 ; yeux 0,12 → 0,15 avec lueur additive ; réactions : se baisse au tir (`scale.y` 0,9 sur 0,08 s), dos rond au choc (scale.x 1,1), oreilles aplaties à haute vitesse. Ajuster à l'œil dans `preview_look`.
- *Vérification* : `vol_arriere` : oreilles et queue du chat distinctes de la robe, motif wax visible sur ≥ 70 % de la largeur du dos ; `vol_cote` : chat toujours bien posé sur le balai.

**SOR-06 — Animations d'action en vol : tir, charge, choc, bouclier, mort** · Effort M · Impact 4 · Risque moyen
- *Constat* : tir = flash + étincelles seulement ; `react_hit()` ne joue que à pied (`witch.gd:324`) ; en vol le choc = clignotement ; mort = `witch.visible = false` + écran GAME OVER immédiat (`game.gd:585`) ; bouclier = bulle sans geste ; aucun état de repos (idle).
- *Proposition* : (a) tir : recul du balai (`_tilt.position.z += 0.06`, tangage +0,04 rad, retour en 0,08 s) ; (b) charge : buste plus penché (−0,28 → −0,40 rad), chapeau/foulard soulevés (`flutter` ↑), léger tremblement ; relâchement : recul fort 0,18 m + FOV (JEU-02) ; (c) choc : tonneau (360° en 0,45 s sur `_tilt.rotation.z`), dérive latérale 0,8 m, étincelles rouges ; (d) bouclier : bras écartés 0,25 s + flash ; (e) repos : respiration/oscillation (±2 cm) quand `vel` ≈ 0 ; (f) mort : chute en spirale 0,6 s + explosion avant `_show_game_over` (laisser `state = GAME_OVER` immédiat, retarder seulement l'affichage du menu). **Ne pas changer `hurt()`, `invincible`, `controls_enabled`** (lus par les tests).
- *Vérification* : captures à +0,05 s d'un tir (recul visible), pendant un choc (tonneau) ; `selftest_screen_menu` (« plus de vie : l'écran GAME OVER s'affiche ») toujours vert : l'état passe à `GAME_OVER` sans attendre l'animation ; `selftest_effects` vert.

**SOR-07 — À pied : cadrage, atterrissage, décollage, lancer** · Effort M · Impact 3 · Risque moyen
- *Constat* : `rapport_run.png` : les pieds touchent/dépassent le bord bas de l'écran ; `rapport_look_course_cote.png` : un deuxième morceau de balai (mini balai transversal, scale 0,8) apparaît à la hanche en plus du manche en bandoulière ; atterrissage = descente `move_toward` sans animation ni poussière ; décollage = échange sec `_body.visible` ; tir à pied sans geste ; le message « Elle court ! Z : sauter (voitures !) Deux fois : s'envoler » revient à chaque atterrissage.
- *Proposition* : (1) cadrage : à pied, `_follow_camera` ajoute +0,6 m de hauteur et regarde 0,5 m plus bas (interpolé 0,4 s) → pieds à ≥ 6 % au-dessus du bord bas ; (2) atterrissage : `Female_Jump` en fin de chute, poussière latéritique (`Effects.smoke` 6 particules, (0.45,0.22,0.12)), squash `_runner.scale.y` 0,85 → 1 en 0,15 s, onde au sol ; (3) décollage : accroupissement 0,12 s puis bond, fondu enchaîné 0,15 s entre modèles (scale 0→1 plutôt qu'un échange) ; (4) tir : rejouer `Female_Punch` 0,25 s à vitesse ×2 par-dessus la course ; (5) retirer le mini balai transversal (`WitchLook.running`) ; (6) message d'atterrissage : seulement les 2 premières fois (`landed` → compteur).
- *Vérification* : `--run` : pieds visibles ; `selftest_run`, `selftest_obstacles` verts (`feet_y()`, `jump_height()`, modes inchangés) ; capture à l'atterrissage montre la poussière.

**SOR-08 — Identité : visage, coiffure, bijoux (en code, sans asset)** · Effort M · Impact 3 · Risque faible
- *Constat* : de côté le visage est un profil brun lisse sans œil ni lèvres (`rapport_look_vol_cote.png`) ; de dos aucune coiffure sous le chapeau ; aucun bijou.
- *Proposition* : tresses (ou chignon) : 6–8 `CapsuleMesh` (rayon 0,025, longueur 0,22) noires attachées à l'os `Head` (`BoneFollower`) retombant sous le bord du chapeau (elles oscillent, SOR-04) ; boucles d'oreilles : 2 petites sphères dorées (0,02) émissives légères ; yeux lisibles de côté : matériau « Eyes » éclairci en blanc cassé + iris (2 disques de 0,012) ; lèvres : petit mesh rouge sombre ; wax de la robe ≠ foulard (CUL-03). Garder SKIN (0.27, 0.15, 0.09).
- *Vérification* : `preview_look` `vol_cote` : œil, oreille ornée et tresses visibles ; `vol_arriere` : tresses sous le chapeau ; aucune modification de `assets/` (tout en code).

### C. Esprits et boss (ENN)

**ENN-01 — Télégraphier les tirs ennemis** · Effort M · Impact 5 · Risque moyen
- *Constat* : `Spirit._physics_process` appelle `game.enemy_fire(position)` quand le minuteur tombe ; le boss lance `enemy_ring/enemy_spread` de même (`boss.gd:76-84`) : aucune animation ni signe avant ; les boules naissent au centre du modèle (`rapport_boss_a.png` : gerbe de boules violettes sans préavis). Les guides de conception des « bullet hell » recommandent qu'une attaque s'annonce avant d'agir et que la difficulté monte par la densité/vitesse plutôt que par l'imprévisibilité.
- *Proposition* : `Enemy.telegraph_time` (`GameConfig.TELEGRAPH_TIME := 0.35`, 0,6 pour le boss en phase 3) : (a) 0,35 s avant le tir, la lueur du modèle monte (`_glow` ×3, teinte blanche), un anneau se resserre autour des yeux (`Effects.ring` avec `progress` inversé, couleur violette du projectile) ; (b) boss : jouer `Spellcast_Shoot`/`Spellcast_Raise` juste avant, anneau plus grand et 3 rayons indiquant la direction de la gerbe ; (c) le tir part d'un os (`handslot.r`, `head`) via `BoneFollower`, pas du centre ; (d) le tir ne part qu'à la fin du préavis (`fire_timer` décalé). Ne pas allonger la zone de tir (`FIRE_ZONE`).
- *Vérification* : capture d'un esprit rouge 0,2 s avant son tir : anneau + lueur renforcée visibles ; nouveau test headless `selftest_telegraph.gd` : un `Spirit` armé passe par un état `telegraphing == true` ≥ 0,3 s avant la création d'un nœud du groupe `enemy_shots` ; les tests existants verts.

**ENN-02 — Lisibilité des projectiles ennemis** · Effort S/M · Impact 4 · Risque faible
- *Constat* : `_build_curse` (`shot.gd:67`) : boule violette additive (0.7, 0.25, 1.0) : sur façade claire ou orangée, un additif ne peut qu'éclaircir donc la boule se perd ; très petite à 100 m ; trop proche, elle devient un énorme blob magenta qui masque l'écran (`rapport_dropall.png`, à droite) ; elle ressemble au sort chargé (rose) et au bonus bouclier (violet) ; aucune direction lisible. Recommandations de lisibilité des « bullet hell » : formes distinctes, haut contraste, les balles ennemies toujours visibles.
- *Proposition* : (1) **halo sombre** : sous la boule additive, une sphère `blend_mix` (0.05, 0.0, 0.1) alpha 0,55, rayon ×1,35 → contour sombre qui garantit le contraste (technique d'« outline » des danmaku) ; (2) cœur blanc-vert acide + couronne violette ; (3) forme en « larme » orientée (le stretch 1,7 existe) + 4 pointes qui tournent autour de l'axe de tir (3 rad/s) pour distinguer des sorts de la joueuse ; (4) taille minimale à l'écran : `scale *= clamp(dist / 40, 1, 2.2)` (≥ 10 px à 100 m en 720p) ; (5) fondu quand `z > −2` (distance caméra < 3 m) pour éviter le blob plein écran ; (6) option « Contraste élevé » (HUD-08) : contour blanc. **Conserver** pour `selftest_effects` : `get_child_count() >= 2`, `basis` orientée dans le sens du tir, `shot.color`.
- *Vérification* : capture avec ennemis tirant devant une façade orange : boules nettement lisibles avec contour sombre ; boule à 1 m n'occupe pas plus de 25 % de l'écran ; `selftest_effects` vert.

**ENN-03 — Entrée en scène des esprits** · Effort M · Impact 3 · Risque faible
- *Constat* : les esprits naissent à `SPAWN_Z = −130` dans la brume, sans transition ; les squelettes jouent `Running_A` en l'air (`spirit.gd:65`) ; le boss traverse l'avenue en 5 s sans mise en scène.
- *Proposition* : uniform `appear` (0 → 1 en 0,6 s) dans `shaders/ghost.gdshader` : seuil de bruit + bord émissif de la couleur de l'esprit, déclenché quand l'esprit franchit z = −95 (juste avant la zone de tir) ; esprits rouges non `hover` : `Spawn_Air` (0,7 s) puis `Idle_B`/`Jump_Idle` en vol (plus crédible que courir dans l'air) ; crânes : vol en léger tangage + rotation lente. Option : flash court de la couleur de l'esprit à l'apparition.
- *Vérification* : capture d'une vague à 80–95 m : bord émissif visible sur les esprits qui se matérialisent ; aucun esprit n'apparaît d'un coup (capture à 2 instants).

**ENN-04 — Mort par dissolution** · Effort M · Impact 4 · Risque moyen
- *Constat* : `_kill_enemy` (`game.gd:488`) : `enemy.queue_free()` immédiat + explosion à sa position ; aucun cadavre.
- *Proposition* : `Enemy.die()` : retirer du groupe `enemies` **immédiatement** (le niveau se termine sur `get_nodes_in_group("enemies").is_empty()`), ajouter le score tout de suite, jouer `Death_A`/`Death_B` (squelettes) ou laisser tomber le crâne 0,4 s, uniform `dissolve` 0 → 1 dans `ghost.gdshader` (fbm déjà présent dans les shaders fx) avec bord orange émissif, puis `queue_free()` ; l'explosion actuelle est déclenchée à t = 0,15 s ; 3–5 éclats (os/morceaux de crâne) en `MultiMesh` avec gravité −9. Pour les gros ennemis, ralenti 0,05 s (FX-03).
- *Vérification* : capture à 0,2 s après un kill : esprit en train de se dissoudre avec bord lumineux ; le niveau se termine bien (test `--autoplay` jusqu'à VICTOIRE) ; `selftest_*` verts.

**ENN-05 — Lisibilité et réactions des ennemis** · Effort M · Impact 4 · Risque faible
- *Constat* : l'esprit rouge est un brun-rouge boueux (`rapport_esprits.png` : albedo ×0,6 + teinte) ; à 90 m les ennemis font 10–20 px (`rapport_esprits_a.png`, `rapport_esprits_b.png`) ; `_on_damaged` = pulsation et lueur brève seulement ; le crâne est un aplat sans détail.
- *Proposition* : (1) `ghost.gdshader` : terme de bord (fresnel) `rim` couleur de l'esprit ×1,5 et plancher d'émission 0,35 → silhouette qui se lit sur fond sombre ; yeux (matériau « Glow ») ×3 ; esprit rouge : albedo plus clair ; (2) crâne : 2 petites flammes vertes en orbite (quads `fx_glow`) + mâchoire qui claque ; (3) dégâts : `Hit_A` (0,25 s) + recul de 0,8 m + clignotement blanc 60 ms ; à 1 PV : tremblement et lueur ×1,5 ; (4) taille minimale à l'écran : `_core.scale *= clamp(dist / 60, 1, 1.8)` (≥ 24 px à 100 m en 720p) ; (5) crochet de visée (JEU-03).
- *Vérification* : `tools/preview_spirits.gd` : esprit rouge avec liseré lumineux net ; capture niveau 1 à 90 m : tous les ennemis ≥ 20 px de haut.

**ENN-06 — Variété d'ennemis (assets déjà présents)** · Effort L · Impact 4 · Risque moyen
- *Constat* : 2 types (crâne vert 1 PV, guerrier rouge 3 PV) + boss ; `Skeleton_Minion.glb`, la citrouille et la lanterne (`assets/models/halloween/`) ne sont pas utilisés.
- *Proposition* : 3 nouveaux `type` JSON dans `Spirit.setup` : **« lanterne »** (`pumpkin_orange_jackolantern.gltf`, ambre, 2 PV, éclate en 8 boules à sa mort), **« rôdeur »** (`Skeleton_Minion.glb`, cyan, ×1,4 de vitesse, 1 PV, pattern `zigzag`, ne tire pas mais fonce : pression), **« grand crâne »** (`skull.gltf` ×1,8, 8 PV, tire 3 boules en éventail). Chaque type : **silhouette ET couleur** distinctes (vert menthe / rouge / ambre / cyan) pour ne pas dépendre de la couleur seule (daltonisme). Types inconnus dans un JSON : `push_warning` + repli feu follet. Utiliser les nouveaux types dans `levels/level2.json` et un `level3.json` (JEU-05).
- *Vérification* : `tools/preview_spirits.gd` (étendu) montre 5 silhouettes distinctes ; un niveau JSON joue tous les types en autoplay sans erreur ; `GameConfig` porte les constantes.

**ENN-07 — Boss : mise en scène d'introduction** · Effort M · Impact 4 · Risque moyen
- *Constat* : message « Un grand esprit approche ! » + barre qui apparaît en 0,4 s (`hud_boss.gd`), boss à 25 m/s (spawn z = −156) : aucune mise en scène.
- *Proposition* : séquence de 3 s : (1) vignette 0,5 sur les bords (post-fx) ; (2) bandes noires de cinéma (2 `ColorRect`, 0,12 de la hauteur, tween 0,5 s) ; (3) FOV −6° quand le boss passe z = −60, puis retour ; (4) plaque du nom qui glisse du haut, barre qui se remplit de 0 à 100 % en 1,2 s ; (5) joueuse invincible 3 s (`witch.invincible = 3.0`), tirs du boss après l'intro ; (6) ralenti 0,6 s (`time_scale 0.4`) quand il s'arrête. Sauter si `Settings.reduce_motion`.
- *Vérification* : capture `--level=2 --time=31 --delay=3.5` : bandes noires et plaque entrante ; `Engine.time_scale == 1.0` après l'intro ; aucune vie perdue pendant l'intro ; `selftest_*` verts.

**ENN-08 — Boss : phases, motifs, identité visuelle, durée** · Effort L · Impact 5 · Risque moyen
- *Constat* : `rapport_boss_a.png` : le boss porte un **chapeau pointu** comme l'héroïne (confusion de silhouette) ; 2 motifs (gerbe de 3–5, anneau de 10–14), une seule transition à 50 % (« enraged » : 0,8 s au lieu de 1,3 s) sans signe visuel ; 60 PV × (1 + 0,3 × niveaux) : détruit en moins de ~10 s par le pilote automatique à puissance 2 (`rapport_boss_b.png` : VICTOIRE à 14 s en partant de `--time=31`, arrivée comprise).
- *Proposition* : (1) cacher le chapeau (`Models.hide(model, "Skeleton_Mage_Hat")`) et lui donner une couronne de roseaux/brume (formes simples, **pas de couronne royale ni d'objet cérémoniel**, CUL-05) ; (2) **3 phases** (100–66, 66–33, 33–0 %) : P1 gerbes visées + anneaux ; P2 « mur » de boules avec une brèche qui glisse + invocation de 3 « rôdeurs » (`Spellcast_Summon`) ; P3 spirales + gerbes rapides ; (3) transition : invulnérable 1,5 s, `Effects.shockwave` couleur de phase qui efface les `enemy_shots`, l'anneau change de couleur (cyan → ambre → rouge), les orbes passent de 8 à 12 ; (4) durée : `BOSS_HEALTH` 60 → 90, `BOSS_POWER_SCALE` 0,3 → 0,25 ; cible « 45–75 s à puissance 2 » ; (5) HUD : repères de phase aux tiers dans `HudBoss` ; (6) mêmes phases en 2D (échelle 30 %).
- *Vérification* : captures à 60 % et 30 % : couleur d'anneau différente ; en autoplay puissance 2 : ≥ 30 s entre l'arrivée du boss et VICTOIRE ; `HudBoss.update_boss(active, ratio)` inchangée ; `selftest_*` verts.

### D. Effets (FX)

**FX-01 — Lignes de vitesse, flou radial, traînée du balai** · Effort M · Impact 4 · Risque faible
- *Constat* : la ville défile à 18 m/s sans impression de vitesse ; seules des étincelles tombent du balai (`rapport_vol_n1.png`) ; aucune traînée.
- *Proposition* `[C✔F✔]` : (a) 40 quads étirés (`fx_glow` étiré en z, 4–8 m, alpha 0,12–0,25) en `MultiMesh` ou `GPUParticles3D` dans une boîte 30×14×60 m autour de la caméra, défilant à `SCROLL_SPEED × 1,6`, intensité ∝ vitesse latérale lissée + `power["vitesse"]` ; (b) flou radial 6 prises dans `post_fx.gdshader` (`uv += (uv − 0.5) * speed * 0.012 * k`), `speed` 0 au repos, 0,6 max ; (c) traînée du bout du balai : ruban additif (`ArrayMesh`/`ImmediateMesh` de 24 segments suivant l'historique des positions, largeur 0,12 → 0, violet → transparent) ; **ne pas** utiliser `GPUParticles3D.trail_enabled` (non vérifié en Compatibility). Désactivables : « Effets de mouvement » (MEN-02).
- *Vérification* : capture `--power=4` : ≥ 20 traits fins convergeant vers le centre ; au repos quasi aucun ; `rapport_mesure.gd` ≥ 60 images/s.

**FX-02 — Flash et vignette de dégâts, mort plus lisible** · Effort S · Impact 5 · Risque faible
- *Constat* : `_hurt_player` (`game.gd:575`) : explosion orange + secousse 0,55 + clignotement 2 s ; rien à l'écran ; la mort bascule immédiatement sur l'écran GAME OVER.
- *Proposition* : via `post_fx` (GFX-02) : à la perte d'une vie, `damage = 1` → 0 en 0,45 s (bords rouges (0.9, 0.1, 0.08)), aberration ×3 pendant 0,15 s, flash blanc 40 ms (alpha 0,25) ; dernière vie : pulsation douce (HUD-04) ; coup absorbé par le bouclier : anneau bleu ; mort : ralenti 0,5 s + désaturation (`adjustment_saturation` 0,86 → 0,2 en 0,8 s) avant l'écran. « Réduire les flashs » : intensité ÷ 3, plus de flash blanc.
- *Vérification* : capture à +0,1 s d'un appel direct `game._hurt_player()` : bords rouges ; `post_fx.damage` retombe à 0 en < 1 s ; `game.lives` décrémenté comme avant (tests verts).

**FX-03 — Hit-stop et ralenti** · Effort S · Impact 4 · Risque moyen
- *Constat* : aucun arrêt sur image ; seule la secousse (`shake`) marque les événements. Pratique courante du « game feel » : 60–120 ms suffisent, plus long donne une impression de lag (tutoriels Godot 4 / forum).
- *Proposition* : `Game.hitstop(durée)` : `Engine.time_scale = 0.05` pendant 60–90 ms, minuteur indépendant de l'échelle (`get_tree().create_timer(d, true, false, true)`) ; déclencheurs : mort d'un esprit rouge 50 ms, sort chargé qui touche 70 ms, vie perdue 90 ms, changement de phase du boss 120 ms, dernière explosion du boss : ralenti ×0,35 pendant 0,8 s ; jamais cumulatif (max 120 ms), jamais en menu ; `GameConfig.HITSTOP_ENABLED` + option « Effets réduits ». **Remettre `Engine.time_scale = 1.0` dans `_ready`, à la pause, au `reload_current_scene` et à la sortie.**
- *Vérification* : test headless : après `hitstop(0.08)` et ~0,2 s réelles, `Engine.time_scale == 1.0` ; rejouer avec Entrée ne laisse pas de ralenti ; `selftest_*` verts.

**FX-04 — Distorsion de choc (onde qui déforme l'image)** · Effort S/M · Impact 2 · Risque faible
- *Constat* : les ondes de choc sont des anneaux additifs (`fx_ring.gdshader`) ; l'image elle-même ne se déforme jamais.
- *Proposition* : uniforms `shock_center`, `shock` (0 → 1) dans `post_fx.gdshader` : `uv += normalize(d) * sin((r - shock * 0.8) * 40.0) * 0.012 * (1.0 - shock)` limité à un anneau ; une seule onde à la fois ; déclenchée par la mort du boss, l'activation du bouclier (faible), la mort des gros esprits (très faible) ; centre = `camera.unproject_position(pos) / taille_viewport`. Coupée par « Effets réduits ».
- *Vérification* : capture à +0,15 s de `Effects.boss_death` : arêtes de façades visiblement déformées en anneau ; fps ≥ 60.

**FX-05 — Explosions : écrasement blanc et photosensibilité** · Effort S · Impact 3 · Risque faible
- *Constat* : `rapport_fx_boss_2.png` : la mort du boss remplit ≈ 40 % de l'écran de blanc pur (additif × tonemap filmic) ; 9 explosions + 1 finale en 1,7 s ≈ 6 éclairs/s (`Effects.boss_death`, intervalle 0,17 s) : au-dessus du seuil « pas plus de 3 flashs par seconde sur une grande surface » (Xbox Accessibility Guideline 118, WCAG 2.3.1). L'explosion ordinaire (`rapport_fx_explosion_2.png`) est correcte.
- *Proposition* : (1) plafonner `flash_size` (limite 9 → 6) et l'énergie à 1,6 dans `Effects.explosion` ; (2) intervalle entre explosions du boss 0,17 → 0,3 s (≈ 3,3/s) ; (3) cœur plus coloré (`hot = (1.0, 0.85, 0.6)`) ; (4) 30 débris en `MultiMesh` ; (5) option « Réduire les flashs » : énergie × 0,5, flash plein écran supprimé. **Garder** `Effects.boss_death` qui fait trembler la caméra (`selftest_effects` : total 5,05).
- *Vérification* : `preview_fx boss` (captures t = 0,6 à 1,2 s) : zone blanche saturée ≤ 20 % de l'image ; ≤ 3,5 explosions/s ; `selftest_effects` vert.

**FX-06 — Budget de lumières dynamiques** · Effort M · Impact 2 · Risque faible
- *Constat* : 37–42 `OmniLight3D` visibles en permanence (lampadaires, étoile rouge, aura, lueur du balai, un par sort, un par effet) ; en Compatibility le coût grimpe avec le nombre de lumières par objet (limite par défaut 8) et les ombres l'aggraveraient.
- *Proposition* : gestionnaire `FxLights` : au plus 12 lumières transitoires simultanées (`Effects.light` refuse ou réduit au-delà, priorité aux plus proches/plus fortes) ; `distance_fade` des lampadaires (début 80 m, longueur 20 m) ; une seule lumière pour l'ensemble des ennemis (boss + esprit rouge le plus proche) ; l'éventail ne porte qu'une lumière (déjà le cas).
- *Vérification* : `rapport_mesure.gd --power=4` : `lumieres_omni` ≤ 30 ; images/s non dégradées.

### E. HUD

**HUD-01 — Étiquette « BOUCLIER ACTIF » tronquée et textes qui se touchent** · Effort S · Impact 3 · Risque faible
- *Constat* : `rapport_hud_actif.png` et `rapport_hud_boss_bas.png` : « BOUCLIER ACTI » (le « F » est coupé) en bas à droite : `hud_shield.gd` `_draw` dessine `"BOUCLIER ACTIF"` en 18 px dans une largeur de 140 px, trop courte ; `rapport_fx_jeu_1.png` : « CADENCE » et « MAX » se touchent dans la plaque des bonus.
- *Proposition* : largeur 190 px (x = `c.x − 95`) ou police 16 ; même correctif pour « BOUCLIER PRÊT » ; `HudBonuses` : nom en 17 px ou « MAX » décalé ; **nouveau test `tests/selftest_hud_fit.gd`** : pour chaque libellé du HUD (3 modes de commandes) `HudDraw.text_width(s, size) <= largeur allouée`.
- *Vérification* : `preview_hud actif 0` et `actif 2` (« Clic droit ») : « BOUCLIER ACTIF » entier ; le test échoue si on remet une largeur de 140.

**HUD-02 — Pile de plaques en haut au centre qui masque le boss** · Effort M · Impact 4 · Risque faible
- *Constat* : barre du boss (y 16–100), titre de niveau (y 112–224) et jusqu'à 2 messages (y 224–394) = 55 % de la hauteur à 1280×720 (`rapport_hud_boss_bas.png`, état synthétique de `preview_hud`) ; ils couvrent la zone où apparaît le boss et le viseur ; le message d'atterrissage tient sur 2 lignes.
- *Proposition* : (1) `HudToast` déplacé en bas-centre (au-dessus de l'orbe/bouclier, y = bas − 160) en plaques de 20 px, un seul message à la fois pendant le boss ; (2) titre de niveau : plaque compacte (56 px), 2,2 s au lieu de 3,5 s, supprimé pendant le boss ; (3) conseils courts + keycaps (`HudDraw.keycap`) au lieu de phrases ; (4) hauteur totale du haut-centre ≤ 25 % de la hauteur de fenêtre. Conserver `Hud.toast(text, color, kind)` et `Hud.flash(text)`.
- *Vérification* : `preview_hud boss_bas` à 1280×720 : la zone centrale y ∈ [100, 400] est libre sauf un message ; `selftest_screen_menu` vert (`game.hud.visible`).

**HUD-03 — Scores flottants à l'endroit du kill** · Effort M · Impact 4 · Risque faible
- *Constat* : le score ne se montre qu'en haut à gauche ; rien à l'endroit de l'explosion ; l'étiquette 3D des bonus est minuscule à distance (`rapport_niveau2.png` : « FORCE » à peine lisible).
- *Proposition* : `HudPopups` (Control plein écran, `mouse_filter = IGNORE`, pool de 12) : à chaque kill, « +100 » / « +300 » (couleur de l'ennemi, taille 22 → 30 selon la valeur) à `camera.unproject_position(enemy.position)`, monte de 40 px, s'efface en 0,7 s, rebond d'échelle 0,6 → 1,1 → 1,0 ; bonus ramassé : icône (`HudDraw.glyph`) + nom de taille constante à l'écran ; ajouter `Hud.popup(texte, position_monde, couleur)` sans toucher `update_stats`.
- *Vérification* : capture 0,2 s après un kill : « +100 » près de l'explosion ; ≤ 12 popups simultanés ; `Hud` : signatures existantes inchangées.

**HUD-04 — Alerte de vie faible** · Effort S · Impact 3 · Risque faible
- *Constat* : à 1 vie, seul le cadre des vies clignote en haut à gauche (`hud_lives.gd`).
- *Proposition* : à 1 vie, bords rouges pulsés par `post_fx.damage` (0,12–0,25 à 1 Hz), tremblement de 2 px du cadre des vies, texte « DERNIÈRE VIE » 1 s au passage ; effet **léger** (les critiques du « red screen of almost death » rappellent qu'un effet trop lourd gêne ; la vignette est sous le HUD et ne le masque pas) ; réduit par « Réduire les flashs ».
- *Vérification* : capture avec `lives = 1` : vignette ≤ 25 % d'opacité sur les bords, HUD intact.

**HUD-05 — Bonus : apparition animée et mode compact** · Effort M · Impact 3 · Risque faible
- *Constat* : 4 plaques de bonus = 220 px de hauteur dans le coin (`rapport_vol_n1.png`) ; à la collecte : toast + onde, mais rien ne relie le bonus ramassé à sa ligne du HUD.
- *Proposition* : (1) une icône (`glyph` + médaillon) vole de la position écran du bonus vers sa ligne en 0,45 s (ease-out + petite traînée), la pastille s'allume ensuite (pop + anneau) ; (2) mode compact (≥ 3 bonus ou fenêtre < 1000 px) : une ligne d'icônes de 36 px avec pastilles (≈ −150 px de hauteur) ; (3) « MAX » : scintillement doré 0,5 s ; (4) bouclier prêt : lueur + touche mise en évidence. Garder `set_power`, `set_shield`, `set_bonuses`, `bonus_summary`.
- *Vérification* : `preview_hud max` à 960×540 : bloc bonus ≤ 25 % de la hauteur ; capture à +0,2 s d'un `_collect` : icône en vol.

**HUD-06 — Indicateurs directionnels des dangers** · Effort M · Impact 4 · Risque moyen
- *Constat* : aucun repère pour les boules ennemies qui s'approchent (minuscules à 60–100 m), pour les esprits hors cadre (à x = ±9 la moitié de l'avenue est hors champ), ni pour l'imminence d'un impact ; `rapport_dropall.png` : boule géante près de la caméra.
- *Proposition* : `HudThreats` (Control plein écran) : (a) chevrons sur le bord de l'écran pour les `enemy_shots` qui toucheront la sorcière dans < 0,8 s (projection → bord le plus proche, opacité ∝ proximité, max 6) ; (b) petits triangles en haut pour les vagues qui entrent ; (c) arc de danger autour du viseur à < 12 m ; (d) pas de couleur seule : forme (chevron) + taille ; (e) contraste élevé en option.
- *Vérification* : capture avec un tir ennemi imminent hors champ : chevron au bord ; ≤ 6 chevrons ; aucune collision avec `selftest_*`.

**HUD-07 — Transitions de niveau et bilan** · Effort M · Impact 3 · Risque faible
- *Constat* : `Niveau terminé !` 3 s (`_clear_timer`) puis le niveau suivant démarre sans transition ; la victoire n'affiche que le score.
- *Proposition* : pendant `State.LEVEL_CLEAR`, plaque de bilan 2,5 s (esprits vaincus x/y, vies perdues, « sans coup reçu : +1000 ») puis balayage de wax (shader canvas : une bande de cercles wax traverse l'écran en 0,5 s) vers le titre du niveau suivant ; compter dans `game.gd` (`kills`, `hits_taken`).
- *Vérification* : capture à t = 1 s de `LEVEL_CLEAR` : bilan visible ; `_load_level` toujours appelé ; `selftest_*` verts.

**HUD-08 — Accessibilité de l'interface (taille, contraste, lisibilité à 960×540)** · Effort M · Impact 3 · Risque faible
- *Constat* : libellés de 17–24 px de base, « SORT CHARGÉ » 18 px non gras ; à 960×540 (échelle 0,75) ≈ 13 px effectifs (`rapport_960.png`) ; aucune option de taille ni de contraste ; plaques à opacité fixe 0,82. Points positifs : icônes de bonus distinctes par forme, textes avec contour sombre, contraste texte/plaque élevé.
- *Proposition* : taille minimale 20 px de base ; option « Taille de l'interface » 100/125/150 % (par exemple `Window.content_scale_factor` ou `scale` des `Control` racines) ; « Contraste élevé » : plaques opaques (0,95) + contour blanc 2 px sur les projectiles ennemis (ENN-02) ; vérifier le contraste texte/plaque ≥ 4,5:1.
- *Vérification* : capture 960×540 : plus petit texte ≥ 14 px effectifs ; option 150 % : aucune plaque coupée à 960×540.

### F. Menus (MEN)

**MEN-01 — Écran de pause** · Effort M · Impact 5 · Risque moyen
- *Constat* : `game.gd:108` : Échap = `get_tree().quit()` immédiat, y compris en pleine partie ; pas de pause sur perte de focus ; impossible de revoir les commandes.
- *Proposition* : ajouter `State.PAUSED` **à la fin** de l'enum (les tests lisent `game.State`) ; en `PLAYING`/`LEVEL_CLEAR`, Échap → `get_tree().paused = true`, `Menu.process_mode = PROCESS_MODE_ALWAYS`, `menu.show_menu("PAUSE", …, ["Reprendre", "Commandes", "Taille de l'écran", "Options", "Quitter"])` ; Échap aux écrans de départ/titre : quitter comme aujourd'hui ; `NOTIFICATION_APPLICATION_FOCUS_OUT` → pause automatique ; curseur visible ; « Commandes » rouvre le menu des commandes puis revient (`ControlScheme.apply`).
- *Vérification* : nouveau `tests/selftest_pause.gd` : Échap en partie → `get_tree().paused == true`, `witch.position` et `level_time` figés 0,5 s, « Reprendre » restaure ; `selftest_screen_menu` (flux CONTROLS → SCREEN → TITLE) toujours vert.

**MEN-02 — Options persistantes (en deux temps)** · Effort L · Impact 4 · Risque moyen
- *Constat* : aucune option ; commandes et taille choisies une fois au lancement puis figées (`ControlScheme.chosen`).
- *Proposition* : **02a (lot 1, sans interface)** classe statique `Settings` (comme `ControlScheme`) sauvegardée dans `user://aku_settings.cfg` (`ConfigFile`) : `shake` (0–100 %), `reduce_flashes`, `reduce_motion`, `quality` (1 bas : sans post-fx/ombres ; 2 normal ; 3 haut : ombres directionnelles + MSAA 2×), `hud_scale`, `high_contrast`, `aim_assist`, `game_speed` (80–100 %), `vibration`, `seen_tips`. **02b (lot 3)** écran « Options » (lignes cyclables ←/→ ou clic) accessible depuis la pause et par la touche O depuis le titre (ne pas changer le contenu de l'écran titre testé). Les tests doivent forcer les valeurs par défaut (`Settings.use_defaults()` au démarrage de chaque script de test, ou lecture désactivée en `--headless`) pour ne pas dépendre d'un fichier présent sur la machine.
- *Vérification* : « Secousse » à 0 % → `_camera.h_offset == 0` après `shake(1.0)` ; quitter/relancer conserve les valeurs ; tests verts avec un fichier de réglages exotique présent.

**MEN-03 — Souris dans les menus** · Effort S/M · Impact 3 · Risque faible
- *Constat* : toutes les lignes ont `mouse_filter = IGNORE` (`menu.gd` ~385) : aucun clic possible, y compris en mode « Souris » où la main est déjà sur la souris.
- *Proposition* : lignes de choix en `MOUSE_FILTER_STOP` ; `mouse_entered` → sélection (signal `Menu.row_hovered(i)` relayé à `game._choice`) ; clic gauche = valider ; clic sur l'invite « Entrée pour commencer/rejouer » ; survol : mini pop du disque ; le clavier reste inchangé.
- *Vérification* : test `selftest_menu_mouse.gd` : `Input.parse_input_event` d'un clic sur la 2e ligne change `menu.selected` puis valide ; `selftest_screen_menu` vert.

**MEN-04 — Écrans de fin plus riches** · Effort M · Impact 3 · Risque faible
- *Constat* : GAME OVER et VICTOIRE montrent cause + score (`rapport_menu_gameover.png`, `rapport_boss.png`) ; ni meilleur score, ni statistiques, ni choix.
- *Proposition* : meilleur score dans `user://aku_best.cfg` ; lignes « Niveau atteint », « Esprits vaincus », « Meilleur score » et bannière « Nouveau record ! » (pop + étincelles dorées) ; **signature compatible** `show_game_over(cause, score, lock := 0.0, stats := {})` et `show_victory(score, lock := 0.0, stats := {})` ; victoire : rang en chapeaux (1–3 selon les vies) ; Entrée rejoue toujours (délai `END_LOCK_TIME`).
- *Vérification* : `preview_menu gameover` : « Meilleur score » visible ; `selftest_screen_menu` (appelle `show_victory(1234, 0.0)`) vert.

**MEN-05 — Vie et transitions dans les menus (basse priorité)** · Effort M · Impact 2 · Risque faible
- *Constat* : fond = ville figée sous un voile, caméra près d'une façade (`rapport_menu_commandes.png`) ; transitions = fondu/zoom 0,4 s.
- *Proposition* : sorcière qui traverse le fond sur l'écran titre ; léger travelling de la caméra de fond (dérive ±0,5 m) en la reculant des façades ; balayage de wax entre écrans (HUD-07) ; étiquettes de commandes qui apparaissent en cascade (35 ms) ; éclat qui passe sur le logo toutes les 3 s.
- *Vérification* : deux captures du titre espacées de 2 s montrent un fond différent ; fps ≥ 60 ; `selftest_screen_menu` vert.

### G. Interactions et « game feel » (JEU)

**JEU-01 — Réactivité : accélération douce, tampon d'entrée, atterrissage prévenu** · Effort M · Impact 4 · Risque moyen
- *Constat* : `witch.gd:147-177` : `position += dir * step` : vitesse instantanée (arrêt net) → précis mais robotique ; saut/décollage au double appui 0,35 s ; atterrissage involontaire dès y ≤ −3,3 alors que `PLAY_MIN.y = −4` (la souris en bas atterrit sans le vouloir).
- *Proposition* : vitesse lissée `vel = vel.move_toward(dir * speed, accel * dt)` avec accélération 70 m/s² (≈ 0,14 s pour atteindre 10 m/s) et décélération 90 m/s² (≈ 0,11 s) ; `vel` alimente SOR-03, SOR-04 et FX-01 ; tampon d'entrée 0,1 s pour le saut ; atterrissage : avertissement (ombre au sol, GFX-03, + poussière) quand `y < LAND_TRIGGER_Y + 0.8` et hystérésis (descendre sous le seuil 0,15 s) ; **conserver `steer()`, `mouse_steer()` (statique), `mode`, `_set_mode`, `position`** (lus par les tests).
- *Vérification* : `selftest_controls`, `selftest_run`, `selftest_obstacles` verts ; test : relâcher la touche → arrêt en ≤ 0,15 s, dérive ≤ 1,2 m ; temps d'un aller-retour gauche-droite égal à ±10 % de l'actuel.

**JEU-02 — Caméra : FOV dynamique, roulis, anticipation, secousse par bruit** · Effort M · Impact 5 · Risque faible
- *Constat* : `game.gd:182-211` : FOV fixe 70° ; la caméra ne roule jamais (la sorcière roule jusqu'à 31°) ; secousse faite de 3 sinus à fréquences fixes (périodique, artificielle) ; pieds coupés à pied (`rapport_run.png`).
- *Proposition* : (1) FOV : +3° pendant la charge, +5° 0,12 s au tir chargé, +3° au boost de vitesse, retour exponentiel (k = 8) ; (2) roulis de la caméra = 12 % du roulis de la sorcière + roulis de secousse ; (3) anticipation `look_ahead = vel.x * 0.05 m` ; (4) secousse : `FastNoiseLite` (simplex, 18 Hz) × trauma² (comme maintenant), plus une poussée directionnelle sur le coup reçu ; (5) multiplicateur `Settings.shake` ; (6) hauteur +0,6 m à pied (SOR-07) ; **garder `_trauma`, `shake(amount)` et `_apply_shake`** (`selftest_effects` lit `_trauma`).
- *Vérification* : `selftest_effects` vert ; pendant la charge `_camera.fov > 72` ; option secousse 0 : aucun décalage ; capture `--run` : pieds visibles.

**JEU-03 — Aide à la visée et lecture de l'alignement** · Effort M · Impact 4 · Risque moyen
- *Constat* : les sorts partent droit vers −Z (`game.gd:613`), le viseur = deux anneaux à 30 m sans indication d'alignement ni de hauteur ; en 3D le plus dur est de juger x/y d'un ennemi à 60–100 m ; à la souris le curseur pilote le mouvement, pas la visée. Les rail shooters s'appuient sur un verrouillage ou un retour de viseur (Panzer Dragoon, Rez) ; Star Fox Zero rappelle que dissocier visée et mouvement est un choix de conception.
- *Proposition* : (a) viseur réactif : un ennemi dans le cône (|Δx|,|Δy| < rayon + 0,8 m au z de l'ennemi) → viseur blanc chaud + anneau qui se resserre + crochet autour de l'ennemi (projection HUD) ; (b) trait fin vertical viseur → sol + ombre (GFX-03) ; (c) option « Visée assistée » (MEN-02) : courbure des sorts jusqu'à 5°/s vers l'ennemi le plus proche à ≤ 1,5 m du tracé, désactivée par défaut ; (d) anneau de charge autour du viseur (se remplit en 1 s, éclat à « prêt ») car l'orbe du coin est loin de l'œil (`HudOrb` conservé).
- *Vérification* : capture avec un ennemi aligné : viseur blanc + crochet ; avec assistance 0 les collisions sont identiques (`selftest_*` verts).

**JEU-04 — Retour d'information : au moins deux retours par action** · Effort M · Impact 4 · Risque faible
- *Constat* : tir (flash + étincelles ✔), charge (orbe ✔), touche (impact ✔), kill (explosion + secousse ✔), dégâts (explosion + secousse, rien d'autre), bonus (onde + message ✔), bouclier (bulle ✔), annulation de tirs (clash ✔) : manquent hit-marker, recul, vibration, popup, hit-stop, vignette.
- *Proposition* (visuel / caméra / interface) : tir → recul du balai (SOR-06) ; touche → croix blanche 80 ms sur le viseur ; charge prête → éclat + FOV ; kill → popup (HUD-03) + hit-stop (FX-03) ; dégâts → vignette (FX-02) + vibration `Input.start_joy_vibration(0, 0.4, 0.7, 0.25)` (option) ; bonus → icône qui vole (HUD-05) ; clash → « +10 ». Tout désactivable via « Effets réduits ».
- *Vérification* : tableau action × retours rempli, ≥ 2 retours par action, constaté par captures/vidéo.

**JEU-05 — Difficulté et progression : plus de contenu, trois modes** · Effort L · Impact 5 · Risque moyen
- *Constat* : niveau 1 ≈ 36 s (dernière vague à 28 s + 6 s de trajet), niveau 2 ≈ 50 s (boss à 32 s) → **≈ 1 min 30 pour finir le jeu** ; 3 vies, bonus cumulables jusqu'à +4 (16 niveaux) qui rendent le jeu trop facile (autoplay puissance 4 : boss détruit en ~8 s) ; aucune difficulté choisissable.
- *Proposition* : (1) niveau 3 « La lagune » (JSON + décor CUL-02) avec un mini-boss, 60–90 s par niveau, ≈ 5 min au total ; (2) niveau 1 : +6–8 vagues avec les nouveaux types (ENN-06) ; (3) **modes** dans Options : « Conte » (5 vies, tirs ennemis ×0,8, invincibilité 3 s), « Normal » (actuel), « Défi » (2 vies, tirs ×1,2, cadence ennemie ×1,2) via multiplicateurs `GameConfig` ; (4) vagues « respiration » toutes les 3 vagues ; (5) bonus de fin de niveau (HUD-07). Le JSON existant reste valide (`time`, `type`, `count`, `x`, `y`, `pattern`, `formation`).
- *Vérification* : `--level=3` jouable ; enchaînement 1 → 2 → 3 en autoplay jusqu'à VICTOIRE ; durée totale ≥ 4 min ; `GameConfig.LEVELS` à jour ; `selftest_levels.gd` (TEC-04) vert.

**JEU-06 — Didacticiel contextuel** · Effort M · Impact 3 · Risque faible
- *Constat* : les commandes ne sont que sur l'écran titre ; en partie un seul message (atterrissage) ; tir chargé, bouclier, atterrissage/décollage jamais enseignés.
- *Proposition* : 4 invites, une seule fois par installation (`Settings.seen_tips`), en keycaps : t = 2 s « Lancer un sort : [Entrée] » (disparaît au 1er tir) ; 1er esprit rouge « Maintiens [Entrée] : sort chargé » ; 1er bouclier « [E] pour l'activer » ; 1er atterrissage « [Z] sauter · [Z] [Z] s'envoler ». Jamais pendant le boss ; désactivées en test.
- *Vérification* : partie neuve : les 4 invites apparaissent au bon moment ; deuxième partie : aucune ; tests verts.

**JEU-07 — Bonus : lisibilité et équilibre** · Effort M · Impact 3 · Risque faible
- *Constat* : étiquette `Label3D` 56 px × 0,011 (`bonus.gd`) ≈ 0,6 m : illisible à distance (`rapport_niveau2.png` : « FORCE ») ; l'orbe + anneau ressemble à un projectile ; chances de lâcher 20 %/55 % sans garantie ; cadence +25 %/niveau et boules +1/niveau se cumulent vite (puissance 4 = 5 boules à cadence ×2).
- *Proposition* : bonus = médaillon billboard avec le glyphe du HUD, taille écran constante, pulsation, étincelles qui montent, **jamais violet seul** ; « pity timer » (après 4 kills sans bonus, le suivant en lâche un) ; plafonner la cadence à 3 niveaux ou réduire l'éventail ; clignotement 1 s avant `DESPAWN_Z`.
- *Vérification* : capture à 40 m : glyphe ≥ 12 px de haut ; statistique sur 200 kills : ≥ 1 bonus tous les 5 kills.

**JEU-08 — Multiplicateur de combo, frôlements, score** · Effort M · Impact 4 · Risque faible
- *Constat* : points fixes (100/300/2000), aucune récompense du risque.
- *Proposition* : multiplicateur ×1 → ×5 (+1 par kill dans les 1,5 s, retombe à ×1 si touchée), puce sous le score (`HudScore`) avec anneau de temps ; **frôlement** : une boule ennemie qui passe à < 1,2 m sans toucher donne +10 et une étincelle (une fois par boule) ; +500 de fin de vague sans dégât. `game.score` reste un `int`.
- *Vérification* : autoplay : ×N s'incrémente et retombe ; capture de la puce ; `selftest_*` verts.

### H. Qualité technique (TEC)

**TEC-01 — Pré-chauffage des shaders et effets (fin des saccades de première apparition)** · Effort M · Impact 5 · Risque faible
- *Constat* : mesuré (`rapport_mesure.gd`, niveau 1 depuis t = 0, 20 s) : images de 133 ms (démarrage), 67, 33, 49 (premier ennemi), 44, 49, 59 ms ; en prévisualisation la 1ʳᵉ explosion met ≈ 500 ms (2 images/s) et la mort du boss 3 images/s. La doc Godot confirme que la Compatibility n'a ni ubershader ni précompilation de pipelines et recommande d'afficher une fois les matériaux, shaders et particules (un cadre hors champ ou sous un `ColorRect`).
- *Proposition* : classe `Warmup` appelée dans `Game._ready()` : crée hors champ (devant la caméra, sous le menu des commandes, que le joueur lit) un exemplaire de chaque `Effects.*` (petit et grand), des 3 styles de `Shot`, de chaque type de `Spirit`, du `Boss` (échelle 0,01), de chaque `Bonus`, la bulle de bouclier, les éléments du HUD (toast, bandeau, barre du boss), et chaque particule avec `emitting = true`, pendant 3–4 images, puis les libère ; aussi en mode `--screenshot`.
- *Vérification* : `rapport_mesure.gd --autoplay --level=1 --power=1 --secs=20` ne signale **aucune** ligne `HITCH` > 40 ms après t = 3 s ; `preview_fx explosion` : première capture ≥ 60 images/s ; `selftest_effects` vert.

**TEC-02 — Budget de dessin (appels, objets)** · Effort M · Impact 3 · Risque moyen
- *Constat* : 1600 appels de dessin à vide, 2000–2900 avec puissance 4 ; 3000 à 10 000 objets ; ≈ 2300 nœuds ; chaque immeuble a plusieurs surfaces avec des `ShaderMaterial` ; chaque lampadaire = 3 nœuds + lumière + sphère.
- *Proposition* : (1) `visibility_range_end` (avec fondu) : immeubles de 2e rangée > 220 m, props > 160 m (déjà cachés par la brume) ; (2) `MultiMeshInstance3D` pour les props identiques (bancs, bennes, buissons, bouts de lampadaires) ; (3) moins de segments pour les petites sphères de lueur (6×3) ; (4) une lumière par volée de sorts (déjà). Objectif : ≤ 1500 appels de dessin en `--power=4`, ≤ 3000 objets en moyenne, sans changement visuel.
- *Vérification* : `rapport_mesure.gd --power=4` : `appels_dessin_moy ≤ 1500` ; captures identiques (±1 %) ; `selftest_obstacles` vert (**conserver `city._cars`, `_colliders`, `colliders_near`**).

**TEC-03 — Matériaux partagés, pools et shaders sans doublon** · Effort L · Impact 3 · Risque moyen
- *Constat* : `Effects.glow_material/ring/bolt_material` créent un `ShaderMaterial` neuf à chaque appel (chaque sort, chaque effet) ; les fonctions `hash13/vnoise/fbm` sont copiées dans `fx_bolt`, `fx_fire`, `fx_shield` ; le billboard `MODELVIEW_MATRIX` est copié dans `fx_glow`, `fx_ring`, `fx_smoke` ; `get_nodes_in_group` est appelé 6–8 fois par image dans `game.gd` ; `Spirit._build` fait `load()` + `instantiate` à chaque apparition.
- *Proposition* : (1) `shaders/fx_common.gdshaderinc` avec `#include` (bruit + billboard) ; (2) cache statique de matériaux dans `Effects` pour ceux sans paramètre animé ; (3) pools pour `Shot` et `FxLife` — **attention** : `selftest_effects` exige que chaque effet « se détruise tout seul » : si un pool est introduit, adapter l'assertion (« retourne au pool ») sans l'affaiblir ; (4) `preload` des `PackedScene` ; (5) lire une fois par image `_enemies`, `_player_shots`, `_enemy_shots`. **Ne pas** utiliser `instance uniform` (non vérifié en Compatibility).
- *Vérification* : `rapport_mesure.gd` : p99 et pire image ≤ avant ; tous les tests verts ; captures identiques (±1 %).

**TEC-04 — Tests manquants et documentation exacte** · Effort M · Impact 3 · Risque faible
- *Constat* : aucun test pour le HUD (le bogue HUD-01 est passé), les JSON de niveaux, la pause, la souris dans les menus, les réglages ; README : l'exemple `--level=2 --time=36` saute le boss (apparu à 32 s) et affiche VICTOIRE (`rapport_boss.png`, `rapport_boss_b.png`).
- *Proposition* : ajouter `tests/selftest_hud_fit.gd`, `selftest_levels.gd` (chaque JSON se charge, `type` connu, `time` croissant, un seul boss, présent dans le dernier niveau), `selftest_pause.gd`, `selftest_menu_mouse.gd`, `selftest_settings.gd` (aller-retour `user://` avec un chemin de test), `selftest_telegraph.gd` ; copier `rapport_mesure.gd` en `tools/perf_probe.gd` ; README : `--time=31` pour le boss, pause/options/difficultés, shader `post_fx` ; mettre à jour `assets/CREDITS.md` si assets ajoutés.
- *Vérification* : les nouveaux tests existent, passent, et échouent quand on réintroduit le défaut (largeur 140 px de « BOUCLIER ACTIF » → `selftest_hud_fit` rouge) ; l'exemple README avec `--time=31` donne une capture du boss comme `rapport_boss_a.png`.

### J. Authenticité et respect culturel (CUL)

**CUL-01 — Vie de rue de Cotonou : taxi-motos, enseignes peintes, fils et pagnes** · Effort L · Impact 4 · Risque moyen
- *Constat* : le décor est une ville générique (KayKit) ; hors la robe wax, quelques palmiers et l'étoile rouge lointaine, rien n'est identifiable comme béninois (`rapport_vol_n1.png`).
- *Proposition* (profane, quotidien, en code) : (1) **taxi-motos** : moto simplifiée (2 roues en cylindres, cadre, réservoir, phare) + conducteur en gilet jaune (capsule + sphère) circulant sur les voies, ≈ 30 % des véhicules, mêmes règles de collision que les voitures (`kind` « moto », hauteur 1,1 m, demi-largeur 0,35, message « Percutée par un taxi-moto ») ; le gilet jaune des conducteurs est un trait bien connu (Wikipédia « Zémidjan », Le Petit Journal Cotonou) ; **écrire « taxi-moto » dans le jeu** ; « zémidjan » est un mot d'origine fon entré dans le français du Bénin : acceptable en commentaire de code ou crédits seulement ; **ne pas** employer « kekeno » ni d'autres mots fon ; (2) **enseignes peintes en français** (« PHARMACIE », « ALIMENTATION », « COUTURE », « COIFFURE », « CYBER », « BOUTIQUE », « QUINCAILLERIE ») : plaques `Label3D`/quads au bord wax, lettres un peu irrégulières ; **aucune marque réelle** (opérateurs, banques), aucune politique ; (3) fils électriques tendus entre poteaux (lignes fines), pagnes aux balcons (quads wax animés par `wave`), réservoirs d'eau sur les toits (déjà), parasols.
- *Vérification* : capture : ≥ 3 taxi-motos visibles, enseignes lisibles à 40 m ; `selftest_obstacles` vert (`city._cars` toujours une liste de véhicules ; les motos y sont ajoutées sans casser le test « vue 2D : une voiture cachée »).

**CUL-02 — Niveau 3 : bord de lagune / marché de nuit** · Effort L · Impact 3 · Risque moyen
- *Constat* : le boss s'appelle « Esprit du Lac Nokoué » mais aucun décor n'évoque la lagune ; Dantokpa est le plus grand marché à ciel ouvert d'Afrique de l'Ouest (Wikipédia, PPS), au bord de la lagune.
- *Proposition* : décor du niveau 3 (JEU-05) : quai, pirogues, étals à parasols éclairés par des lanternes, bâches colorées, pagnes suspendus ; eau = plan sombre avec reflets additifs de lanternes (pas de SSR) ; **éviter** tout « marché des fétiches » et tout objet cérémoniel (statuettes, crânes d'animaux, calebasses rituelles) ; aucun personnage réel identifiable.
- *Vérification* : `--level=3` : décor distinct, lanternes allumées, aucune statuette ni objet cultuel ; revue visuelle.

**CUL-03 — Wax : trois motifs, sans sens inventé** · Effort M · Impact 2 · Risque faible
- *Constat* : un seul motif (cercles concentriques de `wax.gdshader`) sert partout : robe, foulard, HUD, menus ; les wax réels vont de l'abstrait aux objets du quotidien (éventails, clés…) et le sens d'un motif varie selon le pays et la langue (recherche de Cambridge/ASR ; Fondation Zinsou).
- *Proposition* : uniform `pattern` (0/1/2) dans `wax.gdshader` : cercles (actuel), **éventails** (demi-cercles concentriques), **losanges/damier fleuri** ; foulard ≠ robe ; bandes de menu variées ; **ne pas inventer de noms de pagnes ni de proverbes ni attribuer de sens** ; palette actuelle conservée.
- *Vérification* : `preview_look` : robe et foulard de motifs différents ; compile en Compatibility.

**CUL-04 — La Place de l'Étoile Rouge comme repère de fin de niveau 1** · Effort M · Impact 3 · Risque faible
- *Constat* : le monument existe déjà (étoile rouge à ≈ 150 m, quasi invisible : petit point rouge dans `rapport_vol_n1.png`) ; c'est un lieu réel (carrefour de cinq routes, 1976, ère socialiste, lié à l'histoire politique du pays).
- *Proposition* : au dernier tiers du niveau 1, la place se rapproche (rond-point éclairé, étoile qui brille) et le niveau se termine « à ses pieds » ; **aucun combat sur le monument**, pas de monument abîmé ; texte neutre (« la Place de l'Étoile Rouge »).
- *Vérification* : `--level=1 --time=26` : le monument est visible et lisible ; il n'est jamais touché par un effet.

**CUL-05 — Garde-fous narratifs et vocabulaire** · Effort S · Impact 4 · Risque faible
- *Constat* : « sorcière » + « esprits » + « Cotonou » : la sorcellerie est dans la vie réelle un sujet sensible en Afrique de l'Ouest (accusations contre des femmes) et le vodun est une religion vivante ; le boss « L'Esprit du Lac Nokoué » mêle un lieu réel et des esprits d'eaux qui relèvent, au Bénin, de pratiques religieuses. Le jeu est clairement un conte (chapeau pointu d'archétype européen).
- *Proposition* (écriture, pas de refonte) : (1) sous-titre « un conte de nuit » sur l'écran titre ; les ennemis sont des **spectres/ombres** de fantasy (squelettes), jamais présentés comme des divinités ; (2) aucun objet cérémoniel, statuette, masque, symbole sacré, scène de rituel ; (3) le boss reste un spectre de brume sans attribut de divinité des eaux (pas de forme de sirène, serpent, cauris) ; **décision humaine** : envisager `GameConfig.BOSS_NAME` → « Le Spectre de la lagune » (ligne 121 ; non lu par les tests) — ne pas renommer sans accord du propriétaire ; (4) wax et appliqué = textile profane ; (5) **pas d'emblèmes royaux de l'ancien Dahomey** copiés : le palais d'Abomey et ses appliqués inspirent la *technique* (aplats cousus, bords piqués) seulement (Smithsonian, British Museum, Getty) ; (6) aucun mot fon/yoruba/goun.
- *Vérification* : revue de texte (`grep` sur `scripts/` et `levels/` : aucun mot hors français courant) ; aucun asset ajouté ressemblant à un objet cultuel.

### I. Audio (non appliqué dans cette passe — pistes seulement)

**AUD-00 — Liste des pistes sonores à prévoir plus tard** (rien à implémenter maintenant ; prévoir seulement des points d'appel faciles : signaux de `Witch`, `Effects`, `Hud`, `Menu`, `Game`).
- *Effets* : sort (3 variantes, hauteur aléatoire), charge (montée sur 1 s), sort chargé, impact crâne / guerrier, explosions (petite, grosse), mort du boss, ramassage (un son par type de bonus), bouclier (activation, boucle, alerte de fin), dégât (choc grave + sifflement), mort, vie faible (battement discret), atterrissage, pas de course, saut, décollage, vent du balai (boucle dont le volume suit la vitesse), miaulement (rare), télégraphie ennemie (tintement montant), apparition d'ennemis, annulation de tirs (clash), UI (survol, valider, retour, pause), score (tic).
- *Ambiance* : rue de nuit (insectes, circulation lointaine, klaxons lointains, rumeur de ville) en boucle ; spatialisation `AudioStreamPlayer3D` pour les ennemis.
- *Musique* : 3 boucles (menu, niveau, boss) ; **éviter** tambours/chants cérémoniels ou extraits de musique sacrée ; compositions originales ou CC0/OFL créditées.
- *Mixage* : bus SFX / Musique / Ambiance, ducking pendant l'intro du boss, options de volume dans MEN-02.

---

## 4. Plan d'implémentation en lots (ordonnés par rapport impact / effort)

Règle commune à tous les lots : avant et après chaque lot, lancer **les 7 commandes de test** (§2.3-6), `rapport_mesure.gd` (§2.5) avec `--power=4`, et refaire les captures citées dans le lot ; écrire dans `.godot/shots/` avec un préfixe différent (`lotN_`). Chaque lot est validable seul et laisse le jeu jouable.

| Lot | Contenu | Fiches | Effort total | Critères de validation du lot |
|---|---|---|---|---|
| **1 — L'image (le plus rentable)** | Nuit étalonnée, post-traitement, lune/ciel, flaques de lumière, tache d'ombre, correctif HUD, pile centrale du HUD, pré-chauffage, contour de la sorcière, projectiles ennemis lisibles, flashs plafonnés, classe `Settings` sans interface, garde-fous de texte | GFX-01, GFX-02, GFX-03 (tache seulement), GFX-04, GFX-05, HUD-01, HUD-02, TEC-01, SOR-02, ENN-02, FX-05, MEN-02a, CUL-05 | ≈ 1,5 jour | Captures `--level=1 --time=10 --power=2` et `--level=2 --time=31` visiblement plus nocturnes ; « BOUCLIER ACTIF » complet ; zone centrale du HUD libre ; ≥ 60 images/s en `--power=4` ; **aucun `HITCH` > 40 ms après 3 s** ; 7 tests verts |
| **2 — Le toucher** (game feel) | Inertie, caméra dynamique, vignette de dégâts, hit-stop, scores flottants, alerte de vie faible, visée lisible, retours d'information, lignes de vitesse | JEU-01, JEU-02, FX-02, FX-03, HUD-03, HUD-04, JEU-03, JEU-04, FX-01, HUD-06 | ≈ 2 jours | Une perte de vie = bords rouges + secousse + hit-stop ; un kill = popup + explosion ; `Engine.time_scale` toujours revenu à 1 ; arrêt net ≤ 0,15 s ; tests verts (surtout `selftest_run`, `selftest_controls`, `selftest_obstacles`) |
| **3 — Pause, options, menus, accessibilité** | Pause, écran d'options, souris dans les menus, écrans de fin riches, HUD accessible, bonus animés, bilans de niveau, nouveaux tests | MEN-01, MEN-02b, MEN-03, MEN-04, MEN-05, HUD-05, HUD-07, HUD-08, TEC-04 | ≈ 2 jours | Échap en partie = pause (aucun quit) ; options persistantes ; clic souris dans les menus ; `selftest_pause`, `selftest_menu_mouse`, `selftest_hud_fit`, `selftest_settings` verts ; flux CONTROLS → SCREEN → TITLE intact |
| **4 — La sorcière** | Posture de vol, banking, secondaires, chat, animations d'action, à pied, identité | SOR-01, SOR-03, SOR-04, SOR-05, SOR-06, SOR-07, SOR-08 | ≈ 3 jours | `preview_look` : tronc penché, mains sur le manche, chat visible de dos, foulard réactif ; pieds visibles à pied ; tests verts ; fps inchangés ±3 % |
| **5 — Esprits et boss** | Télégraphie, entrées, dissolution, lisibilité, boss intro et phases, distorsion, budget de lumières | ENN-01, ENN-03, ENN-04, ENN-05, ENN-07, ENN-08, FX-04, FX-06 | ≈ 3 jours | Anneau avant chaque tir ; mort par dissolution sans casser la fin de niveau ; boss : ≥ 30 s à puissance 2 et 3 phases visibles ; `selftest_telegraph` vert |
| **6 — Contenu et culture** | Niveau 3, difficulté, didacticiel, bonus, combo, variété d'ennemis, taxi-motos et enseignes, wax, Étoile Rouge, façades, ambiance, vue 2D | JEU-05, JEU-06, JEU-07, JEU-08, ENN-06, CUL-01, CUL-02, CUL-03, CUL-04, GFX-06, GFX-07, GFX-08 | ≈ 4–5 jours | Jeu complet ≥ 4 min ; 3 niveaux en autoplay jusqu'à VICTOIRE ; `selftest_levels` vert ; revue culturelle (§3 CUL-05) |
| **7 — Technique lourde** | Budget de dessin, matériaux partagés et pools, ombres directionnelles en option qualité haute | TEC-02, TEC-03, GFX-03 (ombres) | ≈ 2 jours | `appels_dessin_moy ≤ 1500` en `--power=4` ; p99 ≤ avant ; captures identiques ±1 % ; ombres seulement en qualité 3 |

Dépendances : GFX-02 (post-traitement) avant FX-01/02/04 et HUD-04 ; JEU-01 (vitesse lissée) avant SOR-03/04 et FX-01 ; MEN-02a (`Settings`) avant FX-02/03/05 pour pouvoir les réduire ; ENN-06 avant JEU-05 et ENN-08 (rôdeurs invoqués) ; SOR-01 avant SOR-06.

---

## 5. Ce qu'il ne faut PAS faire (régressions à éviter)

**Noms et interfaces lus par les tests existants (ne pas renommer, ne pas retirer, ne pas changer de signature) :**
- `Game` : `lives`, `score`, `state`, `State` (**ajouter** `PAUSED` à la fin de l'enum, ne pas décaler les valeurs), `menu`, `hud`, `witch`, `world`, `_choice`, `_end_lock`, `_trauma`, `shake()`, `_start_game()`, `_hurt_player()`, `_check_obstacles()`, `_bonus_text()`, `_set_side_view()`, `_city`, `_camera`, et le fait qu'après `reload_current_scene()` il n'y ait aucune erreur (`selftest_restart` compte les `ERROR`).
- `Witch` : `mode` / `Mode`, `position`, `shield`, `shield_ready`, `invincible`, `activate_shield()`, `apply_bonus()`, `start_running()`, `start_jump()`, `is_jumping()`, `jump_height()`, `feet_y()`, `_time`, `_set_mode()`, `steer()`, `Witch.mouse_steer()` (statique), `hurt()`, `controls_enabled`, `power`.
- `City` : `_cars`, `colliders_near()`, `set_side_view()`, `set_process()` ; la vue 2D cache les voitures du côté de la caméra et elles ne comptent plus pour les collisions.
- `Hud` : `update_stats(score, vies, charge, boss)`, `set_power()`, `set_shield()`, `set_bonuses()`, `bonus_summary`, `toast(texte, couleur, genre)`, `flash(titre)`, `visible`. `HudBoss.update_boss(active, ratio)`.
- `Menu` : `show_menu`, `show_title`, `show_message`, `show_game_over(cause, score, délai)`, `show_victory(score, délai)`, `hide_message`, `is_showing()`, `screen` ∈ {`menu`, `title`, `game_over`, `victory`, `message`}, `selected` (on peut ajouter des paramètres facultatifs à la fin).
- `Effects.muzzle/impact/clash/pickup/shockwave/explosion/boss_death` (signatures) ; chaque effet doit toujours « se détruire tout seul » ; `Shot.make(pos, vel, color, size, group, style, with_light)` : ≥ 2 enfants, tête (`basis`) dans le sens du tir, `shot.color` conservé ; `WitchLook.woman(animation, freeze_at)`, `Bonus.new().setup(...)`.
- `ControlScheme.setup/apply/is_mouse/chosen`, `ScreenMode.chosen` ; `GameConfig` : **ajouter** des constantes, ne pas changer ni retirer celles qui existent sans raison ; `UiStyle` : règle écrite dans le fichier (ajouter seulement).

**Comportement à préserver :**
- Le **flux des menus au premier lancement** : COMMANDES → TAILLE DE L'ÉCRAN → TITRE → jeu (`selftest_screen_menu`). Ne pas mémoriser les choix au point de sauter ces menus ; au mieux **pré-sélectionner** le dernier choix. Rejouer (Entrée) revient directement au titre sans redemander.
- Les **touches** : ZQSD / flèches / souris, E (bouclier), P (vue), Entrée (valider/tirer en ZQSD), Échap (quitte aux menus ; pause en partie après MEN-01), le délai `END_LOCK_TIME` de 1,5 s après GAME OVER / VICTOIRE.
- Tout le **mode test** : `--screenshot=`, `--autoplay`, `--level=`, `--time=`, `--delay=`, `--power=`, `--run`, `--view=2d`, `--drop-all`, `--no-fire` ; en autoplay le joueur reste **invincible** (`_hurt_player` ne fait rien).
- Les **performances** : ≥ 60 images/s avec `--power=4` ; viser ≤ 1500 appels de dessin et ≤ 30 lumières ; pas de nouvelle saccade > 40 ms ; ne pas ajouter d'effet qui ne soit pas désactivable.
- **Compatibilité de rendu** : pas de Decal, brouillard volumétrique, SSR, SSAO, SDFGI, VoxelGI, Compositor/CompositorEffect ; **ne pas utiliser sans vérifier en Compatibility** : `instance uniform`, `GPUParticles3D.trail_enabled`, `hint_depth_texture`, LUT 3D de couleur, `Engine.time_scale` sans remise à 1.
- Le **HUD et les menus restent nets** : le post-traitement est sur la couche 0 (sous le HUD couche 1 et les menus couche 2), jamais au-dessus.
- **Accessibilité** : jamais plus de 3 flashs par seconde sur une grande surface ; ne pas transmettre une information par la couleur seule.
- **Culture** : ne pas éclaircir la peau de l'héroïne ; pas de divinité, d'objet cérémoniel, de symbole sacré, de « marché des fétiches », d'emblème royal copié ; aucun mot fon/yoruba/goun ; tout texte en français.
- **Hygiène** : pas de commit ; pas d'asset non CC0/OFL ; chaque fichier téléchargé dans un dossier neuf, traité comme non fiable ; ne pas laisser de fichiers temporaires dans le dépôt (captures et outils dans `.godot/shots/`) ; ne pas modifier ni supprimer les outils `rapport_*.gd` de l'audit (les copier si besoin).

---

## 6. Pistes non retenues pour cette passe (avec la raison)

| Piste | Raison |
|---|---|
| **Audio** (musique, bruitages, ambiance) | Explicitement hors périmètre ; liste en AUD-00 pour plus tard |
| Brouillard volumétrique, SSR, SSAO, SDFGI, VoxelGI, Compositor | Indisponibles en Compatibility (documentation Godot) ; remplacés par brouillard de profondeur, quads additifs et post-traitement canvas |
| Route mouillée par simple rugosité / spéculaire | Essayé : aucun effet visible en Compatibility (`rapport_exp_wet.png`) ; remplacé par flaques et traînées additives (GFX-05) |
| Decals (ombres, impacts au sol) | Non pris en charge en Compatibility ; quad `Sprite3D`/maillage à la place |
| Vrai flou de mouvement caméra | Nécessite un effet de compositeur (Forward+ seulement) ; remplacé par un flou radial et des lignes de vitesse |
| MSAA 4× par défaut | Coût mesuré −24 % (720p) et −32 % (1800×1000) pour un gain visible modeste (`rapport_aa_compare.png`, vignette centrale) ; proposé seulement comme option « Qualité haute » en 2× |
| FXAA | Effet à peine visible et image un peu floue (`rapport_aa_compare.png`, vignette de droite) |
| Remplacer le modèle de la sorcière par un autre | Aucun modèle CC0 plus adapté vérifié (non recherché en profondeur) ; on améliore par pose, IK, contour, accessoires et motifs |
| `SpringBoneSimulator3D` sur le FBX | La doc avertit qu'il ne faut pas mettre le squelette à l'échelle ; ici ×100 puis ×0,376 : risque élevé, laissé en option après essai |
| Traînées `GPUParticles3D.trail_enabled` | Non vérifié en Compatibility ; ruban en maillage à la place |
| `instance uniform` pour matériaux partagés | Non vérifié en Compatibility |
| Refonte du HUD ou des menus | Déjà bons (§1) ; on corrige et on complète seulement |
| Multijoueur, boutique, sauvegarde de progression complète, succès | Hors périmètre de l'audit |
| Modèle 3D de taxi-moto externe | Aucun modèle CC0 vérifié (recherche web sans résultat exploitable) ; fabriqué en code (CUL-01) |
| Marché des fétiches, rituels, masques, statuettes | Interdits par le cadre culturel du projet (vodun = religion vivante) |

---

## 7. Sources et limites de la recherche

**Remarque importante** : les pages web n'ont **pas pu être ouvertes directement** depuis cette machine (outil de lecture de pages et `curl` : « unable to verify the first certificate / SSL certificate OpenSSL verify result: unable to get local issuer certificate »). Les pages suivantes ont donc été **tentées sans succès** : `docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html`, `docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html`, `gameaccessibilityguidelines.com`. Les informations ci-dessous viennent des **résumés de recherche web** (liens fournis par le moteur de recherche) ; les faits techniques décisifs ont été **revérifiés par des expériences dans Godot 4.7.2** (étalonnage, post-traitement, ombres, flaques, halo, MSAA, hitchs, classes disponibles). Ce qui n'a **pas** été confirmé : le détail des tables de fonctionnalités par moteur de rendu dans les pages ci-dessous (je ne cite que ce que le résumé de recherche reportait), le comportement en Forward+ (pas de Vulkan ici), l'utilisation réelle de `TwoBoneIK3D` / `SpringBoneSimulator3D` sur ce modèle FBX (classes présentes, API lue par introspection, pas encore essayées), l'existence d'un modèle CC0 de taxi-moto, des sources précises sur « l'ombre du joueur dans Space Harrier » et sur les alertes de vie faible propres aux shmups (non trouvées).

**Godot — rendu, performances, outils**
- Vue d'ensemble des moteurs de rendu (glow et ajustements pris en charge en Compatibility ; brouillard volumétrique, SDFGI, LightmapGI non) : https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html — et version 4.7 : https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html
- Architecture interne du rendu : https://docs.godotengine.org/en/4.7/engine_details/architecture/internal_rendering_architecture.html
- Saccades de compilation de pipelines (Compatibility sans ubershader ni précompilation ; préchauffage par affichage préalable) : https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html
- Limites du rendu 3D : https://docs.godotengine.org/en/stable/tutorials/3d/3d_rendering_limitations.html
- Shaders qui lisent l'écran (`hint_screen_texture`, copie du tampon) : https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html ; post-traitement personnalisé : https://docs.godotengine.org/en/4.2/tutorials/shaders/custom_postprocessing.html
- Decals (non pris en charge en Compatibility ; usage « ombre en tache » décrit) : https://docs.godotengine.org/en/4.4/tutorials/3d/using_decals.html
- `SpringBoneSimulator3D` : https://docs.godotengine.org/en/4.5/classes/class_springbonesimulator3d.html
- Shaders communautaires (références, à relire avant usage) : lignes de vitesse https://godotshaders.com/shader/speed-lines-shader-for-godot-4/ · vignette et aberration https://godotshaders.com/shader/aberration-phasmophobia-effect/ · flaques https://godotshaders.com/shader/rain-puddles-with-ripples-and-reflection/
- Secousse de caméra et hit-stop en Godot 4 : https://forum.godotengine.org/t/tutorial-hit-stop-and-screen-shake-in-godot-4-autoload-trauma-camera-mit/145240 · https://dev.to/saltmire/godot-4-screen-shake-and-hit-stop-in-one-script-11eh · https://kidscancode.org/godot_recipes/3.x/2d/screen_shake/ · liste de contrôle « game feel » https://forum.godotengine.org/t/game-feel-checklist-for-godot-4-hit-stop-trauma-shake-coyote-time-and-more/145340

**Game feel, shoot'em up, rail shooters, HUD**
- « Squeezing more juice out of your game design » : https://gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-
- Lisibilité des projectiles et télégraphie : https://sparen.github.io/ph3tutorials/ddsga2.html · https://shmups.wiki/library/Boghog's_bullet_hell_shmup_101 · https://gamedeveloper.com/design/the-anatomy-of-a-shmup · https://gamedeveloper.com/design/the-1-pixel-collision-box · phases de boss https://molbv.github.io/blog/2025-07-08-boss-phases.html · lisibilité (Saros) https://www.creativebloq.com/3d/video-game-design/modern-games-have-a-readability-problem-saros-shows-how-to-fix-it
- Rail shooters : https://en.wikipedia.org/wiki/Rail_shooter · histoire de Panzer Dragoon https://www.gamedeveloper.com/game-platforms/the-history-of-panzer-dragoon · Star Fox Zero (visée et mouvement) https://www.gamespot.com/reviews/star-fox-zero-review/1900-6416412/ · Space Harrier https://en.wikipedia.org/wiki/Space_Harrier
- Rez (verrouillage, retours audio-visuels) : https://en.wikipedia.org/wiki/Rez_(video_game) · https://feedme.design/rez-a-cultural-and-design-revolution-in-gaming
- Ombre et profondeur perçue (recherche en perception) : https://kerstenlab.psych.umn.edu/demos/shadows
- HUD de shmup, vision périphérique, score : https://gamedeveloper.com/design/perceiving-without-looking-designing-huds-for-peripheral-vision · https://shmups.system11.org/viewtopic.php?p=817219 · https://ehe.gamedev.net/blogs/entry/2264181-scoring-system-design
- Alerte de vie faible (critique de l'écran rouge) : https://kotaku.com/enough-with-the-red-screen-of-almost-death-1846752628 · https://giantbomb.com/wiki/Concepts/Low_Health_Warning

**Accessibilité**
- Xbox Accessibility Guidelines 117 (distractions visuelles, secousse, flou) : https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117 · 118 (photosensibilité) : https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/118 · Game Accessibility Guidelines : https://gameaccessibilityguidelines.com/ (**page non ouverte**, seulement via les résultats de recherche)

**Bénin, Cotonou, culture (profane uniquement)**
- Appliqués d'Abomey (étoffes commandées à des corporations familiales, récits de faits et bas-reliefs du palais) : https://si.edu/object/wall-hanging:nmafa_2002-14-15 · https://www.britishmuseum.org/collection/object/E_Af1982-23-1 · https://www.getty.edu/publications/virtuallibrary/0892365692.html
- Taxi-motos (gilet jaune) : https://en.wikipedia.org/wiki/Z%C3%A9midjan · https://lepetitjournal.com/cotonou/zem-les-taxis-moto-du-benin-299763
- Marché de Dantokpa : https://en.wikipedia.org/wiki/Dantokpa_Market · https://pps.org/places/marche-dantokpa · étude sur le commerce des tissus : https://www.cambridge.org/core/product/C72226E9E8AB66B04CC2FC87B3FE99A3
- Place de l'Étoile Rouge : https://beninwebtv.bj/brandingafrica-savez-vous-que-la-place-de-letoile-rouge-a-ete-realisee-les-armes-sur-la-tempe-de-larchitecte/ · https://kupi.com/en/explore/benin/cotonou/red-star-square
- Wax (motifs du quotidien, sens variable selon le pays et la langue) : https://www.fondation-zinsou.org/en/wax-stories · https://www.wikipedia.org/wiki/African_waxprints
- Non trouvé : parasols de Dantokpa la nuit ; enseignes peintes de Cotonou (aucune source écrite fiable ; ne citer que des mots français génériques).

---

## Annexe — fichiers produits par l'audit

- Ce rapport : `/home/shabda/aku_game/docs/rapport_amelioration.md`.
- Captures (dossier `/home/shabda/aku_game/.godot/shots/`, préfixe `rapport_`) : `vol_n1`, `enemies`, `power4`, `boss` (VICTOIRE par `--time=36`), `boss2`, `boss_a`, `boss_b`, `esprits`, `esprits_a`, `esprits_b`, `niveau2`, `2d`, `run`, `dropall`, `960`, `1800`, `look_vol_cote`, `look_vol_arriere`, `look_vol_trois_quarts`, `look_course_cote`, `look_course_arriere`, `menu_commandes`, `menu_ecran`, `menu_titre`, `menu_gameover`, `hud_actif`, `hud_boss_bas`, `hud_max`, `fx_tirs_0`, `fx_explosion_*`, `fx_boss_*`, `fx_jeu_*`, `exp_base`, `exp_grade`, `exp_tuned`, `exp_vignette`, `exp_shadow`, `exp_wet`, `exp_pools`, `exp_moon`, `exp_msaa`, `exp_fxaa`, `exp_all`, `exp_postfx`, `aa_compare` (tous en `.png`).
- Outils de mesure (hors dépôt) : `rapport_mesure.gd`, `rapport_exp.gd` (expériences `grade|tuned|vignette|shadow|pools|moon|wet|msaa|fxaa|postfx|all`), `rapport_classes.gd`, et le shader de post-traitement testé `rapport_post_fx.gdshader`.
