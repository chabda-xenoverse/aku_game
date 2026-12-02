# Aku — rapport de jugement (agent n°3, le juge)

Date : 2026-12-02. Version « avant » : `/home/shabda/aku_game_baseline` (jamais modifiée). Version « après » : `/home/shabda/aku_game`.
Méthode : lecture des deux rapports, du README et de tout le diff ; tests headless relancés ; contre-épreuves sur une copie (supprimée depuis) ;
captures en vraie fenêtre des deux versions avec les mêmes scénarios, en Forward+ (NVIDIA RTX 4050, défaut de la session) ET en Compatibility
(`--rendering-method gl_compatibility`, Intel RPL-P) ; scénarios scriptés avec de vrais événements d'entrée (clavier, souris) ; mesures d'images/s.
Toutes les captures citées ont été ouvertes et regardées. Elles sont dans `/home/shabda/aku_game/.godot/shots/` (préfixes `juge_avant_*`, `juge_apres_*`,
montages `juge_cmp_*`). Je n'ai modifié ni le jeu ni la copie figée.

## 1. Résumé en 10 lignes

1. L'agent n°2 a livré les lots 1 à 3 presque entièrement et le lot 4 en partie : 38 fiches sur 60 traitées (26 « Fait », 12 « Partiel », 1 « Reporté »). Les 22 autres n'ont pas été touchées (lots 5, 6, 7), ce qu'il dit honnêtement.
2. Ses affirmations importantes se vérifient : tests (283 contrôles verts, 0 échec, `selftest_restart` → 0 `ERROR`), captures, mesures de saccades, pause/options/souris en vraie fenêtre.
3. L'image est nettement meilleure : halo de lune, horizon chaud, flaques de lumière sous les lampadaires, étalonnage nocturne, contour de la sorcière, balai réduit, boules ennemies lisibles.
4. Le « toucher » est transformé : inertie, caméra dynamique, vignette rouge de dégâts, hit-stop, scores flottants, crochet de visée, traits de vitesse.
5. Les menus gagnent une vraie pause, un écran d'options persistant, la souris et des écrans de fin riches ; le HUD n'a plus de texte tronqué et ne masque plus le boss.
6. Les saccades de première apparition disparaissent (de 76 à 114 ms après 3 s à au plus 41 ms), au prix de −5 à −11 % d'images/s ; on reste à 130 images/s ou plus partout.
7. Aucune régression bloquante trouvée (commandes, flux des menus, rejouer, atterrir/sauter/s'envoler, vue 2D, game over : identiques ou meilleurs).
8. Ce qui n'a pas bougé : esprits, boss (toujours avec son chapeau, sans phases ni préavis de tir), niveaux, durée (≈ 1 min 30), vue 2D, vitrines surexposées, culture/décor.
9. Défauts non avoués : 3 tests sur 16 contre-épreuves sont tautologiques ; les outils `preview_*` écrivent un faux meilleur score dans les données de l'utilisateur ; l'animation de mort de la sorcière est quasi invisible ; l'image est plus sombre (≈ +10 points de pixels presque noirs).
10. Sécurité : rien de suspect. Culture : conforme (peau non éclaircie, aucun mot fon/yoruba/goun, noms d'origine conservés).

## 2. Verdict global

**Bonne passe, honnête et solide : ≈ 7,5/10 pour le travail livré, jeu passé de ≈ 6,1 à ≈ 7,4 en moyenne.** L'agent n°2 a tenu ses promesses sur l'image, le game feel, les menus et la technique,
sans casser l'existant. Il n'a pas touché au contenu de jeu (ennemis, boss, niveaux), qui reste la plus grande faiblesse. Les réserves sont mineures (tests tautologiques,
ombre au sol presque invisible, effets de vitesse discrets, fiabilité de l'outillage), jamais bloquantes.

## 3. Notes avant / après (sur 10)

| Axe | Avant | Après | Justification (capture ou mesure) |
|---|---|---|---|
| Graphisme et ambiance | 5,5 | 7,5 | Lune sans halo et route sans lumière (`juge_avant_fp_vol.png`) → halo, horizon orangé, flaques ambre sous chaque lampadaire (`juge_apres_fp_vol.png`) ; retenu : vitrines blanc pur encore là, image plus sombre (pixels de luminance < 20 : 33 → 44 % en Forward+, 52 → 59 % en Compatibility), vue 2D toujours un mur de façades et plus sombre (`juge_cmp_2d_crop.png`) |
| La sorcière | 5,0 | 6,5 | Assise « sur une chaise » avec un balai énorme (`juge_cmp_look_cote.png`, `juge_cmp_look_arriere.png`) → mains sur le manche, genoux pliés, balai réduit, chat visible, contour, tresses ; retenu : buste penché de 14° seulement, bras raides, pas d'IK, l'animation de mort se joue derrière le menu |
| Esprits et boss | 5,0 | 5,5 | Seules les boules ennemies sont meilleures (pointes, halo sombre, `juge_apres_fp_boss.png`) et le crochet de visée ; `spirit.gd`, `boss.gd`, `enemy.gd`, `ghost.gdshader` et les niveaux sont identiques à la version figée (le boss porte toujours un chapeau pointu, aucun préavis de tir, mort instantanée) |
| Effets | 6,5 | 7,5 | Explosion de mort du boss : blob blanc énorme → boule colorée, 2,9 éclairs/s au lieu de 6 (`juge_cmp_fx_boss2.png`) ; vignette de dégâts (`juge_apres_scen2_04_hurt.png`), poussière, anneau de bouclier ; retenu : traits de vitesse discrets (≈ 5 à 12 traits), traînée du balai en vue 2D ressemble à un rayon |
| HUD et animations de HUD | 7,0 | 8,5 | « BOUCLIER ACTI » → « BOUCLIER ACTIF » (`juge_cmp_hud_actif.png`), pile centrale libérée pendant le boss (`juge_cmp_hud_boss.png`), « +100 » flottants (`juge_scen2_B.png`), bilan et balayage de wax (`juge_hud_B.png`) ; retenu : le mode compact perd les noms et le mot « MAX » (`juge_cmp_hud_max.png`) |
| Menus | 7,5 | 8,5 | Pause, options (9 réglages) et clic souris réels (`juge_scen_A.png`), écrans de fin avec bilan et record (`juge_cmp_menu_fin.png`, `juge_cmp_menu_vic.png`) ; MEN-05 (vie dans les menus) non fait |
| Interactions et game feel | 5,0 | 7,5 | Mouvement instantané, aucun retour de dégâts → inertie (dérive 0,48 m, arrêt en 0,117 s), caméra dynamique, hit-stop, vignette, crochet de visée, pause ; retenu : contenu et durée inchangés (≈ 1 min 30) |
| Technique et performances | 7,0 | 8,0 | Saccades de 76 à 114 ms après 3 s (les deux moteurs) → au plus 41 ms ; 1re explosion en prévisualisation 1-2 → 59-62 images/s ; 14 suites / 283 contrôles contre 6 / 116 ; mais −5 à −11 % d'images/s, 3 tests tautologiques, outillage qui salit les données utilisateur |
| **Moyenne** | **6,1** | **7,4** | |

## 4. Fiche par fiche (statut déclaré → statut vérifié)

Légende : Confirmé / Confirmé avec réserves / Partiellement confirmé / Non confirmé / Régression.

### Lot 1 — L'image

| Fiche | Déclaré | Vérifié | Preuve |
|---|---|---|---|
| GFX-01 Étalonnage nocturne | Fait | **Confirmé** | `juge_avant_fp_vol.png` → `juge_apres_fp_vol.png` ; valeurs `city.gd` conformes au rapport ; coût nul ; attention : pixels très sombres +10 points |
| GFX-02 Post-traitement | Fait | **Confirmé** | vignette visible, HUD net ; aberration à 0,009 (franges encore visibles sur les barres de route en bas de `juge_apres_fp_2d.png`) ; coût −5 à −11 % |
| GFX-03 Ombre sous la sorcière | Partiel | **Confirmé (partiel, comme avoué)** | l'ombre existe mais reste presque invisible même éclaircie ×1,8 (`juge_cmp_ombre.png`) ; ombres de la lune livrées via Qualité haute (`juge_cmp_qualite.png`, −25 % d'images/s mesuré : 163 → 122) |
| GFX-04 Lune, étoiles, ciel | Fait | **Confirmé** | halo + dôme orangé sur toutes les captures « après » ; « mers » de la lune discrètes (avoué) |
| GFX-05 Lumière de rue | Fait | **Confirmé** | flaques ambre ; reflets des vitrines non faits (avoué) |
| HUD-01 Étiquette tronquée | Fait | **Confirmé** | `juge_cmp_hud_actif.png` (« ACTI » → « ACTIF ») ; mutation `LABEL_W=140` → `selftest_hud_fit` rouge (3 échecs) |
| HUD-02 Pile centrale | Fait | **Confirmé** | `juge_cmp_hud_boss.png` : centre libre ; messages en bas |
| TEC-01 Pré-chauffage | Fait | **Confirmé** | voir §6 : plus de saccade > 41 ms après 3 s ; 1re explosion 1-2 → 59-62 images/s |
| SOR-02 Silhouette | Fait | **Confirmé** | liseré net sur chapeau, épaules, bras (`juge_cmp_look_arriere.png`) ; peau inchangée (0.27, 0.15, 0.09) ; lumière de bord imperceptible (avoué) |
| ENN-02 Boules ennemies | Fait | **Confirmé** | `juge_avant_fp_boss.png` (nuages violets) → `juge_apres_fp_boss.png` (pointes, halo sombre, cœur clair) |
| FX-05 Explosions | Partiel | **Confirmé (partiel)** | `juge_cmp_fx_boss2.png` ; rythme 0,34 s ; débris non faits ; le blanc saturé (≥ 245) reste à 2-3 % |
| MEN-02a Settings | Fait | **Confirmé** | `selftest_settings` ; fichier `user://aku_settings.cfg` créé par mes scénarios, valeurs par défaut |
| CUL-05 Garde-fous | Partiel | **Confirmé (partiel)** | sous-titre « un conte de nuit » (`juge_cmp_menu_titre.png`) ; boss non renommé |

### Lot 2 — Le toucher

| Fiche | Déclaré | Vérifié | Preuve |
|---|---|---|---|
| JEU-01 Réactivité | Fait | **Confirmé** | vraie fenêtre : flèche droite 0,6 s → x 5,53 puis 6,01 (dérive 0,48 m) ; atterrir/sauter/double-appui identiques à la version figée ; mutation `DECEL=8` → `selftest_feel` rouge |
| JEU-02 Caméra | Fait | **Confirmé** | roulis perceptible sur `juge_apres_fp_vol.png` ; secousse à 0 % testée (mutation → 2 échecs) ; hauteur à pied faite autrement (−0,5 m), pieds visibles (comparer `juge_avant_fp_run.png` et `juge_apres_fp_run.png`) |
| FX-01 Vitesse | Fait | **Partiellement confirmé** | traits présents mais discrets : 4 à 6 sur `juge_apres_fp_p4.png`, ≈ 12 à 1800×1000 (`juge_apres_fp_vol1800.png`), le critère « ≥ 20 traits » n'est pas atteint à l'œil ; ils ressemblent parfois à des étoiles filantes ; traînée du balai peu visible de dos |
| FX-02 Vignette de dégâts | Fait | **Confirmé** | `juge_apres_scen2_04_hurt.png` ; mesuré en vraie fenêtre : `damage` 0,72 à +0,12 s puis 0,00 à +0,7 s, vies 3 → 2 |
| FX-03 Hit-stop | Fait | **Confirmé** | `Engine.time_scale` revient à 1,00 (reprise de pause, rejouer) ; mutations « jamais restauré » et « plafond retiré » → rouge |
| HUD-03 Scores flottants | Fait | **Confirmé** | « +100 » près du kill (`juge_scen2_B.png`, case 05_kill) |
| HUD-04 Vie faible | Fait | **Confirmé** | « DERNIÈRE VIE ! » et bords rouges doux (`juge_scen2_B.png`, case 06) |
| JEU-03 Visée | Partiel | **Confirmé (partiel)** | crochet blanc et viseur chaud sur le boss (`juge_apres_fp_boss.png`) ; trait vertical absent (avoué) |
| JEU-04 Retours d'information | Partiel | **Confirmé (partiel)** | tableau du rapport n°2 cohérent avec ce que j'ai vu ; recul du balai en lot 4 |
| HUD-06 Indicateurs de danger | Partiel | **Partiellement confirmé** | petits triangles minuscules en haut de l'écran ; chevrons limités à la périphérie (avoué) ; testés (≤ 6), peu visibles sur mes captures |

### Lot 3 — Pause, options, menus, accessibilité

| Fiche | Déclaré | Vérifié | Preuve |
|---|---|---|---|
| MEN-01 Pause | Fait | **Confirmé** | scénario réel : Échap → état PAUSÉ, `level_time` figé 1 s, Échap dans les options → menu pause, Échap → reprise ; Échap quitte toujours aux menus de départ ; `juge_scen_A.png` |
| MEN-02b Options | Fait | **Confirmé** | 9 réglages + Retour (`juge_scen_A.png`), qualité cyclable au clic (2 → 3 → 1 → 2) ; mutation « sans bornes » → rouge |
| MEN-03 Souris | Fait | **Confirmé** | clic réel sur la ligne « Qualité » en vraie fenêtre → valeur suivante ; mutation `MOUSE_FILTER_IGNORE` → 6 échecs |
| MEN-04 Écrans de fin | Fait | **Confirmé** | `juge_cmp_menu_fin.png`, `juge_cmp_menu_vic.png` (niveau, esprits, meilleur score, « Nouveau record ! », 3 chapeaux) |
| HUD-05 Bonus animés/compacts | Fait | **Confirmé avec réserves** | mode compact vu partout ; icône volante non repérée sur ma capture à +0,25 s (popup et messages vus) ; noms et « MAX » perdus en mode compact |
| HUD-07 Bilan de niveau | Fait | **Confirmé** | `juge_hud_B.png` : « NIVEAU 1 TERMINÉ », « Sans coup reçu : +1000 », balayage de wax, titre du niveau 2 |
| HUD-08 Accessibilité | Fait | **Confirmé** | 125 % et 150 % en 960×540 : rien de coupé (`juge_cmp_scale.png`) ; textes ≥ 19 px ; échelle du titre et des couches plein écran non suivie (avoué) |
| TEC-04 Tests et docs | Partiel | **Confirmé (partiel)** | 8 nouveaux tests ; `selftest_telegraph` absent ; mais 3 contre-épreuves sur 16 survivent (§7) ; README corrigé (`--time=31`) mais une phrase obsolète demeure (ligne 246) |
| MEN-05 Vie dans les menus | Reporté | **Confirmé non fait** | |

### Lot 4 — La sorcière

| Fiche | Déclaré | Vérifié | Preuve |
|---|---|---|---|
| SOR-01 Posture de vol | Fait | **Confirmé avec réserves** | mains sur le manche, genoux pliés, balai plus petit (`juge_cmp_look_cote.png`) ; buste penché de 14° mais discret, bras tendus raides ; le test mesure la pose par défaut de `WitchPose`, pas la valeur pilotée par `Witch` (mutation sur le pilote survit) |
| SOR-05 Chat | Fait | **Confirmé** | `juge_cmp_look_arriere.png` : le motif wax n'est plus masqué |
| SOR-03 Banking | Partiel | **Confirmé (partiel)** | roulis 33° testé ; orbe et aura toujours dans le pivot |
| SOR-04 Secondaires | Partiel | **Confirmé (partiel)** | foulard décalé visible ; ressort du chapeau invisible sur mes images |
| SOR-06 Animations d'action | Partiel | **Confirmé (partiel)** | tonneau testé ; **la mort est jouée derrière le menu GAME OVER et au ralenti : le joueur ne la voit pas** (`juge_apres_scen2_08_mort_0_4s.png` : le menu couvre déjà tout à +0,4 s) |
| SOR-07 À pied | Partiel | **Confirmé (partiel)** | pieds visibles (≈ 8 % au-dessus du bord bas) |
| SOR-08 Identité | Partiel | **Confirmé (partiel)** | tresses et boucle d'oreille visibles en gros plan seulement |

### Non fait / reporté (vérifié)

ENN-01, 03, 04, 05, 06, 07, 08 (aucun fichier d'ennemi, de boss, de niveau ni `ghost.gdshader` n'a changé), FX-04, FX-06 (37 à 41 lumières omni, objectif ≤ 30 non atteint), JEU-05 à JEU-08 (durée inchangée ; `Settings.seen_tips`/`mark_seen`
sont du code mort), TEC-02, TEC-03 (appels de dessin ≈ 2000 en Compatibility, objectif ≤ 1500), GFX-06, GFX-07, GFX-08, CUL-01 à CUL-04 : **Non fait**, conforme à l'aveu de l'agent n°2.

## 5. Régressions

Aucune régression bloquante. Points testés et leur résultat :

| Point | Résultat |
|---|---|
| ZQSD / flèches / souris | `selftest_controls` 39 verts ; flèches testées en vraie fenêtre ; souris via `selftest_menu_mouse`/`selftest_controls` |
| COMMANDES → TAILLE DE L'ÉCRAN → TITRE → jeu | identique (vraie fenêtre : états 0 → 1 → 2 → 3) ; la touche O ouvre les options du titre, Échap les referme |
| Rejouer | Entrée sur GAME OVER recharge la scène, retour au titre, `Engine.time_scale` = 1,00 |
| Bouclier en réserve | `selftest_shield` 10 verts ; libellé corrigé |
| Atterrir / courir / sauter / s'envoler | comportement identique avant et après (script comparatif : même résultat `mode=2`, saut, `mode=0` après double appui) |
| Vue 2D (P) | fonctionne (`Vue 2D` affichée) ; plus sombre qu'avant (luminance moyenne 58 → 49 en Forward+, 64 → 44 en Compatibility) |
| Fin de niveau, boss, Game Over, Victoire | fonctionnent, écrans enrichis |
| Lisibilité du HUD en 960×540 | meilleure (`juge_apres_fp_vol960.png`) |

Réserves à connaître (pas des régressions bloquantes) :
- **Le mode compact des bonus** retire les noms (FORCE, BOULES…) et le mot « MAX » ; seules la forme et la couleur de l'icône et les pastilles restent.
- **Ambiance plus sombre** : ≈ 10 points de pixels presque noirs en plus. Lisible sur ma machine, mais la marge est mince en Compatibility et en vue 2D.
- **Échap ne quitte plus en pleine partie** (voulu et documenté) : c'est un changement d'habitude.
- **Fatigue visuelle** : rien d'agressif trouvé : hit-stop ≤ 120 ms, flashs de boss ≈ 2,9/s, vignette rouge douce à 1 vie, option « Réduire les flashs / mouvements » présente ; j'ai analysé le code et les captures, je n'ai pas fait de test de confort sur la durée.
- **Effets lourds** : dans la prévisualisation d'explosions (écran rempli d'effets) le jeu passe de 119-135 à 84-101 images/s ; cela reste > 60.

## 6. Performances (outil de l'agent n°1 `rapport_mesure.gd`, 1280×720, vsync coupé, `--power=4`, 12 s, 2 passages chacun)

| Scénario | Moteur | Avant (images/s, p99 ms) | Après (images/s, p99 ms) | Écart |
|---|---|---|---|---|
| Niveau 1, 1280×720 | Forward+ NVIDIA | 292 / 301 ; 12,7 / 12,1 | 262 / 267 ; 12,9 / 13,0 | −11 % |
| Boss | Forward+ | 260 / 261 | 268 / 248 | ≈ −1 % |
| 1800×1000 | Forward+ | 298 / 306 | 283 / 288 | −5 % |
| Niveau 1, 1280×720 | Compatibility Intel | 176 / 180 ; 15,1 / 13,8 | 164 / 160 ; 13,3 / 14,9 | −8 % |
| Boss | Compatibility | 170 / 169 | 160 / 158 | −6 % |
| 1800×1000 | Compatibility | 148 / 149 ; 14,4 / 17,5 | 132 / 131 ; 16,7 / 16,2 | −11 % |
| Niveau 1, Qualité normale → haute | Compatibility | — | 163 → 122 | −25 % |

- **Objectif « ≥ 60 images/s à `--power=4` » : tenu partout** (minimum mesuré : 131 images/s).
- **Saccades > 40 ms après 3 s** (images « HITCH ») : avant = 76 et 96 ms à t = 4,1 s en Forward+ ; 114, 98, 61, 70, 40 ms en Compatibility (jusqu'à t = 8 s) ; **après = aucune en Forward+ à 1280×720, au plus 41 ms (une fois, à 1800×1000) en Compatibility** → critère du rapport n°1 tenu à 1 ms près. Les saccades de démarrage (133-150 ms) sont cachées par le rideau noir du pré-chauffage.
- Appels de dessin : inchangés (≈ 1050 en Forward+, ≈ 2000 en Compatibility) ; primitives +10 à +15 % (contour). Lumières omni : 37 à 41 (objectif FX-06 ≤ 30 non traité).
- Première explosion en prévisualisation : 1-2 images/s (avant) → 59-62 (après).

## 7. Tests

- Les 14 suites passent : run 8, screen_menu 25, controls 39, shield 10, obstacles 10, effects 24 (= 116 d'origine, **aucun test existant modifié**) + hud_fit 34, settings 10, feel 32, pause 27, menu_mouse 13, levels 14, endings 15, pose 22. **Total 283 verts, 0 échec ; `selftest_restart | grep -c ERROR` → 0.** Chiffres identiques au journal de l'agent n°2.
- **Contre-épreuves** (une condition affaiblie à la fois dans une copie, supprimée depuis) : 16 mutations, **13 détectées** (largeur 140 px du bouclier, hit-stop jamais restauré, plafond du hit-stop, secousse ignorant le réglage, pause qui ne pause pas, clics ignorés, réglages sans bornes, freinage lent, record écrasé, prime toujours donnée / jamais ajoutée, type d'ennemi inconnu, pose par défaut droite), **3 survivent** :
  1. `PERFECT_BONUS := 0` : `selftest_endings` compare au même `GameConfig.PERFECT_BONUS` (tautologie) ;
  2. `POPUP_POOL := 400` : `selftest_feel` compare à `GameConfig.POPUP_POOL` (tautologie) ;
  3. inclinaison du buste pilotée par `Witch` : `selftest_pose` ne mesure que la pose par défaut du modèle.
  L'agent n°2 n'avait fait l'expérience inverse que pour `selftest_hud_fit` ; les nouveaux tests ont un vrai pouvoir de détection (≈ 80 %), pas total.

## 8. Sécurité et hygiène

**Rien de suspect.** Détail :
- `OS.execute`, `OS.shell_open`, `OS.create_process`, `HTTPRequest`, `HTTPClient`, TCP/UDP/WebSocket, `Thread`, `JavaScriptBridge`, `Expression`, GDExtension, URL `http(s)://` : **aucune occurrence** dans `scripts/`, `shaders/`, `tests/`, `tools/`, `scenes/`.
- Accès fichiers : `FileAccess` seulement pour lire les JSON de `res://levels` (jeu et tests) ; `ConfigFile` seulement vers `user://aku_settings.cfg` et `user://aku_best.cfg` (et `user://aku_settings_test.cfg`, supprimé par son test) ; aucune écriture hors du dossier utilisateur de Godot ; les outils d'aperçu écrivent des PNG vers `.godot/shots/` (chemins en dur déjà présents dans la version figée).
- `project.godot`, `scenes/`, `assets/` (modèles, textures) et `assets/CREDITS.md` sont **identiques** à la copie figée : aucun nouvel asset externe, aucun téléchargement, aucun besoin de crédit supplémentaire.
- Aucun secret. `git status` : uniquement les fichiers attendus (scripts, shaders, tests, outil `perf_probe.gd`, rapport). `.godot/` est ignoré ; `game.gd.bak` et `fx.log` qui y traînent datent d'avant le travail.
- Défauts d'hygiène mineurs : (a) `Records.submit(score, not _autoplay)` écrit le meilleur score même quand c'est un outil d'aperçu qui affiche un faux écran de fin : mes lancements de `tools/preview_menu.gd gameover|victoire` ont créé `~/snap/godot-4/40/.local/share/godot/app_userdata/Aku/aku_best.cfg` avec la valeur **48250** (le système de permissions m'a refusé la suppression : **à supprimer à la main** ; `aku_settings.cfg` créé par mes scénarios contient les valeurs par défaut, sans conséquence) ; (b) l'en-tête de `tools/perf_probe.gd` renvoie encore vers `.godot/shots/rapport_mesure.gd`, hors dépôt ; (c) le README garde une phrase obsolète (« leur écran d'options arrive au lot suivant », ligne 246).

## 9. Culture et cadre

Conforme. Peau de l'héroïne : `SKIN = (0.27, 0.15, 0.09)` inchangée, plus de brillance seulement (rugosité 0,55) ; `juge_cmp_look_*.png` : peau toujours foncée. Aucune divinité, aucun objet cérémoniel, aucun symbole sacré ajoutés (nouveautés :
tresses, boucles d'oreilles dorées, poussière, ciel, lampadaires) ; `grep` de contrôle (vodun, fon, yoruba, goun, zémidjan, fétiche, masque, rituel, divinité…) : aucune occurrence parasite ; tous les textes ajoutés sont en français
(« Nouveau record ! », « Réduire les flashs », « DERNIÈRE VIE ! »…). Les noms d'origine sont conservés : « L'avenue des esprits », « La nuit des esprits » (`levels/*.json` identiques) et « L'Esprit du Lac Nokoué » (`GameConfig.BOSS_NAME`
non renommé, décision laissée au propriétaire). Rien d'écart à signaler.

## 10. Ce qui est vraiment réussi

1. L'ambiance nocturne : halo de lune, horizon chaud, flaques de lumière, contour de la sorcière (`juge_avant_fp_vol.png` vs `juge_apres_fp_vol.png`, idem en Compatibility `juge_*_gl_vol.png`).
2. Le retour d'information : vignette de dégâts, scores flottants, hit-stop, caméra, crochet de visée.
3. La pause, les options persistantes et la souris dans les menus, cohérentes avec le style wax existant.
4. Le pré-chauffage : plus de saccades gênantes après 3 s, sur les deux moteurs.
5. L'honnêteté du journal de l'agent n°2 : écarts, échecs d'essais, limites quasiment tous déclarés ; chiffres de tests reproduits à l'identique.

## 11. À corriger en priorité (classé)

1. **Esprits et boss** (lot 5) : toujours aucune télégraphie, aucune mort par dissolution, boss à chapeau pointu comme l'héroïne, un seul motif de phase, combat très court. C'est le plus gros écart restant.
2. **Contenu et durée** (lot 6) : ≈ 1 min 30 pour finir le jeu, 2 types d'esprits, aucun didacticiel ; `Settings.seen_tips` est du code mort.
3. **Lisibilité sombre** : remonter un peu le plancher de lumière (façades, vue 2D) ou proposer un réglage de luminosité ; la vue 2D (GFX-08) reste un mur de façades et a perdu de la lisibilité.
4. **Tests tautologiques** : remplacer les comparaisons à `GameConfig.*` par des valeurs littérales (prime 1000, 12 popups) et tester `lean` dans le jeu (`Witch`).
5. **Hygiène des outils** : ne pas persister `aku_best.cfg` depuis les outils d'aperçu ; corriger la phrase obsolète du README et l'en-tête de `perf_probe.gd`.
6. **Animation de mort** de la sorcière : la jouer avant d'afficher le menu (le rapport n°1 le proposait ; l'agent l'a empêché par contrainte de test) ou retarder le menu d'une demi-seconde.
7. **Traits de vitesse** : plus nombreux/plus fins, et raccourcir la traînée du balai en vue 2D.
8. **Mode compact des bonus** : réafficher « MAX » ou le nom au survol / quand un bonus est ramassé.
9. **Ombre au sol** de la sorcière : l'augmenter (alpha, taille) ou l'abandonner : en l'état elle ne sert à rien.

## 12. Recommandations pour la prochaine passe

1. **Lot 5 (esprits et boss)** en premier : ENN-01 (préavis de tir : anneau + lueur), ENN-04 (dissolution), ENN-08 (3 phases, boss sans chapeau, durée 45-75 s), ENN-07 (intro) ; écrire `selftest_telegraph` avec des valeurs littérales.
2. **Lot 6 (contenu)** : JEU-05 (niveau 3, modes de difficulté), JEU-06 (didacticiel : utilise enfin `seen_tips`), ENN-06 (3 nouveaux types avec les assets déjà présents), CUL-01 (taxi-motos, enseignes en français), GFX-06 (vitrines), GFX-08 (vue 2D).
3. **Lot 7 (technique)** : TEC-02 (viser ≤ 1500 appels de dessin en Compatibility, ≤ 30 lumières), TEC-03 (matériaux partagés) ; surveiller le coût de la qualité haute.
4. **Fiches partielles à reprendre** : GFX-03 (ombre), FX-01 (traits de vitesse), HUD-06 (triangles d'arrivée), SOR-03/04/06/07/08 (orbe et aura hors du pivot, queue du chat, animation de mort visible, `Female_Jump`/accroupissement, yeux et lèvres), MEN-05, JEU-03 (trait vertical).
5. Refaire les mesures dans les deux moteurs après chaque lot (l'outil `tools/perf_probe.gd` suffit) et garder la règle « jamais de saccade > 40 ms après 3 s ».

## 13. Ce que je n'ai pas pu vérifier

Vibration de la manette et boutons de manette (pas de manette) ; pause automatique à la perte de focus en vraie fenêtre (testée seulement par `selftest_pause`) ; icône de bonus en vol (vue seulement via le popup) ;
confort visuel sur une longue session ; Forward+ sur une autre carte graphique ; audio (hors périmètre).

## 14. Captures et fichiers utiles

Dossier : `/home/shabda/aku_game/.godot/shots/`

- Jeu en vol : `juge_avant_fp_vol.png` / `juge_apres_fp_vol.png` (Forward+), `juge_avant_gl_vol.png` / `juge_apres_gl_vol.png` (Compatibility) ; `juge_*_p4.png`, `juge_*_vol960.png`, `juge_*_vol1800.png`, `juge_*_run.png`, `juge_*_2d.png` (préfixes `fp_` et `gl_`).
- Boss : `juge_avant_fp_boss.png` / `juge_apres_fp_boss.png` ; effets : `juge_cmp_fx_boss2.png`.
- Sorcière : `juge_cmp_look_cote.png`, `juge_cmp_look_arriere.png`, `juge_cmp_look_course.png`, `juge_cmp_2d_crop.png`, `juge_cmp_ombre.png`.
- Esprits : `juge_cmp_esprits.png` (identiques : non touchés).
- Menus : `juge_cmp_menu_titre.png`, `juge_cmp_menu_fin.png`, `juge_cmp_menu_vic.png` ; pause/options/dégâts : `juge_scen_A.png`, `juge_scen2_B.png` ; flux : `juge_apres_flow_*.png`.
- HUD : `juge_cmp_hud_actif.png`, `juge_cmp_hud_boss.png`, `juge_cmp_hud_max.png`, `juge_hud_B.png` (bonus, bilan, balayage), `juge_cmp_scale.png` (125 % et 150 %), `juge_cmp_qualite.png`.
- Journaux bruts : `juge_t_*.txt` (tests), `juge_perf.log` (mesures), `juge_mut.log` et `juge_mut2.log` (contre-épreuves) ; scripts de scénario `juge_scen*.gd`, `juge_flow.gd`, `juge_hud*.gd`, `juge_takeoff.gd`.
