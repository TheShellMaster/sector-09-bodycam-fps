# Finding F3 — Vrais Leviers de Qualité Visuelle & Performance GPU (Contre le Bricolage)

- **Hypothèse associée:** H3 (Confirmée)
- **Statut de triangulation:** **TRIANGULÉ** (3 types distincts : `primary`, `industry`, `financial`)
- **Sources:**
  - `primary` : [01 Activision Research](../sources/01_activision_iw_geometry_pipeline.md), [02 Epic Nanite](../sources/02_epic_ue5_nanite_docs.md), [03 Epic Lumen](../sources/03_epic_ue5_lumen_docs.md), [07 EA DICE](../sources/07_dice_battlefront_photogrammetry_pipeline.md), [08 Ubisoft Montréal](../sources/08_ubisoft_for_honor_modular_kits.md), [12 Adobe Substance 3D](../sources/12_adobe_substance3d_materialx_gdc.md), [13 Ubisoft La Forge](../sources/13_ubisoft_learned_motion_matching.md)
  - `industry` : [06 id Tech 7](../sources/06_idtech7_doom_eternal_renderdoc.md), [09 Naughty Dog](../sources/09_naughty_dog_tlou_trim_pipeline.md), [14 Microsoft Wwise Audio](../sources/14_microsoft_killer_instinct_wwise_audio.md)
  - `financial` : [21 Insomniac Spider-Man 2](../sources/21_sony_insomniac_spiderman2_budget.md)

## Thèse Atomique
L'aspect « fini AAA » ne provient ni de primitives générées dans le code ni d'un nombre brut de polygones démesuré, mais de cinq disciplines combinées :
1. **Modularité & Densité de Texels Calibrée** : pièces en multiples de 2 (2m/4m/8m), pivots normés `(0,0,0)` en cm, densité homogène (`512px/m` ou `1024px/2m`) ([08](../sources/08_ubisoft_for_honor_modular_kits.md)).
2. **Trim Sheets & Détails Superposés** : réutilisation de trims à biseaux bakés (Naughty Dog) et jeux d'UV séparés pour masques Substance + normal maps détaillées répétables (DICE) afin de préserver le budget VRAM ([07](../sources/07_dice_battlefront_photogrammetry_pipeline.md), [09](../sources/09_naughty_dog_tlou_trim_pipeline.md)).
3. **Photogrammétrie Calibrée** : scans terrain nettoyés (balance des blancs, dé-éclairage/ombres AO retirées) pour obtenir un PBR cohérent ([07](../sources/07_dice_battlefront_photogrammetry_pipeline.md)).
4. **Éclairage & Rendu Discipliné** : atlas d'ombres statiques en cache, Forward+/Visibility Buffer, VRS ou GI dynamique Lumen/lightmaps cohérents — jamais d'objets non ombrés ni d'effets coûteux non profilés ([01](../sources/01_activision_iw_geometry_pipeline.md), [03](../sources/03_epic_ue5_lumen_docs.md), [06](../sources/06_idtech7_doom_eternal_renderdoc.md)).
5. **Animation Squelettique / Motion Matching & Audio Spatial Mixé** : bases mocap/neuronales continues ([13](../sources/13_ubisoft_learned_motion_matching.md)), cinématiques dédiées (>40 M$ pour 314 min sur *Spider-Man 2* [21](../sources/21_sony_insomniac_spiderman2_budget.md)), et audio mixé sous Wwise avec priorisation HDR et occlusion ([14](../sources/14_microsoft_killer_instinct_wwise_audio.md)).
