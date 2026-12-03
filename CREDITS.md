# Crédits & Licences

## Auteur

**SECTOR 09 // BODYCAM** est conçu et développé par **DJAKOUA KWANKAM BRAYAN STEVE** ([@TheShellMaster](https://github.com/TheShellMaster)).

Le code source (scripts GDScript, shaders, outils) et les créations originales du projet sont publiés sous **licence MIT** (voir [`LICENSE`](LICENSE)) :
tu peux les utiliser, les modifier et les redistribuer librement, à condition de **conserver la mention de copyright de l'auteur** et le texte de la licence.

## Assets tiers

Les assets ci-dessous ne sont **pas** couverts par la licence MIT du projet : ils restent sous la licence de leurs auteurs respectifs.

| Asset | Emplacement | Source | Licence |
| :--- | :--- | :--- | :--- |
| Soldat NPC riggé, animations soldat, bras FPS, fusil Rifle_01, sons de tir de fusil | `assets/real/fps_combat/` (et versions bakées dans `assets/real/baked/`, `assets/real/anim_libs/`) | [SummerEngine/template-3d-fps-simple-animated-npc](https://github.com/SummerEngine/template-3d-fps-simple-animated-npc) | MIT (© 2026 Summer Engine, voir `assets/real/fps_combat/LICENSE_SUMMER_MIT.txt`) |
| HDRI `dresden_station_night`, `aarfontein_dusk` | `assets/real/hdri/` | [Poly Haven](https://polyhaven.com) | CC0 |
| Textures PBR (asphalt_02, concrete_wall_008, red_brick, corrugated_iron_02, concrete_floor_02, wood_planks_dirt) | `assets/real/textures/` | [Poly Haven](https://polyhaven.com) | CC0 |
| Props scannés (barrel_03, ammo_box, concrete_road_barrier_02, wooden_crate_01) | `assets/real/props/` | [Poly Haven](https://polyhaven.com) | CC0 |
| Son de tir M9 (`real_pistol_shot.ogg`) | `assets/audio/` | [TheDahoom/FPS-Multiplayer-Template](https://github.com/TheDahoom/FPS-Multiplayer-Template), d'après Freesound #645317 par *darkshroom* | CC0 ([Freesound](https://freesound.org/s/645317/)) |

## Images générées pour le projet

- `assets/sky_warzone.jpg`, `assets/muzzle_flash.png` et `assets/smoke_puff.png` sont générés procéduralement (Python/NumPy). Ce sont des créations originales du projet, sous licence MIT.
- `assets/road_warzone.jpg` combine l'asphalte Poly Haven (CC0) et des marquages au sol générés procéduralement (MIT).

Les assets téléchargés peuvent être récupérés à nouveau avec `python3 tools/fetch_real_assets.py`.
