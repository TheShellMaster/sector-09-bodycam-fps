# Source 01 — Activision Research : Architecture du Pipeline de Rendu Géométrique (IW Engine)

- **ID:** `01`
- **Slug:** `activision-iw-geometry-pipeline`
- **Titre:** Geometry Rendering Pipeline Architecture
- **URL:** https://research.activision.com/publications/2021/09/geometry-rendering-pipeline-architecture
- **Auteur / Organisation:** Michal Drobot (Activision Research / Infinity Ward)
- **Date:** Septembre 2021
- **Type:** `primary`
- **Crédibilité:** 5/5 | **Récence:** 4/5
- **Biais:** Publication technique interne d'Activision/Infinity Ward décrivant l'architecture propriétaire *Call of Duty* sans benchmark comparatif face aux moteurs concurrents.
- **Date de récupération:** 2026-11-25

## Résumé
Le pipeline d'IW Engine unifie des primitives géométriques hétérogènes (terrains heightfield, maillages denses, géométrie procédurale, végétation à fort overdraw) en les fusionnant vers des formats intermédiaires optimisés avant les passes de rendu principales. L'ombrage combine Forward+ et Visibility Buffer avec un système logiciel de Variable Rate Shading pour tenir un budget strict à 60 FPS et plus.

## Citations Verbatim
> "There are multiple rendering primitives used in the engine, varying in cost and visual complexity, that require different approaches for optimal rendering. Such primitives range between height field-based terrain, high density meshes, procedural meshes, and procedurally placed meshes as well as simple, yet heavy, overdraw models mostly used to represent foliage."

> "Our geometry processing pipeline unifies all those inputs via merging, into highly optimized intermediate formats, that are later used to prepare intermediate data for main rendering passes."

> "Main lit rendering effectively mixes Forward+ with Visibility Buffer style rendering approaches or optimal performance. Furthermore, all methods are optimized to work with our software variable resolution shading system."
