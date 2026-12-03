# Source 14 — Microsoft Studios Audio : Wwise, Mixage Multi-Bus & Audio Spatial (*Killer Instinct*)

- **ID:** `14`
- **Slug:** `microsoft-killer-instinct-wwise-audio`
- **Titre:** Postmortem: Greater accessibility through audio in *Killer Instinct*
- **URL:** https://www.gamedeveloper.com/audio/postmortem-greater-accessibility-through-audio-in-i-killer-instinct-i-
- **Auteur / Organisation:** Zachary Quarles (Audio Director, Microsoft Studios) / Game Developer
- **Date:** 25 septembre 2017
- **Type:** `industry`
- **Crédibilité:** 5/5 | **Récence:** 3/5
- **Biais:** Retour d'expérience de praticien Microsoft Studios centré sur Audiokinetic Wwise et les API spatiales Microsoft (Windows Sonic / Triton).
- **Date de récupération:** 2026-11-25

## Résumé
Un titre à forte exigence sonore sous Wwise mobilise environ 1 000 bruitages sur mesure par personnage, une musique dynamique synchronisée au tempo/états et ~112 bus/sous-bus de mixage (ou le système prioritaire HDR Audio de Wwise) couplés au rendu spatial et à l'occlusion acoustique géométrique.

## Citations Verbatim
> "Each character averages around 1,000 bespoke sound effects. In addition to character audio, there are tons of HUD audio cues that reinforce what is happening during a match."

> "I believe we counted that Killer Instinct has somewhere around 112 busses/sub-busses."

> "Leveraging Wwise’s HDR audio system would have vastly simplified our incredibly complex bus structure. At a basic level, HDR audio is a sliding scale of audio priority. When something loud occurs in the mix, the sliding scale will move to that decibel level and push anything under that scale into silence"
