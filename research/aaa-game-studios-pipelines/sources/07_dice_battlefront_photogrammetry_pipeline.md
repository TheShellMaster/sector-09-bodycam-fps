# Source 07 — EA DICE : Photogrammétrie, Maya/ZBrush/Substance Painter & Budget Texture

- **ID:** `07`
- **Slug:** `dice-battlefront-photogrammetry-pipeline`
- **Titre:** DICE: Behind the Art of Battlefield and Battlefront
- **URL:** https://80.lv/articles/001agt-dice-behind-the-art-of-battlefield-and-battlefront
- **Auteur / Organisation:** Joel Zakrisson, Carl Palacios, Petter Sköld, Daniel Henefalk (EA DICE) ; interview par Kirill Tokarev (80 Level)
- **Date:** 18 février 2019
- **Type:** `primary`
- **Crédibilité:** 5/5 | **Récence:** 3/5
- **Biais:** Retour d'expérience d'artistes DICE valorisant l'organisation en pods du studio, tout en documentant honnêtement les échecs de bake et les contraintes mémoire.
- **Date de récupération:** 2026-11-25

## Résumé
L'équipe 3D d'EA DICE travaille en « pods » pluridisciplinaires sur un pipeline strict en 3 phases (whiteboxing -> géométrie propre + maillages techniques LOD/collision/raycast/lightmap -> polissage ZBrush/Substance Painter). Elle combine scans terrain réels (RealityCapture, xNormal), outils Houdini dans Maya, jeux d'UV séparés pour masques peints dans Substance Painter, et réutilisation de trims/détails normalisés pour respecter un budget VRAM strict.

## Citations Verbatim
> "UV mapping of tiling textures easily results in overlaps and unoptimized layouts, so it’s common at DICE to create new UV sets specifically for masks. The masks are then painted in Substance Painter on the separate UV set. In this case, all corner bricks needed to be included as well, so we used “Transfer Attributes” in Maya to place them on top of the UV shells of their corresponding walls."

> "All of the assets were scanned in RealityCapture and baked in Xnormal . The normal maps turned out pretty bad due to Caserta Palace’s highly reflective surfaces, so we had to settle with mostly color information."

> "All missing pieces were therefore kitbashed with elements from already baked assets and tiling trim textures. This would be an efficient way of creating new high-quality content without creating more textures, which we didn’t have texture memory for (the level’s texture budget)."

> "As our games and maps have grown in size – with larger quantities of assets – we’ve been looking for new ways to combat our limited texture memory. The techniques with detail textures have therefore carried over to hard surface assets too, but for normal maps only. It was used extensively in Battlefront II, where all props had a low-res normal map with tiled details overlaid."
