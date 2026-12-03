# Source 06 — id Software (id Tech 7) : Étude Graphique RenderDoc de DOOM Eternal

- **ID:** `06`
- **Slug:** `idtech7-doom-eternal-renderdoc`
- **Titre:** DOOM Eternal - Graphics Study
- **URL:** https://simoncoenen.com/blog/programming/graphics/DoomEternalStudy
- **Auteur / Organisation:** Simon Coenen (Graphics Programmer — analyse technique indépendante via RenderDoc)
- **Date:** 30 août 2020
- **Type:** `industry`
- **Crédibilité:** 4/5 | **Récence:** 4/5
- **Biais:** Rétro-ingénierie indépendante de frames Vulkan via RenderDoc (observée sur une scène PC), non une publication interne d'id Software.
- **Date de récupération:** 2026-11-25

## Résumé
id Tech 7 abandonne OpenGL et la Mega-Texture au profit d'un backend 100 % Vulkan (ressources bindless, skinning GPU par compute shaders, atlas d'ombres statiques en cache) et d'un pipeline Forward intégral sans G-Buffer, accompagné d'un rasterizer logiciel en compute shaders pour gérer des milliers de decals et lumières dynamiques à très haut framerate.

## Citations Verbatim
> "With Id Tech 7, the engine has moved away from OpenGL and is entirely built with a Vulkan backend allowing them to make better use of current generation GPU features, bindless resources in particular."

> "Just like its predecessor, Doom Eternal is using a forward rendering pipeline. Doom 2016 was mostly forward rendered with a thin G-Buffer for screen space reflections. However this time, everything is fully forward rendered omitting the G-Buffer."

> "For id Tech 7, a different approach was designed. They created a software rasterizer using compute shaders that executes in different stages. First, decals and lights are bound by hexahedra - A shape with 6 faces - and sent to the compute rasterizer pipeline."
