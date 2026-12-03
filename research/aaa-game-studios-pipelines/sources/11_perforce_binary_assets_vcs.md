# Source 11 — Perforce P4 : Gestion de Versions Industrielle pour Assets Binaires 3D

- **ID:** `11`
- **Slug:** `perforce-binary-assets-vcs`
- **Titre:** Unity Version Control (Plastic SCM) vs. Perforce P4
- **URL:** https://www.perforce.com/blog/p4/plastic-scm-vs-perforce
- **Auteur / Organisation:** Brent Schiestl (Perforce Software), citant Ihar Heneralau (CEO, ICVR)
- **Date:** 18 mai 2023 (màj 9 novembre 2026)
- **Type:** `industry`
- **Crédibilité:** 3/5 | **Récence:** 5/5
- **Biais:** Article comparatif édité par Perforce Software (biais commercial en faveur de P4 / P4 Sync face à Git et Plastic SCM) ; les contraintes techniques binaires décrites sont factuelles.
- **Date de récupération:** 2026-11-25

## Résumé
Contrairement à Git conçu pour le texte (qui sature sur les lourds fichiers binaires 3D/textures/audio et oblige à bricoler avec Git LFS), les studios AAA utilisent Perforce P4 pour le verrouillage exclusif des fichiers binaires, l'intégration directe dans Maya/3ds Max/Photoshop via P4 Sync et la distribution de builds moteur compilés aux artistes via Unreal Game Sync.

## Citations Verbatim
> "Where Git starts to fall over is working with large assets (i.e., 2D/3D images, videos, and audio files). Git users experiencing scale issues usually attempt multiple strategies, such as breaking assets into multiple repositories or enabling Git Large File Storage (LFS) ."

> "In working with Unreal Engine , Perforce was the obvious choice for us over other solutions like Plastic SCM. We rely heavily on Perforce's file locking ability for team collaboration with binary files , integration with our Jetbrains Rider CI/CD pipeline, and use with Unreal Game Sync to make compiled custom engine builds available to all team members, especially artists and other less technical roles.”"

> "P4 Sync — a desktop client for P4 — was created just for non-coders. Designers and artists can use their preferred tools and simply drag and drop files to quickly version any type of asset."
