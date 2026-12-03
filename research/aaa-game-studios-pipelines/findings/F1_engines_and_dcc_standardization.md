# Finding F1 — Standardisation des Moteurs & Chaînes DCC Industrielles

- **Hypothèse associée:** H1 (Confirmée avec réserve sur les risques des moteurs propriétaires rigides)
- **Statut de triangulation:** **TRIANGULÉ** (3 types distincts : `primary`, `industry`, `discussion`)
- **Sources:**
  - `primary` : [01 Activision Research](../sources/01_activision_iw_geometry_pipeline.md), [02 Epic Nanite](../sources/02_epic_ue5_nanite_docs.md), [04 EA Frostbite FrameGraph](../sources/04_ea_frostbite_framegraph_gdc.md), [05 Guerrilla Decima](../sources/05_guerrilla_decima_scaling_tools.md), [07 EA DICE](../sources/07_dice_battlefront_photogrammetry_pipeline.md), [08 Ubisoft Montréal](../sources/08_ubisoft_for_honor_modular_kits.md), [12 Adobe Substance 3D](../sources/12_adobe_substance3d_materialx_gdc.md), [17 Epic QA](../sources/17_epic_ue_automation_qa.md)
  - `industry` : [06 id Tech 7](../sources/06_idtech7_doom_eternal_renderdoc.md), [09 Naughty Dog](../sources/09_naughty_dog_tlou_trim_pipeline.md), [11 Perforce P4](../sources/11_perforce_binary_assets_vcs.md), [24 GDC 2026](../sources/24_gdc_2026_engines_codev_pricing.md)
  - `discussion` : [25 BioWare Anthem](../sources/25_bioware_anthem_frostbite_failure.md)

## Thèse Atomique
Les grands éditeurs AAA n'improvisent pas leur rendu ni leurs géométries dans du code ad-hoc : ils s'appuient soit sur des moteurs propriétaires spécialisés (IW Engine, Frostbite, Decima, id Tech), soit sur Unreal Engine (35 % de l'industrie selon GDC 2026, contre 28 % Unity, 23 % moteurs propriétaires et 6 % Godot), toujours couplés à une chaîne DCC séparant création d'assets et intégration temps réel : modélisation/retopologie (Maya/3ds Max/ZBrush), texturation PBR standardisée (Substance 3D Painter/Designer, convergence MaterialX), outils procéduraux (Houdini intégré dans Maya), scan photogrammétrique (RealityCapture) et contrôle de versions binaire avec verrouillage de fichiers (Perforce P4 + Unreal Game Sync).

## Nuance Critique
Un moteur propriétaire généralisé de force entre studios aux genres incompatibles devient contre-productif : le cas *Anthem* / *Mass Effect: Andromeda* sous EA Frostbite ([25](../sources/25_bioware_anthem_frostbite_failure.md)) prouve qu'un moteur sans outillage métier adapté (inventaire, dialogue, RPG) ralentit une équipe autant qu'un mauvais prototype.
