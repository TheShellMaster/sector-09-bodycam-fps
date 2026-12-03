# Source 17 — Epic Games : Système d'Automatisation QA & Comparaison Visuelle

- **ID:** `17`
- **Slug:** `epic-ue-automation-qa`
- **Titre:** Automation System Overview | Unreal Engine 4.27 Documentation
- **URL:** https://dev.epicgames.com/documentation/en-us/unreal-engine/automation-system-overview?application_version=4.27
- **Auteur / Organisation:** Epic Games
- **Date:** Documentation Unreal Engine 4.27 (architecture de référence)
- **Type:** `primary`
- **Crédibilité:** 5/5 | **Récence:** 3.5/5
- **Biais:** Documentation officielle Epic Games décrivant l'architecture de tests automatisés intégrée au moteur.
- **Date de récupération:** 2026-11-25

## Résumé
L'automatisation QA industrielle structure 5 niveaux de tests sans état : Unit, Feature, Smoke (<= 1 seconde au démarrage), Content Stress (chargement de toutes les cartes et compilation de tous les Blueprints) et Screenshot Comparison (détection automatique de régressions de rendu entre builds).

## Citations Verbatim
> "The Automation System is built on top of the Functional Testing Framework, which is designed to do gameplay level testing, which works by performing one or more automated tests."

> "All Smoke tests are intended to complete within 1 second. Only mark Unit Tests or fast Feature Tests as Smoke Tests."

> "This enables your QA testing to quickly compare screenshots to identify potential rendering issues between versions or builds."
