# Source 05 — Guerrilla Games (Sony) : Moteur Decima à l'Échelle de Millions d'Assets

- **ID:** `05`
- **Slug:** `guerrilla-decima-scaling-tools`
- **Titre:** Scaling Tools for Millions of Assets for Horizon Forbidden West
- **URL:** https://www.guerrilla-games.com/read/scaling-tools-for-millions-of-assets-for-horizon-forbidden-west
- **Auteur / Organisation:** David Marcelis (Senior Tools Programmer, Guerrilla Games / Sony Interactive Entertainment)
- **Date:** 2 mai 2023
- **Type:** `primary`
- **Crédibilité:** 5/5 | **Récence:** 4/5
- **Biais:** Présentation d'ingénierie first-party Sony/Guerrilla décrivant l'outillage Decima sans détailler les coûts d'exploitation serveur.
- **Date de récupération:** 2026-11-25

## Résumé
Face à des millions de fichiers d'assets sur *Horizon Forbidden West*, Guerrilla Games a refondu la base d'assets et le chargement du moteur Decima : le contenu est streamé depuis un serveur central avec toutes les métadonnées en mémoire, gardant éditeur et outils réactifs sans lecture directe de fichiers locaux.

## Citations Verbatim
> "This talk will explain how we redesigned the asset database and content loading in the Decima engine to scale to millions of files."

> "By streaming all content from a single server and maintaining metadata of all assets in memory we can make sure our editor, game and other tools remain performant and responsive while working with huge numbers of assets."

> "This led to a solution where we can work on the game without needing to read any files."
