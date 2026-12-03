# Plan d'Investigation — Grandes Entreprises d'Édition de Jeux Vidéo & Pipelines Industriels (Anti-Bricolage)

- **Slug**: `aaa-game-studios-pipelines`
- **Date**: 2026-11-25
- **Mode**: Rigorous (Phases 1–7)
- **Genre**: `landscape` + `decision` (`2026-11-25_landscape.md`)

---

## Phase 1 — Reframing & Hypothèses Falsifiables

### Question Reformulée
Comment les grandes entreprises d'édition et studios AAA (Activision/Infinity Ward, EA/DICE/Respawn, Rockstar/Take-Two, Ubisoft, Valve, id Software, Epic Games, Sony/Naughty Dog, Nintendo) structurent-ils leurs pipelines de production industrielle (moteurs, DCC, photogrammétrie, kits modulaires, animation/mocap, éclairage/rendu, audio, QA/Vertical Slice, organisation) — qu'est-ce qui sépare objectivement la production industrielle du « bricolage », et quelles pratiques sont réellement transposables à des équipes réduites ?

### Décision Sous-Jacente
Établir un référentiel industriel fondé sur des preuves vérifiables permettant de comprendre les véritables standards techniques et organisationnels des éditeurs AAA, d'identifier précisément pourquoi les prototypes amateurs donnent une impression de « bricolage », et d'extraire les piliers réalistes applicables sans l'effectif ni le budget d'un éditeur coté en bourse.

### 4 Hypothèses Falsifiables
- **H1 (Standardisation Moteurs & Toolchains)** : Les éditeurs AAA majeurs ne produisent pas avec des scripts ad-hoc et des primitives géométriques ; leurs franchises phares reposent sur des moteurs propriétaires ou commerciaux standardisés (IW Engine, Frostbite, RAGE, Anvil/Snowdrop, id Tech, Source 2, Unreal Engine 5, Decima) couplés à des chaînes DCC industrielles (Maya/Blender/3ds Max, ZBrush, Substance 3D, Houdini, Perforce).
- **H2 (Prépondérance de la Production d'Assets & Co-Développement)** : Dans les budgets et effectifs AAA modernes, la production de contenu (art 3D, photogrammétrie, mocap, kits modulaires, audio, level art) pèse largement plus que le code gameplay pur et s'appuie sur la sous-traitance / co-développement mondialisé et des jalons de validation stricts (*Vertical Slice*).
- **H3 (Vrais Leviers de Qualité Visuelle & Performance)** : La qualité visuelle perçue des jeux AAA repose avant tout sur la direction artistique, le PBR calibré, l'éclairage (baking/GI/ombres), la photogrammétrie/trim sheets et l'animation squelettique/mocap — et non sur le nombre brut de polygones, ce qui permet d'atteindre 60–120 FPS stables.
- **H4 (Transposabilité & Limites)** : L'adoption de 5 piliers industriels précis (kits modulaires & trim sheets en DCC, bibliothèques PBR/scans réels, machines à états d'animation + sockets osseux, budget de rendu/éclairage + profilage GPU réel, et jalon Vertical Slice / QA automatisé) réduit l'essentiel de l'effet « bricolage » pour une petite équipe — mais se heurte à des limites structurelles (mocap, volume de contenu, coûts exponentiels) et à des contre-exemples indés/AA majeurs.

---

## Phase 2 — Genre & Blocs du Rapport

1. **Synthèse exécutive & Verdicts H1–H4**
2. **Cartographie des grands éditeurs & studios AAA** (matrice structurée : moteur, DCC, rendu/lighting, audio, co-dev/effectifs, budgets)
3. **Anatomie d'un pipeline industriel AAA** (Pré-prod/*Vertical Slice*, Chaîne 3D & Environnement, Animation & Mocap, Éclairage/Shaders/Profilage GPU, Audio Wwise/FMOD & QA/Certification)
4. **Comparatif Diagnostic : Bricolage vs. Standard Industriel**
5. **Architecture Transposable en 5 Piliers pour Petites Équipes**
6. **Passe Adversariale & Contre-Arguments Steel-Manned** (4 questions d'auto-critique + échecs AAA + contre-exemples AA/indés)
7. **Index des Findings & Registre des Sources**

---

## Phase 3 & 3.5 — Stratégie de Sourcing, Canaux & Critères d'Arrêt

### Capacités Disponibles (Audit Environnement)
- `search_web` (recherche web intégrée)
- `curl` + `python3` (extraction HTML directe vers texte/citations exactes)
- 5 subagents `gemini-scout` en parallèle (`Model: "flash"`)

### Carte des Canaux par Type de Source
- **`primary`** : Documentation ingénierie officielle, conférences GDC/SIGGRAPH, blogs R&D éditeurs (Activision Research, Epic Games/UE5, EA SEED/Frostbite, Valve, id Software, Ubisoft La Forge, Audiokinetic Wwise).
- **`industry`** : Médias techniques spécialisés et postmortems (80.lv, Game Developer / Gamasutra, Digital Foundry, GDC State of the Game Industry, Polycount).
- **`financial`** : Dépôts réglementaires SEC 10-K, rapports d'autorités de la concurrence (UK CMA Microsoft/Activision), rapports annuels Take-Two / EA / Ubisoft / Nintendo / Sony, documents fuites/procès vérifiés (FTC v. Microsoft / Insomniac Sony), études de marché (Newzoo).
- **`academic`** : Articles SIGGRAPH / I3D / publications académiques sur le rendu temps réel, la photogrammétrie et le Motion Matching.
- **`discussion`** : Enquêtes journalistiques d'investigation (Bloomberg/Jason Schreier, Kotaku, Ars Technica) et retours d'expérience documentés sur les crises AAA et réussites AA/indés.

### Requêtes Adverses (Opposition Queries)
- `"AAA game development unsustainable budget" OR "Frostbite engine problems Bioware"`
- `"AAA studio pipeline failure postmortem" OR "2024 2025 game industry layoffs budget"`
- `"small team indie game beats AAA photorealism OR gameplay" OR "Clair Obscur Helldivers Ready or Not team size"`

### Registre des Risques
- **R1 — Marketing éditeur vs réalité** : Les blogs R&D sur-représentent les succès techniques et masquent la dette technique -> atténuation via sources financières (CMA/10-K) et enquêtes journalistiques (Schreier/Bloomberg).
- **R2 — Chiffres de budgets datés** : Confondre coûts de 2015 et coûts 2023–2026 -> exiger dates et titres récents (*Spider-Man 2*, *Call of Duty*, *GTA VI* / *RDR2*, *Cyberpunk 2077*).
- **R3 — Paywalls / blocages anti-bot** : Certains articles (Bloomberg, GDC Vault) peuvent bloquer `curl` -> vérifier les sources ouvertes complètes (UK CMA, SEC, Epic Docs, 80.lv, Game Developer, Activision Research, Audiokinetic, Ubisoft) sans jamais fabriquer de citation.

### Critères d'Arrêt
- Minimum **18 sources vérifiées** réparties sur **≥ 4 types distincts** (`primary`, `industry`, `financial`, `academic`/`discussion`).
- Chaque thèse majeure (`F1`–`F5`) triangulée par **≥ 3 sources indépendantes de types différents**.
- 100% des liens et citations vérifiés par script Python en Phase 6.5.
