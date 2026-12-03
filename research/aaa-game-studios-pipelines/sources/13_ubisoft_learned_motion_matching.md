# Source 13 — Ubisoft La Forge : Learned Motion Matching & Animation Neuronale

- **ID:** `13`
- **Slug:** `ubisoft-learned-motion-matching`
- **Titre:** Introducing Learned Motion Matching
- **URL:** https://www.ubisoft.com/en-us/studio/laforge/news/6xXL85Q3bF2vEj76xmnmIu/introducing-learned-motion-matching
- **Auteur / Organisation:** Ubisoft La Forge
- **Date:** 30 juillet 2020
- **Type:** `primary`
- **Crédibilité:** 5/5 | **Récence:** 4/5
- **Biais:** Publication R&D d'Ubisoft présentant son propre système neuronal d'animation basé sur ses travaux académiques SIGGRAPH.
- **Date de récupération:** 2026-11-25

## Résumé
Le Motion Matching remplace les graphes manuels de transitions entre animations par une requête continue de trajectoires et poses dans de vastes bases de capture de mouvement (centaines de Mo à plusieurs Go). Le système neuronal *Learned Motion Matching* d'Ubisoft compresse un contrôleur complet de 590 Mo à 8,5 Mo en quantification 16 bits (facteur 70x) sans perte visuelle.

## Citations Verbatim
> "Compared to other methods, it doesn’t require very much manual work once you have a basic set-up: there is no need to structure clips in graphs, to carefully cut or synchronize them, or to explicitly create new transitions between states."

> "Before you know it, you will have many hundreds of megabytes, perhaps gigabytes, of data going into the system. And, let us emphasize one particularly important point about Motion Matching: it does not combine data for you."

> "In the end, all we need to store is around 17 MB of neural network weights. We even found that network weights could be compressed further by a factor of two without any visual impact on the result by quantizing to 16-bit integers. If we include that, we can achieve a 70 times improvement in memory usage – compressing the whole 590 MB controller into 8.5 MB of memory!"
