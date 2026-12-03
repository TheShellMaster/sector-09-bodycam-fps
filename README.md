# SECTOR 09 // BODYCAM

![Godot 4.4](https://img.shields.io/badge/Godot-4.4_Compatibility-478cbf?logo=godotengine&logoColor=white)
![Linux x86_64](https://img.shields.io/badge/Linux-x86__64_OpenGL-FCC624?logo=linux&logoColor=black)
![License MIT](https://img.shields.io/badge/License-MIT-green)

![SECTOR 09 // BODYCAM — verrouillage de cible et coéquipier allié](docs/screenshot.png)

FPS tactique en vue **Bodycam**, développé avec **Godot 4.4** (rendu *GL Compatibility* / OpenGL, optimisé pour les GPU modestes comme l'Intel HD 4000) pour **Linux**, et distribué en **binaire autonome installable sans Godot**. Il se joue entièrement au clavier, avec verrouillage automatique de cible, une escouade alliée, des grenades et 3 opérations.

> **English:** *SECTOR 09 // BODYCAM* is a free and open-source tactical first-person shooter (FPS) with a bodycam camera, made with the Godot 4 engine in GDScript for Linux. Features: 3 missions, allied and enemy soldier AI, ballistics, frag grenades, explosive barrels, dynamic weather and a standalone Linux build. MIT licensed.

> **Téléchargement direct Linux (sans Godot requis)** : rendez-vous dans l'onglet [**Releases**](https://github.com/TheShellMaster/sector-09-bodycam-fps/releases/latest) et téléchargez `Sector09-Bodycam-Linux-x86_64.tar.gz`.

## Fonctionnalités

### 1. Rendu & Atmosphère
- **Rendu GL Compatibility (OpenGL)** pensé pour tenir 50-60 FPS sur GPU intégré, avec 3 préréglages graphiques (*Performance*, *Équilibré*, *Haut : ombres + bloom*) détectés automatiquement au démarrage.
- **Textures PBR photoscannées** Poly Haven (asphalte, béton, brique, métal, bois) et props scannés (barils, caisses, munitions, barrières).
- **Shader post-traitement Bodycam (`shaders/bodycam_post.gdshader`)** : distorsion grand-angle, aberration chromatique, grain, vignette de blessure et **vision nocturne IR (`N`)**.
- **4 ambiances météo** (`T`) : jour dégagé, crépuscule, orage, nuit brumeuse, avec tonemapping ACES et brouillard.

### 2. Armes & Combat
- **M4A1** (auto / semi, `X`) et **pistolet M9** (`1` / `2` ou molette), modèles riggés avec animations de tir et de rechargement.
- **Grenades frag M67** (`G`) avec onde de choc, et **barils de carburant explosifs**.
- Balistique avec projectiles physiques, impacts par matériau et **éjection de douilles** (`RigidBody3D`).
- **Visée automatique** : verrouillage de cible (`Tab`) avec anneau de santé de la cible, zoom optique ×2 (`V` / clic droit).

### 3. IA & Missions
- **Soldats IA riggés** (animations Mixamo : attente, course, tir, réaction aux impacts, mort), ennemis et **coéquipier allié** qui combat à vos côtés.
- HUD tactique : minimap radar, marqueur d'objectif 3D, indicateur de direction des tirs reçus, barres de santé et de rechargement.
- **3 opérations** :
  1. **OP. 01 // DUSTFALL — Avenue en ruine** : 1 allié, 4 hostiles.
  2. **OP. 02 // BLACKHAWK — Zone de crash** : place avec hélicoptère abattu, 1 allié, 5 hostiles.
  3. **OP. 03 // CITADELLE — Assaut du QG** : base militaire fortifiée, dépôts de carburant, 1 allié, 5 hostiles.

## Commandes (AZERTY & QWERTY)

| Touche | Action |
| :--- | :--- |
| `Z` / `S` ou `↑` / `↓` | Avancer / Reculer |
| `Q` / `D` ou `←` / `→` | Tourner (esquive latérale si cible verrouillée) |
| `A` / `E` | Pas chassés gauche / droite |
| `F`, `Entrée` ou `Clic Gauche` | Tirer (visée automatique) |
| `Tab` | Verrouiller / changer de cible |
| `V` ou `Clic Droit` | Zoom optique ×2 |
| `G` | Lancer une grenade |
| `1` / `2` ou molette | M4A1 / M9 |
| `R` / `X` / `B` | Recharger / Semi-Auto / Vérifier le chargeur |
| `L` | Lampe tactique |
| `E` | Interagir (objectif, munitions) |
| `Shift` / `Ctrl` ou `C` / `Espace` | Sprint / Accroupir / Sauter |
| `N` / `T` / `H` | Vision nocturne / Météo / Aide à l'écran |
| `ESC` | Menu pause, sélection des opérations et réglages |

## Lancer ou Partager le Jeu (Linux sans Godot)

- **Version autonome prête à partager (sans Godot)** :
  - Dossier : `dist/Sector09-Linux/`
  - Archive partageable : `dist/Sector09-Bodycam-Linux-x86_64.tar.gz`
  - Lancer directement : `./dist/Sector09-Linux/Sector09.x86_64`
  - Installer dans le système (menu d'applications + commande `sector09`) : `./dist/Sector09-Linux/install.sh`
- **Reconstruire l'archive Linux après modifications** : `./build_linux_release.sh`
- **Lancer depuis les sources avec Godot 4.4** : `./play.sh`
- **Test automatisé de bout en bout (3 niveaux)** : `godot --path . scenes/main.tscn --playtest` (doit afficher `PLAYTEST_ALL_PASSED=TRUE`)

## Licence & Auteur

Créé par **DJAKOUA KWANKAM BRAYAN STEVE** ([@TheShellMaster](https://github.com/TheShellMaster)).

Code source sous **licence MIT** ([`LICENSE`](LICENSE)) : vous pouvez utiliser, modifier et redistribuer le projet, à condition de conserver la mention de copyright de l'auteur. Les assets tiers (Poly Haven CC0, Summer Engine MIT…) gardent leur propre licence : voir [`CREDITS.md`](CREDITS.md).
