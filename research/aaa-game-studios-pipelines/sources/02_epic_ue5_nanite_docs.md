# Source 02 — Epic Games : Nanite Virtualized Geometry (Unreal Engine 5)

- **ID:** `02`
- **Slug:** `epic-ue5-nanite-docs`
- **Titre:** Nanite Virtualized Geometry in Unreal Engine
- **URL:** https://dev.epicgames.com/documentation/en-us/unreal-engine/nanite-virtualized-geometry-in-unreal-engine
- **Auteur / Organisation:** Epic Games (Documentation Unreal Engine 5.9)
- **Date:** 2026 (documentation officielle en ligne UE 5.9)
- **Type:** `primary`
- **Crédibilité:** 5/5 | **Récence:** 5/5
- **Biais:** Documentation officielle d'éditeur moteur mettant en avant les gains de productivité de Nanite, tout en précisant ses contraintes (complexité matériaux, streaming SSD).
- **Date de récupération:** 2026-11-25

## Résumé
Nanite convertit des maillages source de qualité cinéma (sculpts ZBrush, scans photogrammétriques) en clusters hiérarchiques compressés avec LOD dynamiques sans couture et streaming à la demande, en court-circuitant les draw calls classiques et la création manuelle des LODs.

## Citations Verbatim
> "Nanite is Unreal Engine's virtualized geometry system which uses an internal mesh format and rendering technology to render pixel scale detail and high object counts. It intelligently does work on only the detail that is visible on-screen and no more."

> "Now possible to directly import film-quality source arts, such as ZBrush sculpts and photogrammetry scans"

> "During rendering, clusters are swapped on the fly at varying levels of detail based on the camera view and connect perfectly without cracks to neighboring clusters within the same object. Data is streamed in on demand so that only visible detail needs to reside in memory. Nanite runs in its own rendering pass that completely bypasses traditional draw calls."
