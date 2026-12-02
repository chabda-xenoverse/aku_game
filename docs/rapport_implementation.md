# Aku — journal d'implémentation (agent n°2)

Ce journal est mis à jour **à la fin de chaque lot**. Il décrit ce qui est réellement fait, comment c'est prouvé, et les écarts
avec `docs/rapport_amelioration.md` (le « rapport »). Version figée de départ : `/home/shabda/aku_game_baseline` (jamais modifiée).
Captures : `/home/shabda/aku_game/.godot/shots/` (préfixe `lotN_`, « avant » = `lotN_avant_*`).

## 0. Résumé et état

| Lot | État |
|---|---|
| 1 — L'image | **Terminé** (voir §2) |
| 2 — Le toucher | **Terminé** (voir §3) |
| 3 — Pause, options, menus, accessibilité | **Terminé** sauf MEN-05 (reporté) (voir §4) |
| 4 — La sorcière | **Terminé en grande partie** : SOR-01 et SOR-05 faits, SOR-03/04/06/07/08 partiels (voir §5) |
| 5 (optionnel), 6, 7 | **Non commencés** (le lot 5 est optionnel ; les lots 6 et 7 sont hors périmètre) |

Fiches du lot 4 (7) : **Fait 2** (SOR-01, SOR-05) · **Partiel 5** (SOR-03, SOR-04, SOR-06, SOR-07, SOR-08).

Fiches du lot 3 (9) : **Fait 7** (MEN-01, MEN-02b, MEN-03, MEN-04, HUD-05, HUD-07, HUD-08) · **Partiel 1** (TEC-04 : sans `selftest_telegraph`, qui dépend du lot 5) · **Reporté 1** (MEN-05, basse priorité).

Fiches du lot 2 (10) : **Fait 7** (JEU-01, JEU-02, FX-01, FX-02, FX-03, HUD-03, HUD-04) · **Partiel 3** (JEU-03 sans le trait vertical, JEU-04 : recul du balai et icône volante reportés aux lots 4 et 3, HUD-06 : chevrons seulement pour la périphérie).

Fiches du lot 1 (13) : **Fait 10** (GFX-01, GFX-02, GFX-04, GFX-05, HUD-01, HUD-02, TEC-01, SOR-02, ENN-02, MEN-02a) ·
**Partiel 3** (GFX-03 : tache faite mais décalée, ombres directionnelles reportées au lot 7 ; FX-05 : sans les 30 débris ; CUL-05 : sans renommage du boss) · Non fait 0.

### 0.1 Changement d'environnement en cours de route (important pour lire les mesures)

Au début du travail, la machine retombait en **Compatibility** (Intel Mesa, pas de Vulkan), comme le disait la consigne.
Après l'interruption de l'API (nouveau noyau Linux), `godot-4` détecte **Vulkan sur une NVIDIA RTX 4050** et choisit **Forward+** par défaut.
Conséquences, vérifiées :
- les chiffres d'images/s du début (190, mesurés en Compatibility sur l'iGPU) ne sont plus reproductibles tels quels : la même version figée
  donne maintenant 256-261 images/s en Forward+/NVIDIA et ~148 en Compatibility forcée ;
- **pour garder une comparaison honnête, toutes les mesures « avant/après » du journal sont refaites dans la même session, avec les deux
  moteurs** : `godot-4 --rendering-method gl_compatibility ...` (le rendu du rapport, le plus exigeant) et le défaut (Forward+) ;
- bonus : le rapport marquait `[C✔F✔]` (Forward+ « réputé identique, non testable »). Les captures `lot1_apres_vol_fplus.png` (Forward+) et
  `lot1_apres_vol_compat.png` (Compatibility) montrent le même rendu : halo de lune, flaques de lumière, étalonnage, contour de la sorcière,
  vignette. Les shaders de ce lot (post_fx, outline avec `POSITION`/`VIEWPORT_SIZE`, sky_*, street_pool, road_asphalt) compilent dans les deux moteurs.

### 0.2 Mesures d'images/s (`rapport_mesure.gd`, 1280×720, vsync coupé, `--autoplay --level=1 --time=8 --power=4`, 12 s)

| Moteur | Version | images/s | p95 / p99 (ms) | appels de dessin moy. | objets moy. | lumières omni | images > 33 ms |
|---|---|---|---|---|---|---|---|
| Compatibility forcée (Intel) | figée | 148 | 11,1 / 22,5 | 2066 | 4138 | 40 | 7/1771 |
| Compatibility forcée (Intel) | **après lot 1** | **146** | 9,6 / 16,7 | 2000 | 3419 | 41 | 3/1756 |
| Forward+ (NVIDIA, défaut actuel) | figée | 256-261 | 7,9-8,3 / 13,3-14,0 | ~1040 | ~4000 | 40 | 3/3100 |
| Forward+ (NVIDIA, défaut actuel) | **après lot 1** | **262-268** | 8,3 / 13,3 | ~1070 | 3363-3598 | 41 | 1/3150-3220 |
| Compatibility, session de départ (avant l'interruption) | figée | 190 | 8,0 / 16,1 | 2038 | 4082 | 40 | 6/2281 |
| Compatibility, session de départ | après lot 1 (même session) | 173-178 | 8,2-9,1 / 14,8-15,9 | 1907-2137 | 3314-3641 | 38-40 | 2-4/2090 |

Boss (`--level=2 --time=31 --power=4`, 14 s) : Forward+ figée 225 → après lot 1 **203** ; Compatibility (session de départ) figée 166 → après **159**.
**Objectif « ≥ 60 images/s à `--power=4` » : tenu avec une très grande marge dans les deux moteurs** (plus bas mesuré : 146 images/s en Compatibility forcée).
Coût du lot 1 : environ −3 à −8 % (post-traitement + 37 flaques + contour + halo), conforme à ce que prévoyait le rapport (−8 % pour le post-traitement).

**Après le lot 2** (mêmes commandes, 2 passages chacun) : Compatibility forcée **164-166 images/s** (p99 13,7-15,1 ms, 1995-2054 appels de dessin) contre 146 après le lot 1 et 148 pour la version figée ;
Forward+ **264-291 images/s** (p99 12,2-15,1 ms) contre 262-268 après le lot 1 et 256-261 pour la figée. Les écarts d'un passage à l'autre (±10 %) dépassent le coût du lot 2 : il est
dans le bruit de mesure (la machine n'est pas dans le même état d'un passage à l'autre). Saccades après 3 s : une de 41 ms (Compatibility, t=10 s) et une de 35 ms (t=7,3 s) ;
elles ne sont pas reproductibles d'un passage à l'autre (cause non identifiée : peut-être un premier effet de sort chargé ou du ramasse-miettes), à surveiller.

**Saccades (`HITCH` > 25 ms), TEC-01** — Compatibility, `--power=4`, niveau 1 depuis 8 s :
figée : 133, 69, 31, 48 ms (démarrage et premières apparitions), **79 ms (1ʳᵉ vague, t=1,08 s), 66 ms (t=1,88 s), 106 ms (t=4,11 s, premier esprit rouge), 47 ms (t=8,05 s)**, 28 ms ;
après lot 1 : 147 et 70 ms **au démarrage seulement, sous le rideau noir du pré-chauffage**, puis 28 ms (0,88 s), 43 ms (1,30 s), 27 ms (5,30 s) :
**plus aucune saccade > 40 ms après 3 s** (critère du rapport). La saccade de 4 s (60-115 ms) n'était **pas** une compilation de shader : c'était la
relecture sur disque du gros modèle `Skeleton_Warrior.glb` (Godot libère le `PackedScene` dès qu'il n'y a plus d'instance) ; corrigée par un cache de scènes
dans `Models.load_scene` (écart : le rapport l'attribuait seulement aux shaders).

### 0.3 Tests (headless) — état après le lot 4

| Test | Contrôles verts | Dernière ligne |
|---|---|---|
| selftest_run | 8 | TOUS LES TESTS PASSENT |
| selftest_screen_menu | 25 | OK |
| selftest_controls | 39 | OK |
| selftest_shield | 10 | OK |
| selftest_obstacles | 10 | TOUS LES TESTS PASSENT |
| selftest_effects | 24 | OK |
| selftest_restart (`grep -c ERROR`) | — | **0** |
| **nouveau** selftest_hud_fit | 25 | OK |
| **nouveau** selftest_settings | 10 | OK |
| **nouveau (lot 2)** selftest_feel | 32 | OK |
| **nouveau (lot 3)** selftest_pause | 27 | OK |
| **nouveau (lot 3)** selftest_menu_mouse | 13 | OK |
| **nouveau (lot 3)** selftest_levels | 14 | OK |
| **nouveau (lot 3)** selftest_endings | 15 | OK |
| (selftest_hud_fit passe de 25 à 34 contrôles : contraste texte / plaque) | 34 | OK |
| **nouveau (lot 4)** selftest_pose | 22 | OK |
| **Total après le lot 4** | **283 verts, 0 échec** (116 d'origine + 167 nouveaux), `selftest_restart` → 0 `ERROR` | |
| (total après le lot 3 seul) | 261 verts | |
| (total après le lot 2 seul) | 183 verts | |
| (total après le lot 1 seul) | 151 verts | |

Le test `selftest_hud_fit` a un sens : en remettant `HudShield.LABEL_W` à 140 il échoue (« BOUCLIER ACTIF mesure 143 px, place 140 px »), vérifié ; remis à 190 il passe.
Aucun test existant n'a été modifié. Les réglages ne sont jamais lus sans fenêtre (`Settings.ensure_loaded`), donc un fichier de réglages exotique sur la machine ne peut pas casser les tests.

### 0.4 Écarts et problèmes connus (cumulé)

1. Environnement : Forward+ par défaut maintenant (voir §0.1). Les « 194 images/s » du rapport ne sont plus reproductibles ; remplacés par des mesures de la même session.
2. **Vocabulaire « esprits » / « spectres »** : j'avais d'abord remplacé « esprits » par « spectres » dans les textes visibles (noms de niveaux, messages, écran titre) en lisant
   CUL-05 (1). Ce renommage n'est pas demandé explicitement par le rapport (CUL-05 demande le sous-titre « un conte de nuit » et que les ennemis ne soient jamais présentés
   comme des divinités, ce qui est déjà le cas). **Annulé** : `levels/*.json`, `menu.gd`, `game.gd`, `tools/preview_*.gd` ont retrouvé les textes d'origine (vérifié : `levels/` et
   `scripts/menu.gd` sont de nouveau identiques à la copie figée ; `grep spectre` ne trouve plus rien). Seul reste le sous-titre « un conte de nuit ». Le nom du boss
   (`GameConfig.BOSS_NAME`, « L'Esprit du Lac Nokoué ») n'est **pas** renommé : c'est une décision du propriétaire (le rapport le dit).
3. L'ombre de la sorcière (GFX-03a) est portée vers l'avant au lieu d'être à la verticale (voir la fiche).
4. Les réglages de `Settings` (secousse, flashs, mouvement…) existent mais ne sont consommés qu'à partir du lot 2 (secousse, flashs) et du lot 3 (écran d'options).
5. `rapport_mesure.gd` mesure depuis t = 0 : les saccades de démarrage (sous le rideau noir) y apparaissent, c'est normal.
6. Les deux lignes `ERROR: Condition "err != VK_SUCCESS"` qu'on voit au lancement en vraie fenêtre en Compatibility viennent du repli Vulkan → OpenGL, pas du jeu (présentes aussi dans la version figée).

---

## 1. Fichiers

Créés (lot 1) : `scripts/settings.gd`, `scripts/post_fx.gd`, `scripts/ground_shadow.gd`, `scripts/warmup.gd`,
`shaders/post_fx.gdshader`, `shaders/ground_shadow.gdshader`, `shaders/outline.gdshader`, `shaders/road_asphalt.gdshader`, `shaders/street_pool.gdshader`,
`shaders/sky_moon.gdshader`, `shaders/sky_stars.gdshader`, `shaders/sky_glow.gdshader`, `tests/selftest_hud_fit.gd`, `tests/selftest_settings.gd`
(+ les `.uid` générés par Godot).
Modifiés (lot 1) : `scripts/city.gd`, `scripts/game.gd`, `scripts/effects.gd`, `scripts/shot.gd`, `scripts/models.gd`, `scripts/witch.gd`, `scripts/witch_look.gd`,
`scripts/control_scheme.gd`, `scripts/hud.gd`, `scripts/hud_banner.gd`, `scripts/hud_toast.gd`, `scripts/hud_shield.gd`, `scripts/hud_bonuses.gd`,
`shaders/city_night.gdshader`, `tools/preview_hud.gd` (textes d'exemple), `README.md`.

## 2. Lot 1 — L'image (TERMINÉ)

Captures « avant » : `lot1_avant_vol.png`, `lot1_avant_boss.png`, `lot1_avant_2d.png`, `lot1_avant_run.png`, `lot1_avant_enn02.png`, `lot1_avant_fx_boss_*.png`.
Captures « après » : `lot1_apres_vol_compat.png`, `lot1_apres_vol_fplus.png`, `lot1_apres_boss.png`, `lot1_2d.png`, `lot1_run.png`, `lot1_enn02.png`, `lot1_fx_boss_*.png`,
`lot1_hud_*.png`, `lot1_menu_titre.png`, `lot1_ombre_*.png`, `lot1_cmp_witch.png` (avant | après), `lot1_cmp_boss.png`, `lot1_cmp_ombre.png`.

### GFX-01 — Étalonnage nocturne — **Fait**
- Fait : `City._build_environment` : `adjustment_*` (contraste 1,08, saturation 0,86), ambiante 0,6, glow 1,1, bloom 0,10, brume `(0.17, 0.09, 0.19)`, début 18, fin 240 ;
  `city_night.gdshader` : albédo × `(0.78, 0.82, 0.95)`, `window_energy` 2,0. Valeurs exactement celles du rapport.
- Preuve : `lot1_avant_vol.png` → `lot1_apres_vol_compat.png` / `_fplus.png` : façades visiblement plus sombres et bleutées, fenêtres et lampadaires dominants, HUD inchangé ; coût nul mesuré (§0.2) ; tests inchangés.
- Reste visible (hors lot 1) : quelques vitrines blanc pur (GFX-06, lot 6).

### GFX-02 — Post-traitement — **Fait** (écart : aberration réduite)
- Fait : `PostFx` (`CanvasLayer` couche 0, sous le HUD couche 1 et les menus couche 2) + `post_fx.gdshader` : vignette, aberration, grain 1/255, et les uniforms `damage`, `speed`, `flash`, `desaturate`, `shock` (+ `shock_center`) pour les fiches des lots 2 et 5 (flou radial 6 prises, rouge de bord, éclair, désaturation, onde). Instancié dans `Game._ready` avant `Hud`, exposé `game.post_fx`. Qualité 1 = coupé (`PostFx.apply_quality`).
- Écart : aberration **0,009** au lieu de 0,014 (à 0,014 des franges rouge/bleu restaient visibles sur les fenêtres des bords, constaté sur `crop_right.png`). Centre net, HUD parfaitement net (`lot1_hud_*.png`).
- Preuve : captures ci-dessus ; coût mesuré dans l'ensemble du lot (−3 à −8 %) ; `selftest_screen_menu` vert. Les uniforms `speed`, `shock`, `flash`, `desaturate` ne sont pas encore pilotés (lots 2/5) : seul `damage`/`aberration` ont été vus par le rapport ; je n'ai **pas** encore vérifié visuellement `speed` ni `shock` (à faire quand les fiches FX-01/FX-04 les utiliseront).

### GFX-03 — Ombre sous la sorcière — **Partiel**
- Fait (a, tache) : `GroundShadow` (quad `FACE_Y` + `ground_shadow.gdshader`, `unshaded, blend_mix, depth_draw_never`), taille 2,4 m, grandit (×1 à ×2,2) et pâlit avec l'altitude (`alpha = 0,8 / (1 + 0,08·h)`), cachée au-delà de 16 m, visible aussi à pied.
- **Écart important** : l'ombre est **portée vers l'avant** (−Z, 1,45 m par mètre d'altitude, max 16 m) et non à la verticale. Raison, constatée : la caméra est à 4,8 m derrière la sorcière et suit sa hauteur ; au-delà de ~3 m d'altitude le point juste en dessous d'elle sort du bas de l'écran (essai à alpha 3,0 : aucune tache visible sous la sorcière ; avec le décalage, tache visible dans le tiers bas). Elle reste alignée sur la position gauche-droite. J'ai aussi éclairci l'asphalte (0,115 au lieu de 0,09) pour qu'elle se lise (sur le gris quasi noir d'origine à 55 % d'opacité elle était invisible).
- Non fait : (b) ombres directionnelles de la lune en qualité 3 → reporté (lot 7 du plan ; coût −26 % mesuré par le rapport).
- Limite honnête : la tache est discrète (ombre noire sur asphalte sombre) ; `lot1_cmp_ombre.png` la montre faiblement, elle ressort surtout dans les flaques de lumière.

### GFX-04 — Lune, étoiles, ciel — **Fait**
- Fait : lune `sky_moon.gdshader` (bruit à 2 octaves pour les « mers », énergie 1,1) + halo (quad `fx_glow` 260 m, `glow_material(0.7,0.8,1.0, 0.8, 2.2)`) ; 400 + 60 étoiles de teintes variées (`MultiMesh.use_colors`) avec `sky_stars.gdshader` (scintillement `sin(TIME…)`) ; dôme de lumière orangé `sky_glow.gdshader` derrière les toits (énergie 0,5).
- Preuve : halo visible sur `lot1_apres_vol_*.png` et `crop_moon.png` ; horizon réchauffé ; scintillement : à caméra fixe, 243 pixels d'étoiles changent de plus de 20 niveaux entre deux images à 0,67 s (`lot1_etoiles_60.png`/`_100.png`) ; l'instance couleur (`COLOR`) fonctionne dans les deux moteurs.
- Écart : les « mers » de la lune sont discrètes à cette distance (le disque reste très clair).

### GFX-05 — Lumière de rue et reflets — **Fait**
- Fait : un quad additif par lampadaire (flaque + reflet allongé vers la caméra dans le même shader `street_pool.gdshader`, 7×13 m, partagé), enfant du lampadaire donc défile avec lui ; asphalte `road_asphalt.gdshader` (bleuté, bruit doux qui défile : uniform `scroll` mis à jour par `City._process`). Réglé à l'œil : la flaque est centrée sous l'ampoule (−side·1,6), pas à −2,2.
- Écart : les reflets des vitrines allumées ne sont pas faits (seulement ceux des lampadaires).
- Preuve : flaques ambre visibles sur toutes les captures « après » ; `selftest_obstacles` vert (colliders inchangés) ; +37 appels de dessin ; images/s §0.2.

### HUD-01 — « BOUCLIER ACTIF » tronqué — **Fait**
- Fait : `HudShield.LABEL_W = 190` (le texte mesure 143 px) ; centre recalculé pour que le libellé tienne dans le widget ; avec un bouclier de plus en réserve le libellé descend (la touche « Clic droit » le recouvrait : 2ᵉ bogue trouvé en vérifiant `actif 2`) ; `HudBonuses` : nom 17 px, niveau/« MAX » en 17 px, plus de contact avec « CADENCE ».
- Preuve : `lot1_hud_actif_960x540.png`, `lot1_hud_actif_2.png` : libellé entier, touche à part ; `selftest_hud_fit` (25 contrôles, rouge si on remet 140 px).

### HUD-02 — Pile de plaques du haut — **Fait**
- Fait : messages (`HudToast`) en bas au centre, plaques de 20 px, un seul message pendant le boss ; titre de niveau compact (56 px, une ligne « NIVEAU 1  L'avenue des esprits », 2,2 s au lieu de 3,5) placé en haut, ou sous la barre du boss quand elle est affichée ; aide de saut courte (`ControlScheme.short_jump_hint`, ex. « Z : sauter · Z Z : s'envoler »). `Hud.toast`/`flash` inchangés ; ajout de `Hud.clear_messages()`.
- Preuve : `lot1_hud_boss_bas_0.png` : zone centrale libre sauf un message ; hauteur totale du haut-centre (barre 16-100 + titre 108-164) = 23 % de 720 (≤ 25 %).
- Écart : keycaps dans les messages non faits (texte seulement). « Un grand esprit approche ! » reste un titre sous la barre du boss pendant 2,2 s.

### TEC-01 — Pré-chauffage — **Fait**
- Fait : `Warmup.run` appelé en fin de `Game._ready` : rideau noir (couche 100) pendant 5 images, un exemplaire de chaque effet (petit et grand), des 3 sorts, des 2 esprits (dont le guerrier en `hover` et en course, qui jouent deux animations), du boss, de chaque bonus, de la bulle du bouclier, et des éléments du HUD ; objets hors des groupes du jeu. Rien en `--headless` ni au rechargement de la scène. Cache des scènes dans `Models.load_scene`.
- Preuve : §0.2 (plus de saccade > 40 ms après 3 s ; avant : 106 ms à 4 s) ; en prévisualisation d'effets la 1ʳᵉ explosion passe de **3 images/s à 66 images/s** (`preview_fx boss`, 1ʳᵉ capture) ; `selftest_effects` vert.
- Bogue trouvé et corrigé : le pré-chauffage restaurait un HUD caché quand une partie démarrait pendant ses 5 images (mode capture, `preview_hud`) ; il remet maintenant le HUD selon l'état du jeu.

### SOR-02 — Silhouette de dos — **Fait**
- Fait : `outline.gdshader` en `next_pass` (contour à l'écran de 1,4 px à 720p, indépendant de l'échelle du squelette ×100) sur peau, cheveux, chaussures (`Models.paint` accepte maintenant un dictionnaire `{color, roughness, next_pass}`) et feutre du chapeau ; `OmniLight3D` froid de bord ; feutre éclairci `(0.16, 0.12, 0.30)` ; peau : rugosité 0,55, **albédo inchangé** `(0.27, 0.15, 0.09)`.
- Preuve : `lot1_cmp_witch.png` (avant | après) : liseré continu sur le chapeau, les épaules et les bras (maillage animé : le contour suit) ; coût non isolé : seulement la mesure globale du lot (§0.2) ; compile en Forward+ et Compatibility.
- Limite : la lumière de bord est peu perceptible sur les captures (le contour fait l'essentiel du travail).

### ENN-02 — Lisibilité des boules ennemies — **Fait**
- Fait : halo sombre (`blend_mix`, `render_priority = -1`), cœur blanc-vert + couronne violette, 4 pointes qui tournent (3 rad/s), taille `clamp(dist/40, 1, 2,2)`, disparition quand la boule frôle la caméra, option contraste élevé (halo blanc, lit `Settings.high_contrast`). `get_child_count() >= 2`, orientation de la tête et `shot.color` conservés (`selftest_effects` vert) : la mise à l'échelle ne touche que des enfants.
- Preuve : `lot1_avant_enn02.png` (nuages violets informes qui noient la façade) → `lot1_enn02.png` (boules nettes avec pointes et halo, la plus proche disparue) ; une boule à 12 m occupe ≈ 18 % de la largeur de l'écran (≤ 25 %).

### FX-05 — Explosions et photosensibilité — **Partiel**
- Fait : éclair plafonné (taille 6 au lieu de 9, énergie 1,6 au lieu de 2,6), cœur plus coloré `(1.0, 0.85, 0.6)`, **mort du boss : une explosion toutes les 0,34 s** (≈ 2,9 par seconde ≤ 3, au lieu de 0,17 s = 6 par seconde ; l'éclat final suit la 9ᵉ, durée totale 4,06 s), option `Settings.reduce_flashes` (énergie et taille de l'éclair réduites).
- Preuve : `lot1_cmp_boss.png` : blob blanc énorme (avant) → boule colorée plus petite (après) ; `selftest_effects` : total de secousse 5,05 conservé.
- Non fait : « 30 débris en MultiMesh » (les étincelles et braises existantes restent). Écart : le rapport proposait 0,3 s (3,3/s) ; j'ai pris 0,34 s pour rester sous 3/s.
- Non mesuré : « zone blanche saturée ≤ 20 % » : sur la prévisualisation la zone ≥ 245/255 passe de 3,8 % (pic avant) à 2,9 % (pic après) ; les 40 % du rapport correspondaient à une prise plus proche.

### MEN-02a — Classe `Settings` — **Fait**
- Fait : `Settings` (statique) : `shake`, `reduce_flashes`, `reduce_motion`, `quality`, `hud_scale`, `high_contrast`, `aim_assist`, `game_speed`, `vibration`, `seen_tips` ; fichier `user://aku_settings.cfg` ; `use_defaults()`, `ensure_loaded()` (ne lit rien en headless ni en `--autoplay`), `load_from/save_to` (chemin de test), bornes. `--quality=N` en ligne de commande.
- Preuve : `selftest_settings` (10 contrôles : défauts, aller-retour, bornes, fichier absent, pas de lecture sans fenêtre). Consommés par : post-traitement (qualité), `Effects.explosion` (flashs), `Shot._build_curse` (contraste). La secousse (JEU-02) arrive au lot 2.

### CUL-05 — Garde-fous de texte — **Partiel**
- Fait : sous-titre « La sorcière de Cotonou, un conte de nuit » sur l'écran titre (`lot1_menu_titre.png`) ; `grep` de contrôle sur `scripts/ levels/ tests/ tools/ shaders/` : aucun mot fon/yoruba/goun, aucun terme de culte (zémidjan, vodun, kekeno…) ; aucun asset ajouté.
- Non fait / décision humaine : renommer le boss (« Le Spectre de la lagune ») : non fait, c'est le propriétaire qui décide (le rapport le dit). Renommage « spectres » : annulé (voir §0.4 point 2).

## 3. Lot 2 — Le toucher (TERMINÉ)

Fichiers créés : `scripts/speed_fx.gd`, `scripts/hud_popups.gd`, `scripts/hud_aim.gd`, `scripts/hud_threats.gd`, `shaders/fx_speed.gdshader`, `tests/selftest_feel.gd` (+ `.uid`).
Fichiers modifiés : `scripts/witch.gd`, `scripts/game.gd`, `scripts/post_fx.gd`, `scripts/hud.gd`, `scripts/hud_lives.gd`, `scripts/ground_shadow.gd`, `scripts/effects.gd`, `scripts/warmup.gd`, `scripts/config.gd` (constantes ajoutées à la fin), `README.md`.
Aucun nom ni interface des tests existants n'a changé (`_trauma`, `shake()`, `_apply_shake`, `steer()`, `mouse_steer()`, `mode`, `position`, `_hurt_player()`, `Effects.boss_death` : un paramètre facultatif a été ajouté à la fin).
Outil de scénarios (hors dépôt) : `.godot/shots/lot2_scen.gd` (hurt, kill, speed, lock, threat, lowlife, charge). Captures « avant » faites avec la version figée : `lot2_avant_hurt_*.png`, `lot2_avant_kill_*.png`, `lot2_avant_speed_*.png` ;
« après » : `lot2_hurt_*.png`, `lot2_kill_*.png`, `lot2_speed_*.png`, `lot2_lock_20.png`, `lot2_threat_14.png`, `lot2_lowlife_*.png`, `lot2_charge_*.png`, montage `lot2_cmp_avant_apres.png` (gauche avant, droite après).

### JEU-01 — Réactivité — **Fait**
- Fait : `Witch.vel` (vitesse lissée), accélération 70 m/s² et freinage 90 m/s² (`GameConfig.ACCEL/DECEL`), l'inertie s'applique au clavier, à la manette et à la souris ; tampon d'entrée de 0,1 s pour sauter (appui sur « haut » pendant l'atterrissage) ; hystérésis d'atterrissage (0,15 s sous le seuil) ; l'ombre au sol clignote quand elle approche du seuil (`landing_warning()`) ; `steer()`, `mouse_steer()`, `mode`, `_set_mode`, `position` conservés.
- Preuve (`selftest_feel`) : atteint 10,0 m/s ; **arrêt en 0,117 s** (limite 0,15) ; **dérive 0,48 m** (limite 1,2) ; **un trajet de 14 m dure 1,47 s contre 1,40 s sans inertie (+4,8 %, limite 10 %)** ; frôler le seuil < 0,15 s n'atterrit pas, rester dessous atterrit ; `selftest_run`, `selftest_controls`, `selftest_obstacles` verts.
- Non fait : la poussière d'atterrissage (SOR-07, lot 4).

### JEU-02 — Caméra dynamique — **Fait** (sauf la hauteur à pied)
- Fait : champ +3° quand le sort chargé est prêt (proportionnel à la charge), +5° pendant 0,12 s à la sortie d'un sort chargé, +0,75° par niveau de Vitesse, retour exponentiel (k = 8) ; roulis de la caméra = 12 % de celui de la sorcière (`Witch.bank()`) ; regard en avance de `vel.x × 0,05` m ; secousse par bruit simplex à 18 Hz × trauma² (`FastNoiseLite`), poussée dans le sens du coup (`shake_push`) ; `Settings.shake` multiplie l'effet (pas `_trauma`, que `selftest_effects` lit) ; `Settings.reduce_motion` réduit la secousse à 30 % et coupe champ, roulis et regard en avance.
- Preuve : `selftest_feel` : « Secousse 0 % : `h_offset` et `v_offset` == 0 après `shake(1.0)` » ; à 100 % décalage max mesuré > 0,02 m ; **champ 73,0° quand le sort chargé est prêt** (> 72), retour à 70,0° ; `selftest_effects` vert ; `lot2_charge_80.png`.
- Non fait : « hauteur +0,6 m à pied » (c'est le point 6 de la fiche et de SOR-07 : lot 4).

### FX-02 — Flash et vignette de dégâts — **Fait** (écarts notés)
- Fait : `PostFx.hurt()` : bords rouges 1 → 0 en 0,45 s, aberration ×3 pendant 0,15 s, éclair blanc de 40 ms à 25 % ; « Réduire les flashs » : intensité ÷ 3 et plus d'éclair ; vibration de la manette (`Input.start_joy_vibration(…, 0.4, 0.7, 0.25)`, option `Settings.vibration`, si une manette est branchée — **non testé matériellement** : pas de manette sur cette machine) ; un tir ennemi qui touche un bouclier actif est arrêté avec un anneau bleu (avant, il traversait la bulle sans effet visible) ; mort : ralenti ×0,35 pendant 0,8 s et désaturation de l'image.
- Écarts : la désaturation passe par `PostFx.desaturate` (mélange avec le gris, jusqu'à 75 % en 0,8 s) et non par `adjustment_saturation` 0,86 → 0,2 ; l'écran GAME OVER s'affiche **tout de suite** (comme avant) : `selftest_screen_menu` exige `menu.screen == "game_over"` une image après `_hurt_player()`, donc je n'ai pas retardé le menu ; le ralenti et le gris se voient derrière le fondu de l'écran. L'absorption d'un tir par le bouclier ne retire aucune vie : les dégâts sont inchangés.
- Preuve : `lot2_hurt_7.png` (bords rouges 0,12 s après un coup, comparer `lot2_avant_hurt_7.png` : sans rouge) ; `selftest_feel` : `lives` 3 → 2, `post_fx.damage` = 0,98 juste après, < 0,01 une seconde plus tard.

### FX-03 — Hit-stop et ralenti — **Fait**
- Fait : `Game.hitstop(durée)` (échelle 0,05, minuteur qui ignore l'échelle de temps, plafond 120 ms, jamais cumulé, jamais hors partie, coupé par `Settings.reduce_motion`) ; déclencheurs : esprit rouge vaincu 50 ms, sort chargé qui touche 70 ms, vie perdue 90 ms ; `Game.slowmo` pour la mort et le dernier éclat du boss (×0,35 pendant 0,8 s, via un rappel `on_final` ajouté à `Effects.boss_death`) ; `Engine.time_scale` remis à 1 dans `_ready`, `_exit_tree` et à chaque fin d'effet ; `GameConfig.HITSTOP_ENABLED`. L'échelle de base suit `Settings.game_speed`.
- Preuve (`selftest_feel`) : après `hitstop(0,08)` l'échelle vaut 0,05 puis **1,00 après 0,25 s réelles** ; un hit-stop de 5 s demandé est coupé à 120 ms ; un second appel ne s'ajoute pas ; pas de hit-stop dans les menus ; un « rejouer » en plein ralenti repart à 1,0.
- Non fait : « changement de phase du boss 120 ms » (phases du boss : lot 5).

### HUD-03 — Scores flottants — **Fait**
- Fait : `HudPopups` (pool de 12), « +100 / +300 / +2000 » à l'endroit du kill, couleur de l'ennemi éclaircie, taille 22/28/36 selon la valeur, remontée de 44 px, rebond 0,6 → 1,1 → 1,0, fondu en 0,7 s ; bonus ramassé : son nom avec son icône, taille constante ; `Hud.popup(texte, position_monde, couleur, taille, genre)` ajouté, signatures existantes inchangées.
- Preuve : `lot2_kill_12.png` (« +100 » et « +300 » près des explosions) ; `selftest_feel` : jamais plus de 12 en même temps (40 demandés → 12), un kill ajoute 100 points et un score flottant.

### HUD-04 — Alerte de vie faible — **Fait**
- Fait : à 1 vie, `PostFx.set_low_life` fait pulser les bords rouges de 0,12 à 0,25 à 1 Hz (÷3 avec « Réduire les flashs »), le cadre des vies tremble de ±2 px (coupé par « Mouvements réduits »), message « DERNIÈRE VIE ! » au passage.
- Preuve : `lot2_lowlife_20.png` (vignette discrète, HUD intact) ; `selftest_feel` : valeur mesurée 0,25 au maximum.

### JEU-03 — Aide à la visée — **Partiel**
- Fait : (a) viseur 3D blanc chaud + crochet blanc `HudAim` autour de l'ennemi le plus proche dans la ligne de tir (|Δx|,|Δy| < rayon + 0,8 m) ; (c) option « Visée assistée » (`Settings.aim_assist`, défaut non) : un sort se courbe de 5°/s vers l'ennemi le plus proche à ≤ 1,5 m (+ rayon) de son tracé ; (d) anneau de charge qui se resserre autour du viseur 3D et pulse à « prêt » (l'orbe du coin est conservée).
- Non fait : (b) trait fin vertical viseur → sol : l'ombre n'étant pas à la verticale de la sorcière (voir GFX-03), le trait n'aurait pas eu de sens.
- Preuve : `lot2_lock_20.png` (crochet blanc et viseur chaud) ; `selftest_feel` : sans l'option le sort ne dévie pas (vx = 0,00), avec l'option `vx = 4,79` après 1 s simulée.

### JEU-04 — Au moins deux retours par action — **Partiel**
Tableau (✔ existant avant, **N** nouveau dans ce lot, → lot ultérieur) :

| Action | Retours |
|---|---|
| tir | ✔ éclair et étincelles au balai ; ✔ boule lumineuse avec traînée ; → recul du balai (SOR-06, lot 4) |
| charge | ✔ orbe devant elle ; ✔ orbe du coin ; **N** anneau qui se resserre autour du viseur ; **N** champ de la caméra qui s'élargit ; **N** pulsation à « prêt » |
| touche | ✔ impact (éclair, anneau, étincelles) ; ✔ l'esprit s'illumine ; **N** croix blanche sur le viseur |
| kill | ✔ explosion + secousse ; **N** score flottant ; **N** hit-stop (esprit rouge, sort chargé) |
| dégâts | ✔ explosion + secousse ; **N** bords rouges + aberration + éclair ; **N** hit-stop ; **N** poussée de la caméra ; **N** vibration manette ; **N** message et vignette à la dernière vie |
| bonus | ✔ onde + étincelles + message ; **N** nom flottant avec icône ; → icône qui vole vers le HUD (HUD-05, lot 3) |
| bouclier | ✔ bulle + onde ; **N** tir absorbé avec anneau bleu |
| annulation de tirs | ✔ éclat + onde ; **N** « +10 » (et 10 points) |
| danger proche | **N** arc rouge autour du viseur à < 12 m ; **N** chevrons au bord |
Toutes les actions ont au moins deux retours ; les nouveaux sont coupés par `reduce_motion` / `reduce_flashes` quand ils bougent ou clignotent. Écart : le rapport n'avait pas prévu de points pour l'annulation ; j'ai ajouté `CLASH_SCORE = 10` pour que « +10 » ne soit pas un mensonge (effet de bord : le score monte un peu plus vite).

### FX-01 — Vitesse — **Fait**
- Fait : `SpeedFx` : (a) 40 traits (`MultiMesh` de boîtes, `fx_speed.gdshader` additif) qui défilent à 1,6 × la vitesse du décor, autour de l'axe de la caméra à 3,5-14 m, intensité = 0,75 × |vitesse latérale| + 0,07 × niveaux de Vitesse ; (b) flou radial de `PostFx.speed` (jusqu'à **0,3** ; le rapport donnait 0,6 : à ce réglage, vu sur une première capture (écrasée depuis), tout le décor était brouillé, j'ai donc réduit de moitié et allégé la formule d'intensité) ; (c) traînée du balai : ruban `ImmediateMesh` de 24 segments sur 0,5 s, violet qui s'efface, restant en place dans le monde (donc filant vers la caméra), pas de `trail_enabled`. Tout coupé par `reduce_motion` et en qualité 1 ; au repos sans bonus : intensité 0 et rien n'est dessiné.
- Preuve : `lot2_speed_60.png` (≈ 20 traits convergents, décor lisible ; comparer `lot2_avant_speed_60.png`), `speed_fx.amount = 0,97` à pleine vitesse ; mesure d'images/s du lot (§0.2) ; compile en Forward+ et Compatibility.
- Limite : la traînée du balai est discrète sur les captures (ruban fin vu de dos).

### HUD-06 — Indicateurs de danger — **Partiel**
- Fait : `HudThreats` : chevrons au bord de l'écran (6 au plus) pour les tirs ennemis qui toucheront la sorcière dans moins de 0,8 s (calcul de trajectoire dans `Game._update_threats`), de taille et d'opacité croissantes avec l'imminence ; petits triangles en haut pour les esprits qui arrivent au fond (8 au plus) ; arc de danger autour du viseur (`HudAim`) ; forme (chevron / triangle / arc) et taille, pas seulement la couleur ; contour blanc en contraste élevé.
- Écart : les chevrons ne s'affichent que pour les tirs de la périphérie (au-delà de 70 % de la demi-largeur ou demi-hauteur) : un tir qui arrive au milieu de l'écran se voit déjà et un chevron aléatoire gênait. C'est pour cela qu'une seule des 4 boules du scénario de test porte un chevron (`lot2_threat_14.png`).
- Preuve : `selftest_feel` (jamais plus de 6 chevrons) ; capture.
- Non vérifié : la lisibilité des petits triangles d'arrivée en jeu réel (ils sont tout en haut, sous la bande de wax du HUD).

### Pré-chauffage mis à jour
`Warmup` dessine aussi, sous le rideau, un score flottant, une croix de touche, un crochet, l'arc de danger, un chevron et le matériau des traits de vitesse (`SpeedFx` montre tout pendant ses 6 premières images).

## 4. Lot 3 — Pause, options, menus, accessibilité (TERMINÉ, sauf MEN-05)

Fichiers créés : `scripts/pause_input.gd`, `scripts/records.gd`, `scripts/menu_rank.gd`, `scripts/hud_recap.gd`, `scripts/hud_sweep.gd`, `shaders/hud_sweep.gdshader`,
`tests/selftest_pause.gd`, `tests/selftest_menu_mouse.gd`, `tests/selftest_levels.gd`, `tests/selftest_endings.gd`, `tools/perf_probe.gd` (+ `.uid`).
Modifiés : `scripts/game.gd` (état `PAUSED` ajouté **à la fin** de l'enum, pause, options, souris, bilans), `scripts/menu.gd` (signaux de souris, mode compact, bilans), `scripts/hud.gd` (mise à l'échelle, bilan, balayage, icône volante),
`scripts/hud_bonuses.gd`, `scripts/hud_popups.gd`, `scripts/hud_draw.gd`, `scripts/hud_orb.gd`, `scripts/hud_score.gd`, `scripts/hud_shield.gd`, `scripts/hud_lives.gd`, `scripts/city.gd` (ombres de la lune), `scripts/control_scheme.gd` (actions ajoutées : `menu_left`, `menu_right`, `options` ; Échap aussi sur le bouton Retour de la manette), `scripts/config.gd`, `README.md`.
Captures : `lot3_pause.png`, `lot3_options.png`, `lot3_victory.png`, `lot3_gameover.png`, `lot3_recap.png`, `lot3_sweep.png`, `lot3_bonus.png` (compact), `lot3_collect.png`, `lot3_hud150_scale150.png` et `lot3_960_hud150_scale150.png`, `lot3_hud_max_960.png`, `lot3_cmp_a.png` ; « avant » : le jeu figé quitte sur Échap (aucune capture possible), `lot1_avant_vol.png` pour le HUD.
Aucun nom lu par les tests n'a changé ; `Menu.show_game_over/show_victory` n'ont reçu qu'un paramètre facultatif en dernier ; `show_menu` aussi (`compact`).

### MEN-01 — Pause — **Fait**
- Fait : `State.PAUSED` (à la fin de l'enum) ; Échap en partie ou pendant un bilan de niveau → `get_tree().paused = true`, menu « PAUSE » (Reprendre, Commandes, Taille de l'écran, Options, Quitter), HUD caché, curseur visible, `Engine.time_scale` remis à 1 et hit-stop annulé ; Échap dans un sous-menu revient au menu de pause, dans le menu de pause il reprend ; **aux menus de départ, titre et fin Échap quitte comme avant** ; perte du focus de la fenêtre → pause (sauf en mode capture) ; « Commandes » et « Taille de l'écran » rouvrent les menus d'origine et appliquent le choix ; à la reprise on relâche virtuellement la touche de tir (Entrée sert aussi à valider).
- Écart : le rapport proposait `menu.process_mode = ALWAYS` seul ; comme `Game` s'arrête avec l'arbre, c'est un nœud `PauseInput` (toujours actif) qui lit Échap et les touches du menu.
- Preuve : `selftest_pause` (27 contrôles) : Échap en partie → `paused == true` et le programme tourne encore ; pendant 0,5 s `witch.position` et `level_time` ne bougent pas ; « Reprendre » restaure (`level_time` 0,28 → 0,60 s) ; retour de sous-menu ; perte de focus ; pause pendant le bilan. `selftest_screen_menu` toujours vert (flux CONTROLS → SCREEN → TITLE intact).

### MEN-02b — Écran d'options — **Fait**
- Fait : 9 réglages + « Retour » (Qualité, Secousse, Réduire les flashs, Réduire les mouvements, Taille de l'interface, Contraste élevé, Visée assistée, Vitesse du jeu, Vibration), cyclables avec ← / → ou Entrée / clic, appliqués immédiatement (`post_fx.apply_quality()`, MSAA, ombres de la lune, `hud.apply_scale()`, échelle de temps) et sauvegardés ; accessible depuis la pause et par **O** depuis le titre (l'écran titre gagne seulement la puce « O : options »). **Qualité haute** = ombres directionnelles de la lune + MSAA 2× : cela fait aussi la partie (b) de GFX-03 (restée « reportée » au lot 1).
- Preuve : `lot3_options.png` (les 10 lignes tiennent à 1280×720 et donc à 960×540) ; `selftest_pause` (→ passe Normale à Haute et active `msaa_3d == MSAA_2X`, ← les coupe) ; **persistance dans le vrai fichier** (`~/snap/godot-4/40/.local/share/godot/app_userdata/Aku/aku_settings.cfg`) : écriture puis relecture dans un autre processus (shake 25, qualité 3, HUD 125 %…) ; le jeu réel applique le fichier (`APPLIQUÉ qualité=3 msaa=1 ombres_lune=true échelle_HUD=1.25 time_scale=0.9`) ; **les 13 scripts de test (252 contrôles à ce moment-là) passent avec ce fichier exotique présent** (le fichier a ensuite été supprimé).
- Mesure : qualité 3, Compatibility forcée : **119 images/s contre 165 en qualité 2 (−28 %)**, ≥ 60 mais avec quelques saccades de 64-83 ms à l'apparition des premières ombres (le pré-chauffage ne les couvre pas) ; qualité 1 : 167. En Forward+ les chiffres de qualité 3 (378) et 2 (250) sont dans le bruit de la carte NVIDIA (fréquence variable) et ne sont pas comparables.

### MEN-03 — Souris dans les menus — **Fait**
- Fait : signaux `Menu.row_hovered/row_clicked/prompt_clicked` ; survoler une ligne la choisit (même effet que ↑/↓), clic gauche la valide, clic sur « Entrée pour commencer / rejouer » (après le délai de 1,5 s en fin de partie) ; curseur main ; clavier inchangé ; les menus de départ, de pause et d'options en profitent.
- Preuve : `selftest_menu_mouse` (13 contrôles) avec de **vrais événements** `Input.parse_input_event` : survol → `_choice`/`menu.selected` changent ; clic droit et clic à côté : rien ; clic gauche → mode « Souris » retenu puis menu de l'écran puis TITRE ; clic sur l'invite → la partie commence ; pendant le délai de fin de partie le clic n'est pas pris.
- Limite : si le curseur est déjà posé sur une ligne quand un menu apparaît, cette ligne est choisie dès qu'il bouge (comportement habituel).

### MEN-04 — Écrans de fin — **Fait**
- Fait : `show_game_over(cause, score, lock := 0.0, stats := {})` et `show_victory(score, lock := 0.0, stats := {})` ; lignes « Niveau atteint : n sur 2 · Esprits vaincus : n » et « Meilleur score » (`Records`, `user://aku_best.cfg`, jamais écrit en mode capture ni en headless), bannière « Nouveau record ! » qui rebondit, rang de 1 à 3 chapeaux à la victoire (vies restantes, 3 au plus) ; Entrée rejoue toujours après `END_LOCK_TIME`.
- Écart : pour que tout tienne à 720p j'ai réduit un peu le titre (92 → 80 px) et le score (66 → 56 px) des écrans de fin ; les deux lignes de bilan sont regroupées.
- Preuve : `lot3_victory.png` et `lot3_gameover.png` ; `selftest_endings` (15 contrôles : un score plus bas ne bat pas le record, rang 2 puis plafonné à 3, les anciens appels sans bilan marchent) ; `selftest_screen_menu` (qui appelle `show_victory(1234, 0.0)`) vert.
- Rien n'a été persisté par mes tests : j'ai constaté qu'une de mes captures avait écrit `aku_best.cfg` (score de test 48250) et je l'ai supprimé.

### MEN-05 — Vie et transitions dans les menus — **Reporté**
Basse priorité dans le rapport ; non commencé (sorcière qui traverse le titre, dérive de caméra, cascade d'étiquettes, éclat sur le logo). Le balayage de wax entre deux niveaux (HUD-07) en est le seul élément fait.

### HUD-05 — Bonus animés et compacts — **Fait**
- Fait : l'icône du bonus ramassé (médaillon + glyphe, petite traînée) vole de sa position à l'écran jusqu'à sa ligne du HUD en 0,45 s (ease-out) ; mode compact (une plaque, une icône par bonus avec ses pastilles, 64 px de haut au lieu de 216, soit −152 px) dès 3 bonus ou une fenêtre de moins de 1000 px ; « MAX » : scintillement doré de 0,5 s sur le médaillon.
- Écart : la pastille de niveau s'allume à la collecte (pop existant), pas à l'arrivée de l'icône ; « bouclier prêt : lueur + touche » non modifié (il pulsait déjà).
- Preuve : `lot3_collect.png` (icône en vol vers la ligne FORCE à +0,2 s), `lot3_bonus.png` / `lot3_hud150_scale150.png` (rangée compacte) ; `selftest_hud_fit` vert.

### HUD-07 — Bilan de niveau — **Fait**
- Fait : pendant `LEVEL_CLEAR` (maintenant 3,0 s = `RECAP_TIME` 2,5 s + `SWEEP_TIME` 0,5 s) une plaque « NIVEAU n TERMINÉ » : esprits vaincus x / y, vies perdues, « Sans coup reçu : +1000 » (la prime est ajoutée au score) ; puis une bande de cercles de wax traverse l'écran (`hud_sweep.gdshader`) avant `_load_level` ; compteurs `kills`, `level_kills`, `level_total`, `level_hits` dans `Game`. `Hud.flash("Niveau terminé !")` a disparu (remplacé par la plaque).
- Preuve : `lot3_recap.png`, `lot3_sweep.png` ; `selftest_endings` : plus de vague → LEVEL_CLEAR, bilan visible, +1000 sans coup reçu et rien avec un coup reçu, puis le niveau 2 se charge après 3 s.

### HUD-08 — Accessibilité de l'interface — **Fait**
- Fait : taille de l'interface 100 / 125 / 150 % (`Hud.apply_scale` : chaque plaque grandit autour de son coin et la pile de gauche se redécale ; la barre du boss et le titre restent à 100 % pour ne pas recouvrir la pile) ; **tout texte du HUD ≥ 19 px** (`SCORE` 17 → 19, orbe 18 → 20, bouclier 18 → 20, nom des bonus 17 → 19, touches 16 → 19 ; plaques élargies en conséquence), soit ≥ 14,25 px effectifs à 960×540 (échelle 0,75) ; **contraste élevé** : plaques à 96 % avec bord blanc de 3 px (`HudDraw.plate`) et halo blanc sur les boules ennemies.
- Preuve : `lot3_960_hud150_scale150.png` (960×540, 150 % : aucune plaque coupée ni chevauchée) ; `selftest_hud_fit` (34 contrôles dont le contraste texte/plaque : ≥ 9,3:1 en contraste élevé, ≥ 4,5:1 en normal devant un fond gris 0,6 ; devant du blanc pur le texte crème donne encore 10,9:1).
- Limites : `lot3_hud150_scale150.png` (1280×720, 150 %) montre le titre de niveau qui touche la plaque du score (avant que je plafonne l'échelle du titre à 100 %, vérifié ensuite à 960×540) ; les couches plein écran (scores flottants, crochets) ne suivent pas l'échelle de l'interface.

### TEC-04 — Tests et documentation exacte — **Partiel**
- Fait : tests `selftest_hud_fit` (lot 1), `selftest_settings` (lot 1), `selftest_levels` (chaque JSON se charge, types connus, dates croissantes, x/y valides, un seul boss dans la dernière vague du dernier niveau), `selftest_pause`, `selftest_menu_mouse`, `selftest_endings`, `selftest_feel` (lot 2) ; `tools/perf_probe.gd` (copie de `rapport_mesure.gd`, l'original est intact) ; README : exemple du boss corrigé en `--time=31`, `--quality`, pause, options, souris, bilans, nouveaux effets, liste de tests.
- Non fait : `selftest_telegraph.gd` (dépend de ENN-01, lot 5).
- Un test échoue-t-il quand on réintroduit le défaut ? Vérifié pour `selftest_hud_fit` (largeur 140 px → rouge). Pour les autres je n'ai pas fait l'expérience inverse.

### Images/s après le lot 3 (même scénario, `perf_probe.gd`, `--power=4`, 12 s)
Compatibility forcée : qualité 2 **165** (p99 16,7 ms), qualité 1 167, qualité 3 119 ; Forward+ : qualité 2 250 (saccade de 44 ms à t = 5,7 s, une seule), qualité 3 378 (bruit). **Toujours ≥ 60 avec une grande marge.** Le coût propre du lot 3 en qualité normale n'est pas mesurable dans le bruit (le HUD plein écran et les menus ne dessinent presque rien en jeu).

## 5. Lot 4 — La sorcière (EN GRANDE PARTIE)

Fichiers créés : `scripts/witch_pose.gd`, `tests/selftest_pose.gd` (+ `.uid`).
Modifiés : `scripts/witch.gd` (roulis à ressort, gestes, mort, atterrissage), `scripts/witch_look.gd` (balai, chat, tresses, boucles d'oreilles, métas), `scripts/effects.gd` (`Effects.dust`), `scripts/game.gd` (hauteur de caméra à pied, conseil d'atterrissage, mort), `scripts/config.gd`, `shaders/wax.gdshader` (uniform `lag`), `README.md`.
Aucun nom lu par les tests n'a changé (`_tilt`, `mode`, `position`, `steer()`, `hurt()`, `invincible`, `controls_enabled`, `feet_y()`, `jump_height()`… intacts) ; `Witch.bank()`, `die()`, `is_dying()` sont ajoutés.
Captures : « avant » `lot1_look_*` n'existe pas : ce sont les `rapport_look_vol_cote.png`, `rapport_look_vol_arriere.png`, `lot4_avant_vol.png` (jeu figé) ; « après » `lot4_look_vol_cote.png`, `lot4_look_vol_arriere.png`, `lot4_look_vol_trois_quarts.png`, `lot4_look_course_*.png`, `lot4_vol.png`, `lot4_run.png`, `lot4_2d.png`, `lot4_cmp_pose.png`, `lot4_cmp_pose2.png`, `lot4_cmp_witch.png` (avant | après), `lot4_cmp_run.png` (avant | après), `lot4_cmp_scarf.png`, `lot4_cmp_actions.png`.

### SOR-01 — Posture de vol — **Fait** (écarts importants)
- Fait : `WitchPose` (nœud ajouté au cavalier, priorité 50, avant les `BoneFollower`) : buste penché, tête redressée, **mains sur le manche, genoux pliés, pieds posés près du balai** ; balai relevé de 8° (`WitchLook.BROOM_PITCH`), brins plus petits (rayon 0,15 → 0,085 m, longueur 0,55 → 0,34 m), bout du manche et lueur violette réduits (0,045 → 0,035 et 0,07 → 0,05).
- **Écarts** : (1) pas de `TwoBoneIK3D` : le squelette FBX est à l'échelle ×100 puis ×0,376 (le rapport lui-même signalait le risque et prévoyait le repli « poser des rotations d'os ») ; j'ai écrit un solveur à deux os en coordonnées du monde (« tourne cet os par le plus court arc pour qu'il pointe là »), indépendant des axes locaux des os, et je n'ai **pas** essayé `TwoBoneIK3D` ; (2) les pieds sont des os à part (enfants de la racine du squelette) : il faut les déplacer aussi, sinon les chaussures restent au sol et la jambe s'étire ; (3) inclinaison : −0,38 rad au lieu de −0,28 pour obtenir le même effet mesuré (les os du bas se penchent moins que ceux du haut) ; (4) prise de main à 0,40 m devant les hanches au lieu de 0,55 m, parce que les bras (0,56 m) n'atteignaient pas le point du rapport ; la paume finit à 7-8 cm du point visé ; (5) l'animation d'assise reste figée à 0,35 s ; la posture est recalculée chaque image au-dessus (coût négligeable dans les mesures).
- Preuve : `lot4_cmp_pose2.png` (côté, trois quarts, dos : torse penché, deux mains sur le manche, jambes repliées) ; `selftest_pose` (22 contrôles) : **tronc penché de 14,3° (≥ 12°)**, mains à 7 et 8 cm des points de prise (< 12 cm), genoux pliés (26° et 25° d'angle contre 180° jambe tendue), pieds à 0,34 m de hauteur ; `selftest_run` et `selftest_obstacles` verts (`feet_y()`, `witch.mode`, `witch.position` inchangés).
- Non atteint : « le cône de brins occupe ≤ 8 % de la hauteur de l'image » sur `preview_look vol_arriere` : ce critère n'a pas de sens sur cette prévisualisation (caméra à 4,5 m, champ de 45°, la sorcière occupe l'image) ; en jeu, les brins occupent ≈ 8 % de la hauteur (≈ 57 px sur 720, mesure faite à l'œil sur `lot4_cmp_witch.png`) contre ≈ 12 % avant (≈ 87 px).

### SOR-03 — Inclinaisons en virage — **Partiel**
- Fait : roulis à ressort (`_roll += (cible − roll)·90·dt`, amortissement `exp(−12 dt)`) piloté par la vitesse lissée de JEU-01 ; lacet `−0,18 × vitesse relative` ; contrepoids : le buste se penche à l'opposé de 30 % du roulis (signe corrigé après coup : mon premier essai amplifiait le roulis). `_tilt` garde son nom ; la caméra ne lit que le roulis de virage (`bank()`), pas le tonneau.
- Preuve (`selftest_pose`) : **roulis de 33,3° au virage maximum** (≥ 25°), lacet de 10,2°, retombe sous 2° en 0,45 s après le relâchement (limite que je me suis donnée : 0,6 s ; le rapport demandait < 0,4 s pour l'oscillation seule, non mesurée séparément).
- Non fait : l'orbe de charge et l'aura restent enfants de `_tilt` (donc roulent avec lui) au lieu d'être sortis du pivot. Le sens du contrepoids n'est vérifié que par le raisonnement sur les signes, pas par une capture dédiée.

### SOR-04 — Secondaires — **Partiel**
- Fait : (1) `wax.gdshader` : uniform `lag` ; le bout du foulard reste en arrière quand elle accélère (`lag = (−vx, vy) × 0,012`, ≈ 12 cm au bout à pleine vitesse) et l'ondulation augmente avec la charge ; (2) chapeau : ressort (se penche à l'opposé du déplacement et en charge), pointe en retard, sursaut à chaque tir.
- Preuve : `lot4_cmp_scarf.png` (même modèle, foulard sans décalage | avec décalage : le bout descend et recule nettement) ; le ressort du chapeau n'est vérifié que par le code et le jeu en marche (pas de test chiffré).
- Non fait : ruban plus long et deuxième pan, queue du chat qui balance, `SpringBoneSimulator3D` (risque signalé par le rapport, non essayé).

### SOR-05 — Le chat — **Fait** (petites omissions)
- Fait : reculé sur les brins (`BROOM_Z + 0,85`), assis, échelle 0,9 ; albédo `(0.015, 0.015, 0.02)` et rugosité 0,45 (blanc → `(0.03, 0.03, 0.04)`) ; yeux 0,12 → 0,15 ; réactions : il se baisse au tir, fait le dos rond pendant le tonneau.
- Preuve : `lot4_cmp_witch.png` (de dos : le chat ne masque plus la robe, le motif wax est entièrement visible), `lot4_cmp_pose2.png` (de côté : bien posé sur le balai).
- Non fait : oreilles aplaties à grande vitesse, lueur additive des yeux.

### SOR-06 — Animations d'action en vol — **Partiel**
- Fait : (a) recul du balai et des mains à chaque tir (`_recoil`, 0,08 s) ; (b) charge : buste plus penché, foulard plus ondulant ; sort chargé : recul plus fort (`_release`) ; (c) choc en vol : **tonneau complet** de 0,45 s et étincelles rouges ; (d) bouclier : bras écartés 0,25 s ; (f) **mort** : elle tourbillonne et tombe 0,6 s avant de disparaître (`Witch.die()`).
- Écarts : la mort se joue derrière le fondu de l'écran GAME OVER (qui s'affiche tout de suite, comme l'exige `selftest_screen_menu`), et au ralenti de la mort (×0,35) : elle dure donc ≈ 1,7 s réelles ; pas de dérive latérale de 0,8 m après un choc (risque pour les collisions).
- Preuve (`selftest_pose`) : un tir fait reculer le balai ; **tonneau de 6,3 rad sur 6,28** pendant 0,5 s et la caméra ne roule pas avec (roulis lu 0,00) ; `hurt()` donne toujours l'invincibilité ; après `_hurt_player()` à 1 vie : GAME OVER tout de suite, elle tourbillonne (`is_dying()`), puis disparaît 2,2 s plus tard, échelle de temps revenue à 1 ; `selftest_screen_menu` et `selftest_effects` verts.
- Non fait : tremblement pendant la charge, flash au bouclier, respiration au repos (le balancement de vol existant reste). Les captures de la chute et du tonneau (`lot4_cmp_actions.png`) sont trop petites et partiellement cachées par le menu ou le clignotement d'invincibilité : **la preuve est surtout numérique**.

### SOR-07 — À pied — **Partiel**
- Fait : (1) **caméra** : à pied elle descend de 0,5 m (`RUN_CAMERA_LIFT = −0,5`) : les pieds sont à ≈ 7 % au-dessus du bord bas (≥ 6 % demandé), contre coupés avant (`lot4_cmp_run.png`) ; (2) atterrissage : poussière latéritique (`Effects.dust`, 8 bouffées brun-rouge) et écrasement du modèle 0,15 s ; (3) décollage : le modèle de vol apparaît en grandissant (0,6 → 1 en 0,15 s) au lieu d'un échange sec ; (4) tir à pied : `Female_Punch` 0,25 s à vitesse ×2 ; (6) conseil de saut seulement aux deux premiers atterrissages.
- **Écart** : le rapport proposait de monter la caméra de 0,6 m et de viser 0,5 m plus bas ; mesuré, cela éloigne encore les pieds du cadre (la caméra suit déjà la hauteur à 90 %, l'angle des pieds passe de 33° à 38° sous l'axe pour 35° de demi-champ). J'ai donc fait l'inverse (−0,5 m), vérifié par capture.
- Non fait : `Female_Jump` en fin de chute, accroupissement avant le bond, suppression du « mini balai transversal » : en regardant le modèle de près, c'est le bout (brins) du balai en bandoulière vu par la tranche, pas un second balai ; je ne l'ai pas retiré.
- Preuve : `lot4_cmp_run.png` ; `selftest_pose` : un tir à pied déclenche le geste, la caméra a changé de hauteur (`_foot_k` = 0,99), le troisième atterrissage n'affiche plus le conseil ; `selftest_run` et `selftest_obstacles` verts. La poussière n'a pas été vérifiée par une capture nette (le test ne lit que le code).

### SOR-08 — Identité — **Partiel**
- Fait : 7 tresses (capsules noires, rayon 0,024 m) sous le bord du chapeau et deux boucles d'oreilles dorées (billes de 0,022 m), le tout fabriqué en code sur l'os de la tête ; la peau reste `(0.27, 0.15, 0.09)`, aucun fichier de `assets/` n'est touché.
- Preuve : `lot4_cmp_scarf.png` (boucle d'oreille dorée visible de côté, tresses sombres derrière la tête) et `lot4_look_vol_arriere.png`.
- Non fait : yeux et lèvres lisibles de côté, tresses qui oscillent (elles suivent seulement la tête), wax différent pour la robe et le foulard (c'est CUL-03, hors périmètre). Les tresses sont un peu raides et peu visibles : jugement visuel à confirmer.

### Images/s après le lot 4 (`perf_probe.gd`, `--power=4`, niveau 1 depuis 8 s, 12 s)
Compatibility forcée : **152-158** (p99 16,7-17,8 ms), boss 147 ; Forward+ : **263-294**. Aucune saccade > 40 ms après 3 s en Compatibility ; une de 43 ms à 6,1 s dans un passage Forward+. Toujours ≥ 60 avec une grande marge. Le coût visible du lot 4 est le contour (primitives 236 k → 266 k) : dans le bruit de mesure pour les images/s.

## 6. Lot 5 et suivants
Non commencés. Le lot 5 (esprits et boss) est optionnel dans la consigne et je m'arrête ici : les lots 1 à 4 sont faits ou documentés comme partiels, le journal est à jour. Les lots 6 et 7 sont hors périmètre.

## 7. Ce qui reste risqué ou non vérifié (synthèse)
- Pas de manette sur cette machine : vibration, boutons de pause / options sur manette non testés.
- La posture de vol a été réglée à l'œil sur des captures de côté, trois quarts et dos ; le comportement du solveur avec d'autres animations (le modèle ne joue que la pose d'assise figée) n'est pas garanti.
- Forward+ : tout a été vu aussi dans ce moteur (nouveau sur cette machine) mais surtout par captures du lot 1 ; les mesures d'images/s en Forward+ sont bruitées (carte NVIDIA à fréquence variable).
- Qualité haute (ombres de la lune + MSAA 2×) : −28 % en OpenGL et quelques saccades de 64-83 ms à l'apparition des ombres.
- Nom du boss et vocabulaire « esprits » inchangés (décision du propriétaire, voir §0.4).
