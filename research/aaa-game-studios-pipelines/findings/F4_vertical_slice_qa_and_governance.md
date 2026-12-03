# Finding F4 — Gouvernance par Jalons (*Vertical Slice*), QA Automatisée & Certification

- **Hypothèse associée:** H2 & H4 (Confirmées)
- **Statut de triangulation:** **TRIANGULÉ** (4 types distincts : `primary`, `industry`, `financial`, `discussion`)
- **Sources:**
  - `primary` : [07 EA DICE](../sources/07_dice_battlefront_photogrammetry_pipeline.md), [17 Epic UE Automation QA](../sources/17_epic_ue_automation_qa.md)
  - `industry` : [15 Mimimi Postmortem](../sources/15_mimimi_vertical_slice_alpha_postmortem.md), [16 Certification TRC/XR/Lotcheck](../sources/16_console_certification_trc_xr_lotcheck.md), [18 GDC 2026 QA Layoffs](../sources/18_gdc_2026_layoffs_qa_aaa.md)
  - `financial` : [21 Insomniac Spider-Man 2](../sources/21_sony_insomniac_spiderman2_budget.md)
  - `discussion` : [25 BioWare Anthem](../sources/25_bioware_anthem_frostbite_failure.md), [26 Ubisoft Skull & Bones](../sources/26_ubisoft_skull_and_bones_bloat.md)

## Thèse Atomique
Les studios structurés séparent strictement **Pré-production / Whiteboxing**, **Vertical Slice** (niveau complet au standard visuel et gameplay final servant de référence et de calcul réel des coûts — ex. Mission 5 chez Mimimi [15](../sources/15_mimimi_vertical_slice_alpha_postmortem.md)), **Production en phases** (whitebox -> géométrie propre + maillages techniques LOD/collision/lightmap -> polissage art chez DICE [07](../sources/07_dice_battlefront_photogrammetry_pipeline.md)), **Alpha/Beta**, **QA automatisée** (tests Smoke <= 1s, Stress cartes/Blueprints, comparaison de screenshots [17](../sources/17_epic_ue_automation_qa.md)) et **Certification constructeurs** (TRC/XR/Lotcheck intégrés dès le début [16](../sources/16_console_certification_trc_xr_lotcheck.md)). Quand la pré-production échoue à verrouiller le *Vertical Slice* et le cap créatif (*Anthem* : 5+ ans d'errance avant 18 mois de production ; *Skull and Bones* : 6–10 ans de pivots), le budget explose (>200 M$) sans sauver la qualité finale ([25](../sources/25_bioware_anthem_frostbite_failure.md), [26](../sources/26_ubisoft_skull_and_bones_bloat.md)).
