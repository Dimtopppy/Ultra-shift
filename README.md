# ULTRA-SHIFT

![ULTRA-SHIFT Banner](docs/media/banner_16x9.jpg)

> **GitHub Game Off 2026 Entry** · Theme: **`SHIFT`**  
> A stylized 4-stage, high-speed perspective-shifting action game built in **Godot 4.7 (WebGL2 / HTML5 & Desktop)** — where **every stage reinvents what pressing `[SHIFT]` means**.

### Gameplay Gallery

| Stage 01 · 2D↔3D Height-Collapse & Katana Reflect | Stage 02 · 1-Hit Monster Possession (Poolrooms & Watcher Eye) |
| :---: | :---: |
| ![Stage 01 Neon Skyline](docs/media/shot_01_s1_parkour.jpg) | ![Stage 02 Liminal Dreamcore](docs/media/shot_03_s2_watcher.jpg) |

| Stage 03 · IRON-SHIFT Exo-Mech & 180° Multi-Gravity | Stage 04 · 2s Boss POV Hijack & Solar Eclipse Deity |
| :---: | :---: |
| ![Stage 03 Orbital Zero-G](docs/media/shot_05_s3_exomech.jpg) | ![Stage 04 Carcosa Eclipse](docs/media/shot_06_s4_boss_hijack.jpg) |

---

## Core Concept — Four Stages, Four Ways to `SHIFT`

Instead of repeating one gimmick across four maps, **`ULTRA-SHIFT`** transforms the **`[SHIFT]`** key in every stage into a distinct perspective, movement, and combat paradigm:

| Stage | Hotkey | Theme & Signature `[SHIFT]` Mechanic |
| :--- | :---: | :--- |
| **01 · NEON SKYLINE** | `[F5]` | **2D Pseudo-Ortho ↔ 3D First-Person Parkour**: Toggle between 3D FP wall-running / slide-hop flow (`20.8+ m/s`) and 2D Orthographic Top-Down **Y-Collapse** that literally erases +8.8m–12.5m vertical cliff heights so you can leap straight onto impossible towers mid-air! Features boost rings, laser hurdles, 90° optical rotor bridges, and canopy occlusion dodge. |
| **02 · LIMINAL DREAMCORE** | `[F6]` | **1-Hit Neural Enemy Possession (*Backrooms × Control × Slitterhead*)**: Your body is sealed inside a bulletproof containment vault — press **`[SHIFT]`** to hop consciousness between **4 playable anomalous entities** (CRT Signal-Head, 6-Legged Spider-Wire Crawler, Levitating Telekinetic Monolith, and Balloon-Weaver Puppet), each with unique skills and custom **first-person monster viewmodels**. One hit kills both host and player! Explore inverted ceiling offices, pull-cord reality warps, crimson anti-gravity wells, and non-Euclidean portals. |
| **03 · ORBITAL ZERO-G** | `[F7]` | **Exo-Mech Morph + Multi-Orientation Gravity (*Mario Galaxy × Gravity Rush*)**: Press **`[SHIFT]`** to deploy the **IRON-SHIFT Exo-Mech** (twin rotary gatlings, charged AOE plasma cannon, 3D cockpit HUD) across a Zero-G orbital station with **5 dynamic gravity platforms** (180° inverted decks, 90° vertical walls, 360° spherical planetoids) swarming with UFOs & Space Aces. |
| **04 · CARCOSA ECLIPSE** | `[F8]` | **Boss POV Hijack (2.0s Window / 5.0s CD)**: Confront **SAROS, Sovereign of the Eclipse** — a 22m 6-armed deity unleashing screen-filling solar cataclysms. Press **`[SHIFT]`** right before impact to hijack the Boss's own perspective for 2 seconds, steer its apocalyptic beams away from your body, and trigger neural backlash damage! |

### Universal Signature Systems
- **VHS Time Rewind (`Hold [R]`)**: Smoothly rewind continuous gameplay timeline — restoring player or possessed-host position, enemy states, shattered glass, projectiles, and Boss phases to cheat death!
- **Full 4-Weapon Arsenal Unlocked from Frame 0 (`[1]`–`[4]` / Scroll / `[TAB]`)**:
  - **`[1]` VORTEX-0 Pulse Katana**: Fast 3-hit directional slash & bullet parry; **Hold LMB** for a **360° Dimension Slash** that reflects nearby bullets & Boss orbs back at enemies.
  - **`[2]` SHIFT-9 Rail Pistol**: Precision sidearm; **Hold LMB** to fire a wide **EMP Shield-Breaker Wave** that shatters riot shields, cracks Golden Aegis, and interrupts Boss beams.
  - **`[3]` VECTOR-X Rapid SMG**: High-mobility full-auto suppression SMG.
  - **`[4]` VALKYRIE-50 Sniper**: Hold RMB in FP for a **4× Tactical Optic** (shield-piercing rail rounds), or fire a controllable **Guided Bullet** in Top-Down view.
- **Pre-Launch Setup & Trilingual Localization**: Choose **English / 日本語 / 中文** and **PERF / HIGH / ULTRA** graphics quality on startup (or anytime via `[ESC]`) with instant live preview and persistent settings.

---

## Controls

| Input | Action |
| :--- | :--- |
| `W A S D` / Arrow Keys | Move |
| `SPACE` | Jump / Double-Jump / Wall-Jump / Hold to EVA Float (Stage 03) or Levitate (Stage 02 Monolith) |
| `CTRL` + `SPACE` | High-Speed Slide / Slide-Hop (builds Parkour Flow Chain) |
| `SHIFT` | **Stage Signature Shift** (S1: 2D↔3D Height-Collapse · S2: Possess Monster · S3: Exo-Mech Morph · S4: 2s Boss POV Hijack) |
| `LMB` | Fire / Slash / Monster Primary Skill (**Hold LMB**: `[1]` 360° Dimension Slash · `[2]` EMP Wave) |
| `E` or `RMB` | Kinetic Dash / Monster Special Skill (`[4]` Sniper RMB: 4× Optic / Guided Bullet · Mech Hold RMB: AOE Plasma Cannon) |
| `Q` | FP: **Hold for Bullet-Time + Threat Scanner** · TD: **360° EMP Nova** · S2 Final Host: **Overload Finisher** |
| `Hold R` | **VHS Time Rewind** (also works inside Stage 02 possessed hosts!) |
| `1`–`4` / Scroll / `TAB` | Switch Weapons (all 4 unlocked immediately) |
| `ESC` or `P` | Pause & Settings (Language, Graphics Quality, Mouse Sensitivity, BGM, Stage Select) |
| `F5`–`F8` / `BACKSPACE` | Quick-Jump Stages 01–04 / Restart Current Stage |

---

## Playing & Submitting the Web (HTML5) Build

### Upload to itch.io (GitHub Game Off 2026)
1. Upload `export/ULTRA_SHIFT_GameOff2026_Web.zip` (root entry file: `index.html`, single-threaded WebGL2 — **no `SharedArrayBuffer` / COOP-COEP headers required!**).
2. Set **Kind of project** → **`HTML`**, check **"This file will be played in the browser"**, set viewport to **`1280 × 720`**, and enable the **Fullscreen button**.

### Local Web Preview
```bash
cd export/web
python -m http.server 8060
# Open http://127.0.0.1:8060 in Chrome / Edge / Firefox
```

### Rebuild from Source (Godot 4.7.2+)
```bash
# Regenerate procedural Blockbench .glb models (optional)
python tools/build_all_assets.py

# Run automated 4-stage physics & mechanic regression suite
godot --path . --rendering-driver opengl3 -- --test-pads

# Export HTML5 WebGL2 release build
godot --headless --export-release "Web" export/web/index.html
```

---

## Credits, License & Disclosure
- **Engine**: Godot Engine 4.7.2 (MIT License)
- **Audio & Shaders**: 5-track per-stage procedural stereo OST (`assets/audio/bgm_*.ogg` generated via `tools/build_ost.py`), 30+ procedural Web-safe WAV combat SFX (`scripts/sound_bank.gd`), & custom GLSL sky/cel/post-processing shaders
- **Fonts**: Chakra Petch, JetBrains Mono, and Noto Sans SC Subset (SIL Open Font License 1.1 — see `assets/fonts/OFL_NOTICE.txt`)
- **AI Disclosure**: AI assistance was used during prototyping, GDScript iteration, procedural asset generation scripts, and EN/JA/ZH localization drafting.
- **License**: MIT License (see `LICENSE`)
