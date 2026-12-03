#!/usr/bin/env python3
"""
Resilient, lightweight downloader for REAL CC0 & MIT 3D assets (zero bloat):
- Poly Haven CC0: 360° HDRIs, 1K Photogrammetry PBR Textures, and 3D Scanned glTF Props
- SummerEngine MIT: Rigged Soldier + Mixamo Animations, FP Arms + Rifle + Animations, Real Rifle Audio
- TheDahoom MIT: Real M9 Pistol Gunshot
Uses per-file retries with curl -C - so slow/flaky networks never fail.
"""

import concurrent.futures
import json
import os
import subprocess
import urllib.parse
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REAL_DIR = os.path.join(ROOT, "assets", "real")
HDRI_DIR = os.path.join(REAL_DIR, "hdri")
TEX_DIR = os.path.join(REAL_DIR, "textures")
PROPS_DIR = os.path.join(REAL_DIR, "props")
FPS_DIR = os.path.join(REAL_DIR, "fps_combat")
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")

for d in (HDRI_DIR, TEX_DIR, PROPS_DIR, FPS_DIR, AUDIO_DIR):
    os.makedirs(d, exist_ok=True)


def fetch_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": "Sector09Builder/2.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return json.loads(r.read().decode())


def download(url: str, dest: str) -> bool:
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    # Check remote size via HEAD so partial downloads are cleanly resumed
    remote_len = -1
    try:
        req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "Sector09Builder/2.0"})
        with urllib.request.urlopen(req, timeout=10) as r:
            cl = r.headers.get("Content-Length")
            if cl:
                remote_len = int(cl)
    except Exception:
        pass
    if os.path.exists(dest):
        cur = os.path.getsize(dest)
        if remote_len > 0 and cur >= remote_len:
            return True
        if remote_len <= 0 and cur > 512:
            return True
    cmd = [
        "curl", "-fsSL", "--retry", "4", "--retry-delay", "2",
        "--connect-timeout", "12", "--speed-limit", "1500", "--speed-time", "15",
        "-C", "-", "-o", dest, url
    ]
    res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if res.returncode == 0 and os.path.exists(dest) and os.path.getsize(dest) > 100:
        print(f"  [OK] {os.path.relpath(dest, ROOT)} ({os.path.getsize(dest)//1024} KB)", flush=True)
        return True
    print(f"  [FAIL] {os.path.basename(dest)}: {res.stderr.decode(errors='ignore').strip()[:120]}", flush=True)
    return False


def build_download_jobs() -> list:
    jobs = []

    # 1. SummerEngine MIT FPS Combat Assets (ONLY what we need — no bloat!)
    se_base = "https://raw.githubusercontent.com/SummerEngine/template-3d-fps-simple-animated-npc/main/"
    se_files = [
        "LICENSE",
        "scripts/enemy_npc.gd",
        "scripts/weapon_loadout.gd",
        "assets/fps_combat/audio/rifle_shooting_segments.wav",
        # First-person arms + Rifle animations
        "assets/fps_combat/weapons/first_person/arms/FP_Arms.fbx",
        "assets/fps_combat/weapons/first_person/arms/FPS_Arms_Albedo.png",
        "assets/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_BasePose.fbx",
        "assets/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Draw.fbx",
        "assets/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Fire.fbx",
        "assets/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Reload.fbx",
        "assets/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Run.fbx",
        "assets/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Walk.fbx",
        # First-person Rifle mesh + detailed texture + animations
        "assets/fps_combat/weapons/first_person/rifle_01/Rifle_01.fbx",
        "assets/fps_combat/weapons/first_person/rifle_01/Textures/Rifle_Albedo_Detailed.png",
        "assets/fps_combat/weapons/first_person/rifle_01/animations/Rifle_01_BasePose.fbx",
        "assets/fps_combat/weapons/first_person/rifle_01/animations/Rifle_01_Fire.fbx",
        "assets/fps_combat/weapons/first_person/rifle_01/animations/Rifle_01_Reload.fbx",
        # Rigged Soldier NPC + PBR textures + 5 real Mixamo animations
        "assets/fps_combat/enemy/soldier_npc/NPC_soldier.fbx",
        "assets/fps_combat/enemy/soldier_npc/textures/British_Soldier2_Packed0_Diffuse.png",
        "assets/fps_combat/enemy/soldier_npc/textures/British_Soldier2_Packed0_Normal.png",
        "assets/fps_combat/enemy/soldier_npc/textures/British_Soldier2_Packed1_Diffuse.png",
        "assets/fps_combat/enemy/soldier_npc/textures/British_Soldier2_Packed1_Normal.png",
        "assets/fps_combat/enemy/ranged_soldier_animations/rifle aiming idle.fbx",
        "assets/fps_combat/enemy/ranged_soldier_animations/rifle run.fbx",
        "assets/fps_combat/enemy/ranged_soldier_animations/firing rifle.fbx",
        "assets/fps_combat/enemy/ranged_soldier_animations/hit reaction.fbx",
        "assets/fps_combat/enemy/ranged_soldier_animations/Dying.fbx",
    ]
    for rel in se_files:
        url = se_base + urllib.parse.quote(rel)
        if rel.startswith("assets/fps_combat/"):
            sub = rel[len("assets/fps_combat/"):]
            dest = os.path.join(FPS_DIR, sub)
        elif rel == "LICENSE":
            dest = os.path.join(FPS_DIR, "LICENSE_SUMMER_MIT.txt")
        else:
            dest = os.path.join("/tmp/summer_ref", rel)
        jobs.append((url, dest))

    # Real M9 Pistol shot (MIT)
    jobs.append((
        "https://raw.githubusercontent.com/TheDahoom/FPS-Multiplayer-Template/main/audio/645317__darkshroom__m9_noisegate-1780.ogg",
        os.path.join(AUDIO_DIR, "real_pistol_shot.ogg"),
    ))

    # 2. Poly Haven CC0 360° HDRIs (1K)
    for hid in ("dresden_station_night", "aarfontein_dusk"):
        try:
            d = fetch_json(f"https://api.polyhaven.com/files/{hid}")
            jobs.append((d["hdri"]["1k"]["hdr"]["url"], os.path.join(HDRI_DIR, f"{hid}.hdr")))
        except Exception as e:
            print(f"[WARN] HDRI {hid}: {e}")

    # 3. Poly Haven CC0 Real Photogrammetry PBR Textures (1K JPG — crisp & fast!)
    for aid, name in [
        ("asphalt_02", "asphalt"),
        ("concrete_wall_008", "concrete"),
        ("red_brick", "brick"),
        ("corrugated_iron_02", "metal"),
        ("concrete_floor_02", "floor"),
        ("wood_planks_dirt", "wood"),
    ]:
        try:
            d = fetch_json(f"https://api.polyhaven.com/files/{aid}")
            if "Diffuse" in d and "1k" in d["Diffuse"]:
                fmt = "jpg" if "jpg" in d["Diffuse"]["1k"] else list(d["Diffuse"]["1k"].keys())[0]
                jobs.append((d["Diffuse"]["1k"][fmt]["url"], os.path.join(TEX_DIR, f"{name}_albedo.{fmt}")))
            for nk in ("nor_gl", "Bump"):
                if nk in d and "1k" in d[nk]:
                    fmt = "jpg" if "jpg" in d[nk]["1k"] else "png"
                    if fmt in d[nk]["1k"]:
                        jobs.append((d[nk]["1k"][fmt]["url"], os.path.join(TEX_DIR, f"{name}_normal.{fmt}")))
                        break
            for rk in ("Rough", "arm"):
                if rk in d and "1k" in d[rk]:
                    fmt = "jpg" if "jpg" in d[rk]["1k"] else "png"
                    if fmt in d[rk]["1k"]:
                        jobs.append((d[rk]["1k"][fmt]["url"], os.path.join(TEX_DIR, f"{name}_{rk.lower()}.{fmt}")))
                        break
        except Exception as e:
            print(f"[WARN] PBR {aid}: {e}")

    # 4. Poly Haven CC0 3D Scanned Photogrammetry glTF Props (focused high-impact props)
    for prop in ("concrete_road_barrier_02", "barrel_03", "wooden_crate_01", "ammo_box"):
        try:
            d = fetch_json(f"https://api.polyhaven.com/files/{prop}")
            if "gltf" in d and "1k" in d["gltf"]:
                entry = d["gltf"]["1k"]["gltf"]
                pdir = os.path.join(PROPS_DIR, prop)
                jobs.append((entry["url"], os.path.join(pdir, f"{prop}.gltf")))
                for rel_p, info in entry.get("include", {}).items():
                    jobs.append((info["url"], os.path.join(pdir, rel_p)))
        except Exception as e:
            print(f"[WARN] Prop {prop}: {e}")

    return jobs


def main():
    print("Building download manifest...", flush=True)
    jobs = build_download_jobs()
    print(f"Downloading {len(jobs)} real CC0/MIT assets in parallel (4 workers)...", flush=True)
    ok = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
        futs = [ex.submit(download, u, d) for u, d in jobs]
        for f in concurrent.futures.as_completed(futs):
            if f.result():
                ok += 1
    print(f"DONE: {ok}/{len(jobs)} real assets downloaded!", flush=True)


if __name__ == "__main__":
    main()
