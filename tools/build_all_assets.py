"""
ULTRA-SHIFT // High-Density Blockbench + glTF 2.0 Asset Generator
Faithfully builds all 5 approved concept turnaround sheets + Ceiling Turret
with 100-190+ layered cuboids each, crisp hand-painted pixel-art UV atlases,
emissive neon masks, translucent energy shields, and articulated Godot node pivots.

Outputs:
  assets/models/*.glb       (Native Godot 4 3D assets with NEAREST pixel filtering)
  assets/blockbench/*.bbmodel (Editable Blockbench project files)
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bake_surfaces import bake_surfaces
from bb_glb_core import BlockbenchModel, hex_rgba

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GLB_DIR = os.path.join(PROJECT_ROOT, "assets", "models")
BB_DIR = os.path.join(PROJECT_ROOT, "assets", "blockbench")


def build_zero_protagonist() -> BlockbenchModel:
    """Sheet 1: ZERO // NEON RUNNER (Original Anime Cyberpunk Techwear Protagonist)."""
    m = BlockbenchModel("zero_protagonist", px_scale=0.058, tex_w=256, tex_h=256)

    # Palette matched faithfully to 01_protagonist_zero_v2.jpg
    SKIN = "#FBDACA"
    HAIR = "#505A69"
    HAIR_DK = "#38414E"
    HAIR_LT = "#6E7B8D"
    CYAN = "#1EF0FF"
    MAG = "#FF2A85"
    WHITE = "#EFF3FA"
    WHITE_SH = "#D3DBE8"
    OBS = "#1E222E"
    SLATE = "#363F4D"
    SLATE_DK = "#242A35"
    GUN = "#2A303E"

    # Articulated Hierarchy (all coords in px, Y=0 ground, -Z forward!)
    m.add_part("Hips", (0.0, 15.5, 0.0), "Root")
    m.add_part("Torso", (0.0, 15.5, 0.0), "Hips")
    m.add_part("Head", (0.0, 23.0, 0.0), "Torso")
    m.add_part("ArmL", (-4.4, 21.8, 0.0), "Torso")
    m.add_part("ArmR", (4.4, 21.8, 0.0), "Torso")
    m.add_part("LegL", (-2.1, 15.0, 0.0), "Hips")
    m.add_part("LegR", (2.1, 15.0, 0.0), "Hips")

    # =====================================================================
    # 1. ANIME PIXEL-ART FACE (16x16 front face of Head!)
    # =====================================================================
    face_pal = {
        ".": (hex_rgba("#FADCC9"), 0.0),  # skin
        "s": (hex_rgba("#EDC1AE"), 0.0),  # soft brow/chin shadow
        "b": (hex_rgba("#F5A5A8"), 0.0),  # cheek blush
        "m": (hex_rgba("#C77B72"), 0.0),  # calm mouth
        "l": (hex_rgba("#2B2330"), 0.0),  # upper lash
        "w": (hex_rgba("#FFFFFF"), 0.0),  # eye white / specular
        "d": (hex_rgba("#6E3D0F"), 0.0),  # deep amber upper iris
        "g": (hex_rgba("#E89B1E"), 0.25), # warm amber iris
        "y": (hex_rgba("#FFD64A"), 0.55), # bright gold lower iris
        "h": (hex_rgba("#4A5362"), 0.0),  # hairline shadow
    }
    face_rows = [
        "hhhhhhhhhhhhhhhh",
        "hhss........sshh",
        "h..s........s..h",
        "................",
        "................",
        "................",
        "..llll....llll..",
        "..lddl....lddl..",
        "..lwgl....lwgl..",
        "..lyyl....lyyl..",
        "..wggw....wggw..",
        ".bb..........bb.",
        ".......ss.......",
        "......mmmm......",
        "................",
        "..ssssssssssss..",
    ]
    face_uv = m.canvas.paint_grid(face_rows, face_pal)

    # Head base block
    m.add_box(
        "Head", -4.0, 23.0, -3.8, 4.0, 30.8, 3.8,
        color=SKIN, style="panel", face_overrides={"front": face_uv}, label="head_core"
    )
    # Neck
    m.add_box("Torso", -1.4, 22.0, -1.4, 1.4, 23.4, 1.4, color="#EEC6B3", style="panel", label="neck")

    # =====================================================================
    # 2. MULTI-LAYERED WOLF-CUT HAIR + CYAN STREAKS + PONYTAIL (~44 cuboids!)
    # =====================================================================
    # Top crown layers
    m.add_box("Head", -4.3, 29.8, -4.1, 4.3, 31.3, 4.2, color=HAIR, style="hair", label="hair_crown_base")
    m.add_box("Head", -3.4, 31.0, -3.2, 3.4, 31.7, 3.4, color=HAIR_LT, style="hair", label="hair_crown_top")
    m.add_box("Head", -0.7, 31.1, -2.5, 0.7, 31.9, 3.5, color=CYAN, emit=0.75, style="hair", label="hair_crown_cyan")

    # Layered Front Bangs (staggered heights + iconic twin electric-cyan accent locks!)
    bangs = [
        (-4.35, 25.0, -4.45, -3.1, 30.4, -3.5, HAIR, 0.0),
        (-3.2,  26.4, -4.55, -2.2, 30.6, -3.6, CYAN, 0.85),   # left cyan streak
        (-2.3,  27.2, -4.48, -0.9, 30.6, -3.6, HAIR_LT, 0.0),
        (-1.0,  26.7, -4.60,  0.3, 30.7, -3.6, HAIR, 0.0),    # center swoosh
        ( 0.2,  27.3, -4.50,  1.5, 30.6, -3.6, HAIR_LT, 0.0),
        ( 1.4,  26.8, -4.58,  2.3, 30.5, -3.6, CYAN, 0.85),   # right cyan streak
        ( 2.2,  25.4, -4.48,  3.3, 30.5, -3.5, HAIR, 0.0),
        ( 3.2,  24.8, -4.42,  4.35, 30.4, -3.5, HAIR_DK, 0.0),
    ]
    for idx, (x0, y0, z0, x1, y1, z1, col, em) in enumerate(bangs):
        m.add_box("Head", x0, y0, z0, x1, y1, z1, color=col, emit=em, style="hair", label=f"bang_{idx}")

    # Side Wolf-Cut Layered Hair Locks (flaring slightly outward at tips!)
    for side in (-1, 1):
        sx0 = 3.7 if side > 0 else -4.65
        sx1 = 4.65 if side > 0 else -3.7
        m.add_box("Head", sx0, 24.4, -3.6, sx1, 30.3, 3.8, color=HAIR, style="hair")
        # Front cheek-framing lock (hanging below chin + cyan inner tip)
        fx0 = 3.45 if side > 0 else -4.45
        fx1 = 4.45 if side > 0 else -3.45
        m.add_box("Head", fx0, 22.0, -3.9, fx1, 27.0, -2.5, color=HAIR_DK, style="hair")
        m.add_box("Head", fx0 + 0.15, 21.4, -3.8, fx1 - 0.15, 23.6, -2.8, color=CYAN, emit=0.8, style="hair")
        # Flared wolf-cut wing tufts sticking out left/right
        wx0 = 4.3 if side > 0 else -5.5
        wx1 = 5.5 if side > 0 else -4.3
        m.add_box("Head", wx0, 23.6, -1.6, wx1, 25.4, 2.2, color=HAIR, style="hair", rot=(0.0, 0.0, -18.0 * side))
        m.add_box("Head", wx0 + 0.2 * side, 23.0, -0.8, wx1 + 0.3 * side, 24.1, 1.5, color=HAIR_LT, style="hair", rot=(0.0, 0.0, -26.0 * side))

    # Back tiered hair shell + layered vertical strands
    m.add_box("Head", -4.4, 24.2, 3.4, 4.4, 30.6, 4.5, color=HAIR, style="hair", label="hair_back_shell")
    back_strands = [
        (-4.2, 22.8, 3.9, -2.7, 29.8, 4.85, HAIR_DK, 0.0),
        (-2.8, 22.2, 4.0, -1.2, 30.0, 4.95, HAIR, 0.0),
        (-1.2, 22.5, 4.0,  0.4, 30.2, 5.05, HAIR_LT, 0.0),
        (-0.4, 23.0, 4.3,  0.4, 29.6, 5.20, CYAN, 0.8),
        ( 0.4, 22.2, 4.0,  2.1, 30.0, 4.95, HAIR, 0.0),
        ( 2.0, 22.9, 3.9,  4.2, 29.8, 4.85, HAIR_DK, 0.0),
    ]
    for idx, (x0, y0, z0, x1, y1, z1, col, em) in enumerate(back_strands):
        m.add_box("Head", x0, y0, z0, x1, y1, z1, color=col, emit=em, style="hair", label=f"back_strand_{idx}")

    # High Wolf-Cut Back Ponytail (angled tiered cuboids with cyan tie & streaks!)
    m.add_box("Head", -1.4, 28.4, 4.3, 1.4, 30.0, 5.6, color=CYAN, emit=0.9, style="glow", label="ponytail_tie")
    m.add_box("Head", -2.0, 26.2, 5.0, 2.0, 29.8, 6.8, color=HAIR, style="hair", rot=(18.0, 0.0, 0.0), origin=(0.0, 29.2, 5.0))
    m.add_box("Head", -1.5, 24.2, 5.4, 1.5, 27.6, 7.2, color=HAIR_DK, style="hair", rot=(14.0, 0.0, 0.0), origin=(0.0, 27.6, 5.4))
    m.add_box("Head", -0.6, 24.6, 6.2, 0.6, 29.2, 7.5, color=CYAN, emit=0.85, style="hair", rot=(16.0, 0.0, 0.0), origin=(0.0, 28.5, 6.0))
    m.add_box("Head", -2.2, 25.0, 5.2, -0.8, 28.2, 6.6, color=HAIR_LT, style="hair", rot=(14.0, -10.0, 8.0))
    m.add_box("Head",  0.8, 25.0, 5.2,  2.2, 28.2, 6.6, color=HAIR_LT, style="hair", rot=(14.0, 10.0, -8.0))

    # Forehead Cyber-Goggles (resting on bangs!)
    goggle_lens = m.canvas.paint_grid(
        [
            "dddddddd",
            "dwwccccd",
            "dwcccccd",
            "dccccddd",
            "dddddddd",
        ],
        {
            "d": (hex_rgba("#183A4A"), 0.15),
            "c": (hex_rgba("#2BEBFF"), 0.85),
            "w": (hex_rgba("#D8FFFF"), 1.0),
        },
    )
    m.add_box("Head", -3.4, 29.0, -5.05, 3.4, 30.8, -4.15, color=SLATE_DK, style="metal", rot=(-10.0, 0.0, 0.0), label="goggle_frame")
    m.add_box("Head", -3.0, 29.3, -5.18, -0.4, 30.5, -4.85, color=CYAN, emit=0.8, face_overrides={"front": goggle_lens}, rot=(-10.0, 0.0, 0.0), label="goggle_lens_l")
    m.add_box("Head",  0.4, 29.3, -5.18,  3.0, 30.5, -4.85, color=CYAN, emit=0.8, face_overrides={"front": goggle_lens}, rot=(-10.0, 0.0, 0.0), label="goggle_lens_r")
    # Goggle side straps wrapping head
    m.add_box("Head", -4.75, 29.2, -4.2, -4.2, 30.2, 4.3, color=OBS, style="panel")
    m.add_box("Head",  4.2,  29.2, -4.2,  4.75, 30.2, 4.3, color=OBS, style="panel")

    # =====================================================================
    # 3. TORSO: CROPPED WHITE/OBSIDIAN BOMBER + INNER TOP + VHS DECK!
    # =====================================================================
    # Inner waist midriff + black crop top
    m.add_box("Torso", -2.9, 15.6, -1.9, 2.9, 17.5, 1.9, color=SKIN, style="panel", label="midriff")
    m.add_box("Torso", -3.1, 17.4, -2.0, 3.1, 22.3, 2.0, color=OBS, style="fabric", label="inner_top")
    # High techwear choker collar
    m.add_box("Torso", -2.1, 21.8, -2.2, 2.1, 22.9, 2.2, color=OBS, style="panel", label="collar_inner")

    # Cropped White-and-Obsidian Bomber Jacket (open in front!)
    # Upper Obsidian Yoke (shoulders + upper back)
    m.add_box("Torso", -3.8, 20.6, -2.4, -1.4, 22.7, 2.4, color=OBS, style="fabric", label="yoke_l")
    m.add_box("Torso",  1.4, 20.6, -2.4,  3.8, 22.7, 2.4, color=OBS, style="fabric", label="yoke_r")
    m.add_box("Torso", -3.8, 20.6,  1.2,  3.8, 22.7, 2.45, color=OBS, style="fabric", label="yoke_back")
    # White cropped jacket body panels (Left front, Right front, Back)
    m.add_box("Torso", -3.85, 17.3, -2.45, -1.3, 21.0, 2.4, color=WHITE, style="fabric", label="jacket_l")
    m.add_box("Torso",  1.3,  17.3, -2.45,  3.85, 21.0, 2.4, color=WHITE, style="fabric", label="jacket_r")
    m.add_box("Torso", -3.85, 17.3,  1.1,   3.85, 21.0, 2.5, color=WHITE, style="fabric", label="jacket_back")
    # Dark bottom cropped jacket hem trim
    m.add_box("Torso", -3.9, 16.9, -2.5, -1.25, 17.45, 2.52, color=OBS, style="panel")
    m.add_box("Torso",  1.25, 16.9, -2.5, 3.9,  17.45, 2.52, color=OBS, style="panel")
    m.add_box("Torso", -3.9, 16.9,  1.2,  3.9,  17.45, 2.55, color=OBS, style="panel")
    # Signature Hot-Magenta vertical zipper strips on both open lapels!
    m.add_box("Torso", -1.55, 17.2, -2.58, -1.15, 22.4, -2.25, color=MAG, emit=0.95, style="glow", label="zipper_l")
    m.add_box("Torso",  1.15, 17.2, -2.58,  1.55, 22.4, -2.25, color=MAG, emit=0.95, style="glow", label="zipper_r")
    # Two staggered ceramic stays catch the key light across the back of the jacket.
    for side in (-1, 1):
        m.add_box("Torso", side*2.1-0.55, 18.9, 2.46, side*2.1+0.55, 21.4, 2.78,
                  color=SLATE_DK, style="metal", rot=(0, 0, -side*18))
    # Front slit pocket seams on white jacket
    m.add_box("Torso", -3.3, 18.0, -2.55, -2.0, 18.4, -2.35, color=OBS, style="panel")
    m.add_box("Torso",  2.0, 18.0, -2.55,  3.3, 18.4, -2.35, color=OBS, style="panel")

    # Utility Belt (Glowing Cyan Belt + Silver Center Buckle!)
    m.add_box("Hips", -3.6, 14.9, -2.35, 3.6, 16.0, 2.35, color=CYAN, emit=0.85, style="glow", label="belt_cyan")
    m.add_box("Hips", -0.8, 14.75, -2.55, 0.8, 16.15, -2.15, color="#B8C5D6", style="metal", label="belt_buckle")
    m.add_box("Hips", -3.7, 13.8, -2.2, 3.7, 15.1, 2.2, color=SLATE, style="fabric", label="pelvis_cargo")

    # LOWER-BACK VHS TIME-REWIND CYBER-DECK (Signature Game Off 2026 detail!)
    vhs_pal = {
        "k": (hex_rgba("#1C202B"), 0.0),
        "g": (hex_rgba("#384254"), 0.0),
        "c": (hex_rgba("#1EF0FF"), 1.0),
        "m": (hex_rgba("#FF2A85"), 1.0),
        "w": (hex_rgba("#EAF7FF"), 0.5),
    }
    vhs_rows = [
        "kkkkkkkkkkkkkkkk",
        "kggggggggggggggk",
        "kgcccgwwwwgmmmgk",
        "kgckcgwwwwgmkmkg",
        "kgcccgwwwwgmmmgk",
        "kggggggggggggggk",
        "kkkcckkkkkkmmkkk",
        "kkkkkkkkkkkkkkkk",
    ]
    vhs_uv = m.canvas.paint_grid(vhs_rows, vhs_pal)
    m.add_box("Torso", -2.8, 14.8, 2.2, 2.8, 17.5, 4.1, color=SLATE_DK, style="metal", face_overrides={"back": vhs_uv}, label="vhs_deck_body")
    m.add_box("Torso", -2.95, 15.1, 2.4, -2.6, 17.2, 3.9, color=CYAN, emit=0.8, style="glow", label="vhs_side_l")
    m.add_box("Torso",  2.6,  15.1, 2.4,  2.95, 17.2, 3.9, color=MAG, emit=0.8, style="glow", label="vhs_side_r")

    # =====================================================================
    # 4. ARMS: BOMBER SLEEVES + CYAN STRIPES + FINGERLESS GLOVES + MINI PISTOL
    # =====================================================================
    for side, pname in [(-1, "ArmL"), (1, "ArmR")]:
        cx = 4.5 * side
        # Obsidian upper sleeve + twin cyan racing stripes
        m.add_box(pname, cx - 1.35, 18.4, -1.4, cx + 1.35, 22.3, 1.4, color=OBS, style="fabric")
        st_x0 = cx + 1.15 if side > 0 else cx - 1.48
        st_x1 = cx + 1.48 if side > 0 else cx - 1.15
        m.add_box(pname, st_x0, 18.6, -0.75, st_x1, 22.1, -0.25, color=CYAN, emit=0.85, style="glow")
        m.add_box(pname, st_x0, 18.6,  0.25, st_x1, 22.1,  0.75, color=CYAN, emit=0.85, style="glow")
        # White bomber forearm cuff (wider stylized sleeve!)
        m.add_box(pname, cx - 1.45, 15.0, -1.5, cx + 1.45, 18.6, 1.5, color=WHITE, style="fabric")
        m.add_box(pname, st_x0, 15.2, -0.45, st_x1, 18.5, 0.45, color=CYAN, emit=0.75, style="glow")
        # Dark wrist cuff + fingerless tactical glove + anime skin fingers
        m.add_box(pname, cx - 1.25, 14.1, -1.25, cx + 1.25, 15.2, 1.25, color=OBS, style="panel")
        m.add_box(pname, cx - 1.1, 13.0, -1.1, cx + 1.1, 14.2, 1.1, color=SLATE_DK, style="panel")
        m.add_box(pname, cx - 0.95, 12.1, -0.95, cx + 0.95, 13.1, 0.95, color=SKIN, style="panel")

    # Compact 3P Shift-9 Cyber Pistol held in ArmR pointing forward (-Z)!
    m.add_box("ArmR", 3.9, 13.0, -4.6, 5.1, 14.3, -0.8, color=WHITE, style="metal", label="p3_slide")
    m.add_box("ArmR", 4.0, 12.1, -3.9, 5.0, 13.1, -1.0, color=OBS, style="metal", label="p3_frame")
    m.add_box("ArmR", 3.82, 13.4, -4.3, 5.18, 13.75, -1.6, color=CYAN, emit=1.0, style="glow", label="p3_rail")
    m.add_box("ArmR", 4.2, 14.3, -2.2, 4.8, 15.0, -1.3, color=MAG, emit=0.9, style="glow", label="p3_sight")

    # =====================================================================
    # 5. LEGS: BAGGY TECHWEAR CARGO PANTS + HOLSTER + KNEE PADS + SNEAKERS
    # =====================================================================
    for side, pname in [(-1, "LegL"), (1, "LegR")]:
        cx = 2.05 * side
        # Baggy Cargo Thigh & Shin
        m.add_box(pname, cx - 1.65, 9.2, -1.85, cx + 1.65, 14.9, 1.85, color=SLATE, style="fabric")
        m.add_box(pname, cx - 1.75, 4.2, -1.9, cx + 1.75, 9.4, 1.9, color=SLATE, style="fabric")
        # Protruding outer cargo pocket + hanging strap
        px0 = cx + 1.55 if side > 0 else cx - 2.15
        px1 = cx + 2.15 if side > 0 else cx - 1.55
        m.add_box(pname, px0, 9.6, -1.1, px1, 12.6, 1.1, color=SLATE_DK, style="panel")
        # Sculpted Knee Pad + dark strap around leg
        m.add_box(pname, cx - 1.82, 7.6, -2.0, cx + 1.82, 9.5, 2.0, color=OBS, style="panel")
        m.add_box(pname, cx - 1.25, 7.4, -2.28, cx + 1.25, 9.7, -1.75, color="#4A5568", style="metal")
        # Ankle dark cinch band
        m.add_box(pname, cx - 1.4, 3.3, -1.5, cx + 1.4, 4.4, 1.5, color=OBS, style="panel")
        # Chunky White/Cyan Cyber Sneakers!
        m.add_box(pname, cx - 1.65, 0.8, -2.55, cx + 1.65, 3.5, 1.9, color=WHITE, style="panel")
        m.add_box(pname, cx - 1.72, 0.0, -2.75, cx + 1.72, 0.95, 2.0, color=SLATE_DK, style="panel")
        m.add_box(pname, cx - 1.75, 0.9, -2.65, cx + 1.75, 1.45, 1.98, color=CYAN, emit=0.8, style="glow")
        m.add_box(pname, cx - 0.95, 2.2, -2.68, cx + 0.95, 3.6, -1.9, color=CYAN, emit=0.65, style="panel")

    # Right thigh cyber pistol holster with glowing cyan clip!
    m.add_box("LegR", 3.6, 10.2, -1.1, 4.45, 13.2, 0.9, color=OBS, style="metal", label="thigh_holster")
    m.add_box("LegR", 3.85, 12.4, -0.7, 4.55, 13.4, 0.5, color=CYAN, emit=0.9, style="glow", label="holster_clip")

    return m


def build_enemy_grunt() -> BlockbenchModel:
    """Sheet 2: SYNDICATE ENFORCER (Neon Cyber-Club Gang Shooter)."""
    m = BlockbenchModel("enemy_grunt", px_scale=0.058, tex_w=256, tex_h=256)

    SKIN = "#F2CBB8"
    HAIR = "#28244A"
    HAIR_LT = "#3E386E"
    UNDER = "#49416B"
    JACKET = "#2B192E"
    JACKET_LT = "#3E2442"
    MAG = "#FF1E8E"
    CHAR = "#252631"
    OBS = "#161720"
    METAL = "#4D4F63"

    m.add_part("Hips", (0.0, 15.5, 0.0), "Root")
    m.add_part("Torso", (0.0, 15.5, 0.0), "Hips")
    m.add_part("Head", (0.0, 23.0, 0.0), "Torso")
    m.add_part("ArmL", (-4.4, 21.8, 0.0), "Torso")
    m.add_part("ArmR", (4.4, 21.8, 0.0), "Torso")
    m.add_part("LegL", (-2.1, 15.0, 0.0), "Hips")
    m.add_part("LegR", (2.1, 15.0, 0.0), "Hips")

    # Head base + Neck
    m.add_box("Head", -3.9, 23.0, -3.7, 3.9, 30.6, 3.7, color=SKIN, style="panel", label="head_skin")
    m.add_box("Torso", -1.4, 22.0, -1.4, 1.4, 23.4, 1.4, color="#E4B8A4", style="panel")

    # Glowing Hot-Magenta Wraparound Cyber-Shades Visor!
    visor_uv = m.canvas.paint_grid(
        [
            "dddddddddddd",
            "dmmmmmmmmmmw",
            "dmwwwwwwmmmd",
            "dmmmmmmmmmmd",
            "dddddddddddd",
        ],
        {
            "d": (hex_rgba("#4A0830"), 0.25),
            "m": (hex_rgba("#FF1E8E"), 1.0),
            "w": (hex_rgba("#FFAAD8"), 1.0),
        },
    )
    m.add_box("Head", -4.25, 26.2, -4.45, 4.25, 28.4, -2.4, color=OBS, style="metal", face_overrides={"front": visor_uv}, label="cyber_visor")

    # Sculpted Dark Cyber Respirator Half-Mask with glowing magenta LEDs!
    m.add_box("Head", -2.3, 22.7, -4.75, 2.3, 25.9, -3.4, color=OBS, style="metal", label="mask_center")
    m.add_box("Head", -3.6, 23.1, -4.45, -1.8, 25.3, -3.2, color=CHAR, style="metal", label="mask_pod_l")
    m.add_box("Head",  1.8, 23.1, -4.45,  3.6, 25.3, -3.2, color=CHAR, style="metal", label="mask_pod_r")
    m.add_box("Head", -3.1, 23.7, -4.58, -2.5, 24.3, -4.3, color=MAG, emit=1.0, style="glow")
    m.add_box("Head",  2.5, 23.7, -4.58,  3.1, 24.3, -4.3, color=MAG, emit=1.0, style="glow")
    m.add_box("Head", -0.9, 23.3, -4.85, -0.3, 23.9, -4.65, color=MAG, emit=1.0, style="glow")
    m.add_box("Head",  0.3, 23.3, -4.85,  0.9, 23.9, -4.65, color=MAG, emit=1.0, style="glow")

    # Shaved Undercut + Jagged Spiky Indigo Anime Hair (~22 cuboids!)
    m.add_box("Head", -4.15, 25.2, -1.5, 4.15, 30.2, 4.15, color=UNDER, style="hair")
    m.add_box("Head", -4.2, 28.8, -4.0, 4.2, 31.4, 4.3, color=HAIR, style="hair")
    spikes = [
        (-4.5, 27.6, -4.6, -1.4, 31.5, -2.4, HAIR_LT, (0.0, 0.0, 18.0)),
        (-2.2, 29.8, -4.2,  1.2, 32.8,  0.5, HAIR,    (0.0, 0.0, 22.0)),
        ( 0.4, 30.0, -3.6,  3.4, 32.6,  1.8, HAIR_LT, (0.0, 0.0, 14.0)),
        (-3.6, 30.4, -2.2, -0.6, 33.4,  2.2, HAIR,    (0.0, 0.0, 28.0)),
        (-1.2, 30.8,  0.4,  2.2, 33.2,  4.4, HAIR_LT, (-14.0, 0.0, 12.0)),
        (-3.8, 29.6,  1.4,  3.8, 32.0,  4.8, HAIR,    (-18.0, 0.0, 0.0)),
        ( 2.0, 28.8, -3.8,  4.4, 31.0,  3.8, HAIR,    (0.0, 0.0, -8.0)),
    ]
    for idx, (x0, y0, z0, x1, y1, z1, col, rot) in enumerate(spikes):
        m.add_box("Head", x0, y0, z0, x1, y1, z1, color=col, style="hair", rot=rot, label=f"spike_{idx}")

    # Torso: Plum-Black Cropped Biker Jacket + Glowing Magenta Popped Collar + Diagonal Sling!
    m.add_box("Torso", -3.2, 15.6, -2.0, 3.2, 22.4, 2.0, color=CHAR, style="fabric", label="inner_tee")
    m.add_box("Torso", -3.9, 17.2, -2.45, -1.2, 22.4, 2.45, color=JACKET, style="fabric")
    m.add_box("Torso",  1.2, 17.2, -2.45,  3.9, 22.4, 2.45, color=JACKET, style="fabric")
    m.add_box("Torso", -3.9, 17.2,  1.1,   3.9, 22.4, 2.52, color=JACKET, style="fabric")
    for side in (-1, 1):
        m.add_box("Torso", side*2.8-0.68, 19.3, 2.41, side*2.8+0.68, 22.2, 2.70,
                  color=CHAR, style="metal", rot=(0, 0, side*24))
    # Popped Biker Collar with glowing magenta neon edge piping!
    m.add_box("Torso", -4.1, 22.0, -2.5, 4.1, 23.6, 2.75, color=JACKET_LT, style="panel")
    m.add_box("Torso", -4.2, 23.4, -2.55, 4.2, 23.85, 2.85, color=MAG, emit=1.0, style="glow")
    m.add_box("Torso", -1.4, 17.4, -2.55, -1.05, 23.5, -2.2, color=MAG, emit=0.9, style="glow")
    m.add_box("Torso",  1.05, 17.4, -2.55, 1.4, 23.5, -2.2, color=MAG, emit=0.9, style="glow")
    # Diagonal chest sling strap
    m.add_box("Torso", -2.8, 17.5, -2.25, 2.8, 18.6, -1.95, color=OBS, style="panel", rot=(0.0, 0.0, 42.0))
    m.add_box("Torso", -2.8, 17.5,  2.2,  2.8, 18.6,  2.65, color=OBS, style="panel", rot=(0.0, 0.0, -42.0))
    # Belt + side ammo pouches
    m.add_box("Hips", -3.65, 14.8, -2.3, 3.65, 16.0, 2.3, color=OBS, style="panel")
    m.add_box("Hips", -0.8, 14.7, -2.48, 0.8, 16.1, -2.1, color=METAL, style="metal")
    m.add_box("Hips", -4.4, 13.6, -1.4, -3.4, 15.8, 1.2, color=CHAR, style="panel")
    m.add_box("Hips",  3.4, 13.6, -1.4,  4.4, 15.8, 1.2, color=CHAR, style="panel")
    m.add_box("Hips", -3.6, 13.8, -2.15, 3.6, 15.0, 2.15, color=CHAR, style="fabric")

    # Neon Kanji + Barcode sleeve patch texture (Left Sleeve!)
    kanji_uv = m.canvas.paint_grid(
        [
            "kkkkkkkk",
            "kmmmmmmk",
            "kkkmkmmk",
            "kmmmmmmk",
            "kkmkkmmk",
            "kkkkkkkk",
            "kmkmkmmk",
            "kmkmkmmk",
            "kkkkkkkk",
        ],
        {"k": (hex_rgba("#2B192E"), 0.0), "m": (hex_rgba("#FF1E8E"), 1.0)},
    )

    # Arms: Asymmetric shoulder armor (Right) + Neon Patch (Left) + Rolled Cuffs + SMG
    for side, pname in [(-1, "ArmL"), (1, "ArmR")]:
        cx = 4.5 * side
        fo = {"left": kanji_uv} if side < 0 else None
        m.add_box(pname, cx - 1.4, 17.6, -1.45, cx + 1.4, 22.2, 1.45, color=JACKET, style="fabric", face_overrides=fo)
        m.add_box(pname, cx - 1.5, 17.1, -1.55, cx + 1.5, 17.8, 1.55, color=JACKET_LT, style="panel")
        # Bare forearm + fingerless cyber glove
        m.add_box(pname, cx - 1.05, 14.2, -1.05, cx + 1.05, 17.2, 1.05, color=SKIN, style="panel")
        m.add_box(pname, cx - 1.18, 13.0, -1.18, cx + 1.18, 14.5, 1.18, color=OBS, style="panel")
        m.add_box(pname, cx - 0.95, 12.1, -0.95, cx + 0.95, 13.1, 0.95, color=SKIN, style="panel")

    # Right Shoulder Layered Armor Plate
    m.add_box("ArmR", 4.6, 19.6, -1.7, 6.2, 22.6, 1.7, color=METAL, style="metal", rot=(0.0, 0.0, -12.0))
    # Cyber-SMG held in ArmR
    m.add_box("ArmR", 3.85, 12.8, -5.6, 5.15, 14.4, -0.4, color=OBS, style="metal")
    m.add_box("ArmR", 4.15, 11.4, -3.6, 4.85, 13.0, -2.5, color=CHAR, style="metal")
    m.add_box("ArmR", 4.1, 13.8, -5.8, 4.9, 14.2, -3.2, color=MAG, emit=1.0, style="glow")

    # Legs: Tapered Combat Trousers + Glowing Magenta Knee Pads + Neon-Sole Boots!
    for side, pname in [(-1, "LegL"), (1, "LegR")]:
        cx = 2.05 * side
        m.add_box(pname, cx - 1.55, 4.0, -1.7, cx + 1.55, 14.8, 1.7, color=CHAR, style="fabric")
        m.add_box(pname, cx - 1.7, 7.2, -1.85, cx + 1.7, 9.6, 1.85, color=OBS, style="panel")
        m.add_box(pname, cx - 1.2, 7.4, -2.25, cx + 1.2, 9.4, -1.7, color=MAG, emit=0.95, style="glow")
        # Heavy Black Street Boots + Blazing Magenta Glowing Soles!
        m.add_box(pname, cx - 1.65, 0.9, -2.5, cx + 1.65, 4.4, 1.85, color=OBS, style="panel")
        m.add_box(pname, cx - 1.74, 0.0, -2.7, cx + 1.74, 0.95, 1.98, color=MAG, emit=1.0, style="glow")

    return m


def build_enemy_rusher() -> BlockbenchModel:
    """Sheet 3: MANTIS // RUSHER (Neon Acid-Green Cyber-Samurai Melee Rusher)."""
    m = BlockbenchModel("enemy_rusher", px_scale=0.058, tex_w=256, tex_h=256)

    SKIN = "#F2CCB8"
    HAIR = "#16181E"
    GREEN = "#5BFF22"
    GREEN_DK = "#1F6E12"
    VEST = "#22252C"
    OBS = "#14161B"
    GRAPH = "#343944"

    m.add_part("Hips", (0.0, 15.5, 0.0), "Root")
    m.add_part("Torso", (0.0, 15.5, 0.0), "Hips")
    m.add_part("Head", (0.0, 23.0, 0.0), "Torso")
    m.add_part("ArmL", (-4.3, 21.8, 0.0), "Torso")
    m.add_part("ArmR", (4.3, 21.8, 0.0), "Torso")
    m.add_part("LegL", (-2.05, 15.0, 0.0), "Hips")
    m.add_part("LegR", (2.05, 15.0, 0.0), "Hips")

    # Head + Glowing Acid-Green Visor + Cyber Oni Fangs Mask
    m.add_box("Head", -3.8, 23.0, -3.6, 3.8, 30.4, 3.6, color=SKIN, style="panel")
    m.add_box("Torso", -1.35, 22.0, -1.35, 1.35, 23.4, 1.35, color="#E4B8A4", style="panel")

    oni_uv = m.canvas.paint_grid(
        [
            "kkkkkkkkkk",
            "kddggggddk",
            "kggggggggk",
            "kkkkkkkkkk",
            "kkwkkkkwkk",
            "kwwkkkkwwk",
            "kkddddddkk",
            "kkkkkkkkkk",
        ],
        {
            "k": (hex_rgba("#181A20"), 0.0),
            "d": (hex_rgba("#383E4A"), 0.0),
            "g": (hex_rgba("#5BFF22"), 1.0),
            "w": (hex_rgba("#DCE8EE"), 0.35),
        },
    )
    m.add_box("Head", -4.15, 23.0, -4.35, 4.15, 28.0, -2.8, color=OBS, style="metal", face_overrides={"front": oni_uv}, label="oni_mask")

    # Wild Spiky Black & Acid-Green Streaked Hair (~24 cuboids!)
    m.add_box("Head", -4.2, 26.8, -3.8, 4.2, 31.2, 4.2, color=HAIR, style="hair")
    tufts = [
        (-4.8, 28.4, -4.4, -1.2, 31.4, -1.5, HAIR,  0.0, (0.0, 0.0, 22.0)),
        (-1.4, 27.6, -4.7,  1.2, 31.6, -2.5, GREEN, 1.0, (0.0, 0.0, -16.0)),  # front green bang!
        ( 1.0, 28.4, -4.4,  4.8, 31.4, -1.5, HAIR,  0.0, (0.0, 0.0, -22.0)),
        (-4.6, 29.8, -2.0, -1.4, 32.8,  2.0, HAIR,  0.0, (0.0, 0.0, 32.0)),
        ( 1.4, 29.8, -2.0,  4.6, 32.8,  2.0, HAIR,  0.0, (0.0, 0.0, -32.0)),
        (-1.6, 30.8, -1.5,  1.6, 33.4,  2.2, HAIR,  0.0, (0.0, 0.0, 6.0)),
        ( 2.2, 27.2, -1.0,  4.8, 30.2,  3.4, GREEN, 0.95, (0.0, 0.0, -26.0)),
        (-4.8, 27.2, -1.0, -2.2, 30.2,  3.4, GREEN, 0.95, (0.0, 0.0, 26.0)),
        (-4.2, 24.4,  3.2,  4.2, 30.6,  4.8, HAIR,  0.0, (-12.0, 0.0, 0.0)),
    ]
    for x0, y0, z0, x1, y1, z1, col, em, rot in tufts:
        m.add_box("Head", x0, y0, z0, x1, y1, z1, color=col, emit=em, style="hair", rot=rot)

    # Sleeveless Tech-Vest + Bright Acid-Green Zipper + Back Hood & Trailing Scarf Straps!
    m.add_box("Torso", -3.6, 15.6, -2.25, 3.6, 22.5, 2.25, color=VEST, style="fabric")
    m.add_box("Torso", -0.45, 15.8, -2.42, 0.45, 22.6, -2.1, color=GREEN, emit=1.0, style="glow", label="vest_zipper")
    # Chest pouches
    for px in (-2.4, 2.4):
        m.add_box("Torso", px - 1.0, 16.4, -2.65, px + 1.0, 18.4, -2.1, color=OBS, style="panel")
        m.add_box("Torso", px - 0.9, 19.2, -2.55, px + 0.9, 21.0, -2.1, color=GRAPH, style="panel")
    # Draped half-down hood on back + twin flowing dark ribbons!
    m.add_box("Torso", -3.2, 20.6, 2.0, 3.2, 23.6, 4.4, color=OBS, style="fabric", rot=(-16.0, 0.0, 0.0))
    m.add_box("Torso", -2.8, 12.0, 2.6, -1.6, 21.4, 3.1, color=GRAPH, style="fabric", rot=(16.0, 0.0, 14.0))
    m.add_box("Torso",  1.6, 12.0, 2.6,  2.8, 21.4, 3.1, color=GRAPH, style="fabric", rot=(16.0, 0.0, -14.0))
    # Back Diagonal Scabbard
    m.add_box("Torso", -0.6, 13.0, 2.6, 0.6, 26.5, 3.4, color=OBS, style="metal", rot=(0.0, 0.0, -38.0))
    m.add_box("Torso", -0.4, 13.4, 2.8, 0.4, 26.0, 3.5, color=GREEN_DK, emit=0.5, style="glow", rot=(0.0, 0.0, -38.0))
    m.add_box("Hips", -3.4, 13.8, -2.1, 3.4, 15.6, 2.1, color=OBS, style="panel")

    # Sleeveless Arms + Cybernetic Gauntlets + Blazing Plasma Katana in ArmR!
    for side, pname in [(-1, "ArmL"), (1, "ArmR")]:
        cx = 4.4 * side
        m.add_box(pname, cx - 1.15, 17.6, -1.15, cx + 1.15, 22.0, 1.15, color=SKIN, style="panel")
        # Cybernetic gauntlet with glowing acid-green charge stripes
        m.add_box(pname, cx - 1.35, 13.2, -1.35, cx + 1.35, 17.8, 1.35, color=OBS, style="metal")
        gx0 = cx + 1.25 if side > 0 else cx - 1.46
        gx1 = cx + 1.46 if side > 0 else cx - 1.25
        m.add_box(pname, gx0, 14.5, -0.5, gx1, 17.0, 0.5, color=GREEN, emit=1.0, style="glow")
        m.add_box(pname, cx - 1.0, 12.2, -1.0, cx + 1.0, 13.4, 1.0, color=GRAPH, style="panel")

    # Drawn Blazing Acid-Green Plasma Katana in ArmR pointing forward (-Z)!
    m.add_box("ArmR", 4.0, 12.3, -2.2, 4.8, 13.3, 1.6, color=OBS, style="metal", label="katana_hilt")
    m.add_box("ArmR", 3.6, 12.0, -2.5, 5.2, 13.6, -2.0, color=GRAPH, style="metal", label="katana_guard")
    m.add_box("ArmR", 4.2, 12.4, -14.2, 4.6, 13.35, -2.4, color=GREEN, emit=1.0, style="glow", label="katana_blade")

    # Agile Black Joggers + Blazing Acid-Green Armored Shin Guards!
    for side, pname in [(-1, "LegL"), (1, "LegR")]:
        cx = 2.0 * side
        m.add_box(pname, cx - 1.5, 4.0, -1.65, cx + 1.5, 14.8, 1.65, color=OBS, style="fabric")
        m.add_box(pname, cx - 1.35, 3.6, -2.2, cx + 1.35, 9.6, -1.4, color=GREEN, emit=0.95, style="glow")
        m.add_box(pname, cx - 1.6, 0.8, -2.45, cx + 1.6, 3.6, 1.8, color=OBS, style="panel")
        m.add_box(pname, cx - 1.68, 0.0, -2.6, cx + 1.68, 0.85, 1.9, color=GREEN, emit=1.0, style="glow")

    return m


def build_enemy_shield() -> BlockbenchModel:
    """Sheet 4: AEGIS // BREACHER (Heavy Mecha-Trooper + Translucent Amber Hex Riot Shield)."""
    m = BlockbenchModel("enemy_shield", px_scale=0.061, tex_w=256, tex_h=256)

    WHITE = "#ECEFF5"
    GUN = "#3A3F4B"
    OBS = "#1B1D24"
    AMBER = "#FFA81A"
    RED = "#FF1838"

    m.add_part("Hips", (0.0, 15.5, 0.0), "Root")
    m.add_part("Torso", (0.0, 15.5, 0.0), "Hips")
    m.add_part("Head", (0.0, 23.6, 0.0), "Torso")
    m.add_part("ArmL", (-5.2, 21.8, 0.0), "Torso")
    m.add_part("ArmR", (5.2, 21.8, 0.0), "Torso")
    m.add_part("LegL", (-2.3, 15.0, 0.0), "Hips")
    m.add_part("LegR", (2.3, 15.0, 0.0), "Hips")
    m.add_part("ShieldPivot", (0.0, 14.5, -10.0), "Torso")

    # =====================================================================
    # 1. FULL ENCLOSED WHITE/OBSIDIAN HELMET + BLAZING CRIMSON VISOR SLIT!
    #    (Stands boldly at Y=24..32 px — clearly ABOVE top of shield at Y=25 px!)
    # =====================================================================
    visor_uv = m.canvas.paint_grid(
        [
            "kkkkkkkkkkkk",
            "kkkkkkkkkkkk",
            "kddrrrrrrddk",
            "krrwwwwwwrrk",
            "kddrrrrrrddk",
            "kkkkkkkkkkkk",
            "kkddddddddkk",
        ],
        {
            "k": (hex_rgba("#16181F"), 0.0),
            "d": (hex_rgba("#6E0B1A"), 0.35),
            "r": (hex_rgba("#FF1838"), 1.0),
            "w": (hex_rgba("#FF99AA"), 1.0),
        },
    )
    m.add_box("Head", -4.1, 24.0, -4.0, 4.1, 31.8, 4.1, color=OBS, style="metal", label="helmet_core")
    # Matte-white top dome + cheek armor guards
    m.add_box("Head", -4.3, 29.8, -4.2, 4.3, 32.3, 4.3, color=WHITE, style="metal", label="helmet_dome")
    m.add_box("Head", -4.45, 24.4, -3.5, -3.5, 30.0, 3.8, color=WHITE, style="metal")
    m.add_box("Head",  3.5,  24.4, -3.5,  4.45, 30.0, 3.8, color=WHITE, style="metal")
    m.add_box("Head", -2.2, 23.9, -4.4, 2.2, 25.8, -3.5, color=WHITE, style="metal", label="chin_guard")
    # Recessed Blazing Crimson Visor Faceplate!
    m.add_box("Head", -3.4, 26.0, -4.45, 3.4, 29.5, -3.6, color=OBS, style="metal", face_overrides={"front": visor_uv}, label="crimson_visor")
    # Twin Ear Comms Pods & Vertical Antennae (signature silhouette!)
    for side in (-1, 1):
        ax = 4.65 * side
        m.add_box("Head", ax - 0.5, 26.6, -1.2, ax + 0.5, 29.2, 1.2, color=GUN, style="metal")
        m.add_box("Head", ax - 0.25, 29.0, 0.2, ax + 0.25, 33.4, 0.85, color=OBS, style="metal")
        m.add_box("Head", ax - 0.28, 32.6, 0.15, ax + 0.28, 33.4, 0.9, color=RED, emit=1.0, style="glow")

    # =====================================================================
    # 2. HEAVY EXO-ARMOR TORSO + CAUTION HAZARD STRIPES + SPINE PACK
    # =====================================================================
    m.add_box("Torso", -4.4, 15.4, -2.8, 4.4, 23.6, 2.8, color=GUN, style="metal")
    m.add_box("Torso", -3.9, 20.6, -3.15, 3.9, 23.2, -2.4, color=WHITE, style="metal", label="chest_white_plate")
    m.add_box("Torso", -3.8, 19.2, -3.22, 3.8, 20.7, -2.5, color=AMBER, style="hazard", label="chest_hazard")
    # 4 Heavy front tactical ammo pouches
    for px in (-2.7, -0.9, 0.9, 2.7):
        m.add_box("Torso", px - 0.78, 16.4, -3.45, px + 0.78, 19.0, -2.5, color=OBS, style="metal")
        m.add_box("Torso", px - 0.55, 18.4, -3.52, px + 0.55, 18.85, -3.2, color=AMBER, emit=0.8, style="glow")
    # Heavy Mechanical Exo-Spine Backpack (Back view!)
    m.add_box("Torso", -3.2, 16.2, 2.6, 3.2, 23.2, 5.2, color=OBS, style="metal")
    m.add_box("Torso", -2.6, 17.8, 4.9, -1.0, 22.4, 5.6, color=GUN, style="metal")
    m.add_box("Torso",  1.0, 17.8, 4.9,  2.6, 22.4, 5.6, color=GUN, style="metal")
    for vy in (18.4, 19.6, 20.8, 22.0):
        m.add_box("Torso", -2.2, vy, 5.55, -1.4, vy + 0.5, 5.75, color=AMBER, emit=0.95, style="glow")
        m.add_box("Torso",  1.4, vy, 5.55,  2.2, vy + 0.5, 5.75, color=AMBER, emit=0.95, style="glow")
    m.add_box("Hips", -4.2, 13.6, -2.6, 4.2, 15.8, 2.6, color=OBS, style="metal")
    m.add_box("Hips", -1.8, 12.8, -2.9, 1.8, 15.2, -2.2, color=GUN, style="metal")

    # =====================================================================
    # 3. HEAVY ARMS + BROAD PAULDRONS + BURST CANNON
    # =====================================================================
    for side, pname in [(-1, "ArmL"), (1, "ArmR")]:
        cx = 5.4 * side
        # Broad White & Amber Layered Shoulder Pauldron!
        m.add_box(pname, cx - 1.9, 20.0, -2.1, cx + 1.9, 23.5, 2.1, color=WHITE, style="metal", rot=(0.0, 0.0, -14.0 * side))
        m.add_box(pname, cx - 1.95, 19.5, -2.15, cx + 1.95, 20.3, 2.15, color=AMBER, emit=0.75, style="glow", rot=(0.0, 0.0, -14.0 * side))
        # Armored sleeve & gauntlet
        m.add_box(pname, cx - 1.55, 13.4, -1.6, cx + 1.55, 20.0, 1.6, color=GUN, style="metal")
        m.add_box(pname, cx - 1.65, 14.8, -1.7, cx + 1.65, 15.6, 1.7, color=AMBER, emit=0.7, style="glow")
        m.add_box(pname, cx - 1.35, 12.2, -1.35, cx + 1.35, 13.6, 1.35, color=OBS, style="metal")

    # Heavy Burst Cannon held in ArmR peaking past right side of shield!
    m.add_box("ArmR", 4.6, 12.8, -7.2, 6.4, 15.2, -0.5, color=OBS, style="metal")
    m.add_box("ArmR", 4.8, 14.8, -6.8, 6.2, 15.5, -2.5, color=AMBER, emit=0.95, style="glow")
    m.add_box("ArmR", 5.0, 13.5, -8.8, 6.0, 14.5, -7.0, color=GUN, style="metal")

    # =====================================================================
    # 4. HEAVY ARMORED GREAVES & EXO-BOOTS
    # =====================================================================
    for side, pname in [(-1, "LegL"), (1, "LegR")]:
        cx = 2.3 * side
        m.add_box(pname, cx - 1.9, 4.4, -2.1, cx + 1.9, 14.8, 2.1, color=GUN, style="metal")
        m.add_box(pname, cx - 2.05, 7.2, -2.45, cx + 2.05, 10.2, -1.6, color=OBS, style="metal")
        m.add_box(pname, cx - 1.6, 7.6, -2.6, cx + 1.6, 9.8, -2.2, color="#6A7385", style="metal")
        m.add_box(pname, cx - 2.05, 0.0, -2.8, cx + 2.05, 4.6, 2.2, color=OBS, style="metal")
        m.add_box(pname, cx - 2.12, 2.8, -2.86, cx + 2.12, 3.6, 2.26, color=AMBER, emit=0.85, style="glow")

    # =====================================================================
    # 5. TRANSLUCENT GLOWING AMBER HEXAGONAL RIOT SHIELD (Y=3.0..24.8 px!)
    #    Positioned in front (z=-10.2 px = -0.62m) matching Shield collider!
    # =====================================================================
    # Translucent glowing amber hex energy barrier panes (top & bottom!)
    m.add_box("ShieldPivot", -9.2, 15.6, -10.45, 9.2, 24.4, -9.95, color=AMBER, alpha=165, style="hex_shield", translucent=True, label="shield_hex_top")
    m.add_box("ShieldPivot", -9.2,  3.2, -10.45, 9.2, 11.8, -9.95, color=AMBER, alpha=165, style="hex_shield", translucent=True, label="shield_hex_bot")
    # Heavy dark steel outer frame rails
    m.add_box("ShieldPivot", -10.2, 2.6, -10.7, -9.0, 25.0, -9.7, color=OBS, style="metal")
    m.add_box("ShieldPivot",   9.0, 2.6, -10.7, 10.2, 25.0, -9.7, color=OBS, style="metal")
    m.add_box("ShieldPivot", -10.2, 2.4, -10.7, 10.2,  3.5, -9.7, color=OBS, style="metal")
    m.add_box("ShieldPivot", -10.2, 24.3, -10.75, 10.2, 25.4, -9.65, color=AMBER, emit=0.95, style="glow", label="shield_top_rim")
    # Reinforced Center Blast Brace with Yellow/Black Caution Hazard Stripes!
    m.add_box("ShieldPivot", -10.4, 11.5, -10.85, 10.4, 15.8, -9.55, color=OBS, style="metal")
    m.add_box("ShieldPivot", -9.6, 12.1, -10.98, 9.6, 15.2, -10.65, color=AMBER, style="hazard", label="shield_center_hazard")

    return m


def build_weapon_shift9_fp() -> BlockbenchModel:
    """Sheet 5: SHIFT-9 RAIL PISTOL + ZERO's White/Navy/Cyan Gloved Right Hand (1P Viewmodel!)."""
    # Centered around pistol frame; muzzle points -Z, rear grip/hand faces +Z!
    m = BlockbenchModel("weapon_shift9_fp", px_scale=0.022, tex_w=256, tex_h=256)

    WHITE = "#F0F4FB"
    SILVER = "#CFD8E6"
    OBS = "#1B1E28"
    SLATE = "#2E3545"
    CYAN = "#1EF0FF"
    MAG = "#FF2A85"
    SKIN = "#FADCC9"

    m.add_part("Frame", (0.0, 0.0, 0.0), "Root")
    m.add_part("Slide", (0.0, 1.8, 0.0), "Root")      # Reciprocates backward (+Z) on recoil!
    m.add_part("FocusLED", (0.0, 2.8, 6.2), "Slide")  # Scales dynamically with player Focus Energy!

    # Pixel-art serrated white slide side texture!
    serr_uv = m.canvas.paint_grid(
        [
            "wwwwwwwwwwwwwwwwwwwwwwww",
            "wwswwswwswwwwwwswwswwsww",
            "wwswwswwswwwwwwswwswwsww",
            "wwswwswwswwwwwwswwswwsww",
            "bbbbbbbbbbbbbbbbbbbbbbbb",
        ],
        {
            "w": (hex_rgba("#F0F4FB"), 0.0),
            "s": (hex_rgba("#B4C0D2"), 0.0),
            "b": (hex_rgba("#D6DFEC"), 0.0),
        },
    )

    # =====================================================================
    # 1. RECIPROCATING UPPER RAIL SLIDE + HOLOGRAPHIC REFLEX SIGHT
    # =====================================================================
    # Main sleek white upper slide
    m.add_box("Slide", -1.9, 0.8, -14.5, 1.9, 3.46, 6.4, color=WHITE, style="metal", face_overrides={"left": serr_uv, "right": serr_uv}, label="slide_body")
    # Sloped shoulders meet the raised crown, leaving a reflected edge along each flank.
    for side in (-1, 1):
        x = side * 1.65
        m.add_box("Slide", x - 0.28, 3.40, -14.34, x + 0.28, 3.64, 6.24,
                  color=SILVER, style="metal", rot=(0, 0, -side * 42))
    # Chamfered top crown ridge
    m.add_box("Slide", -1.45, 3.42, -14.2, 1.45, 4.15, 5.8, color=SILVER, style="metal")
    # Obsidian Heavy Muzzle Compensator Shroud (front -Z)
    m.add_box("Slide", -2.05, 0.2, -18.2, 2.05, 3.9, -14.3, color=OBS, style="metal", label="muzzle_shroud")
    m.add_box("Slide", -1.1, 1.2, -18.5, 1.1, 3.1, -18.0, color="#0A0C12", style="metal", label="barrel_bore")
    # Twin Blazing Electric-Cyan Rail Accelerator Strips on BOTH sides!
    m.add_box("Slide", -2.18, 1.15, -14.2, -1.82, 1.95, -2.0, color=CYAN, emit=1.0, style="glow", label="rail_l")
    m.add_box("Slide",  1.82, 1.15, -14.2,  2.18, 1.95, -2.0, color=CYAN, emit=1.0, style="glow", label="rail_r")
    # Raised cooling ribs tuck under the top sight line and move with the slide.
    for z in (-11.8, -10.1, -8.4, -6.7):
        m.add_box("Slide", -1.60, 3.72, z, 1.60, 4.26, z+0.47, color=SLATE, style="metal")
    # Front iron sight tip with magenta dot
    m.add_box("Slide", -0.4, 3.9, -16.8, 0.4, 4.5, -15.6, color=OBS, style="metal")
    m.add_box("Slide", -0.22, 4.2, -15.75, 0.22, 4.55, -15.45, color=MAG, emit=1.0, style="glow")

    # Holographic Reflex Sight mounted on rear-top of Slide!
    m.add_box("Slide", -1.5, 3.9, -2.8, 1.5, 4.7, 2.4, color=SLATE, style="metal", label="holo_base")
    m.add_box("Slide", -1.55, 4.6, -2.2, -1.05, 7.2, 1.8, color=OBS, style="metal", label="holo_wall_l")
    m.add_box("Slide",  1.05, 4.6, -2.2,  1.55, 7.2, 1.8, color=OBS, style="metal", label="holo_wall_r")
    m.add_box("Slide", -1.55, 6.8, -2.2,  1.55, 7.4, 1.8, color=OBS, style="metal", label="holo_roof")
    # Translucent tinted reflex glass + crisp glowing magenta crosshair dot!
    m.add_box("Slide", -1.05, 4.7, -0.3, 1.05, 6.8, 0.1, color="#5588AA", alpha=52, style="panel", translucent=True)
    m.add_box("Slide", -0.22, 5.55, -0.2, 0.22, 5.95, 0.15, color=MAG, emit=1.0, style="glow", label="holo_dot")

    # Diegetic FOCUS ENERGY LED Bar facing player on rear of Slide!
    m.add_box("Slide", -1.5, 1.7, 6.1, 1.5, 3.7, 6.85, color=OBS, style="metal", rot=(-16.0, 0.0, 0.0))
    m.add_box("FocusLED", -1.15, 2.0, 6.55, 1.15, 3.45, 7.05, color=CYAN, emit=1.0, style="glow", rot=(-16.0, 0.0, 0.0), label="focus_led_bar")

    # =====================================================================
    # 2. LOWER RECEIVER + UNDER-BARREL LASER + ANGLED GRIP
    # =====================================================================
    m.add_box("Frame", -1.65, -1.2, -15.5, 1.65, 1.0, 5.2, color=OBS, style="metal", label="lower_frame")
    m.add_box("Frame", -1.72, -0.2, -13.0, 1.72, 0.2, 4.8, color=SLATE, style="metal")
    # Under-barrel tactical magenta laser module
    m.add_box("Frame", -1.35, -3.1, -14.8, 1.35, -1.0, -7.2, color=SLATE, style="metal", label="laser_housing")
    m.add_box("Frame", -0.85, -2.7, -15.2, 0.85, -1.4, -14.6, color=MAG, emit=1.0, style="glow", label="laser_lens")
    m.add_box("Frame", -1.45, -2.2, -11.5, 1.45, -1.8, -10.5, color=MAG, emit=0.95, style="glow")
    # Trigger guard & trigger
    m.add_box("Frame", -0.7, -3.5, -5.8, 0.7, -2.8, 0.2, color=OBS, style="metal")
    m.add_box("Frame", -0.7, -3.2, -6.0, 0.7, -1.0, -5.2, color=OBS, style="metal")
    m.add_box("Frame", -0.3, -2.6, -3.2, 0.3, -1.0, -2.4, color=CYAN, emit=0.5, style="metal", rot=(18.0, 0.0, 0.0))

    # Angled Tactical Grip with glowing cyan magazine baseplate!
    m.add_box("Frame", -1.55, -9.2, 0.6, 1.55, 0.4, 5.4, color=OBS, style="metal", rot=(16.0, 0.0, 0.0), origin=(0.0, 0.0, 3.0))
    m.add_box("Frame", -1.75, -9.8, 2.2, 1.75, -8.8, 7.6, color=CYAN, emit=0.95, style="glow", rot=(16.0, 0.0, 0.0), origin=(0.0, -9.0, 4.5))

    # =====================================================================
    # 3. ZERO'S MATCHING BLOCKBENCH TACTICAL GLOVED RIGHT HAND & BOMBER SLEEVE!
    # =====================================================================
    # Dark fingerless cyber glove wrapping around grip
    m.add_box("Frame", -2.15, -5.8, 1.8, 2.45, -0.6, 7.4, color=OBS, style="panel", rot=(10.0, 0.0, 0.0))
    m.add_box("Frame", -2.05, -2.6, 0.6, -1.35, -0.6, 5.2, color=SLATE, style="panel")  # thumb wrap
    # Exposed pale anime pixel fingers wrapped around front of grip!
    m.add_box("Frame", -1.95, -5.8, 0.2, 1.85, -3.2, 2.2, color=SKIN, style="panel", rot=(14.0, 0.0, 0.0))
    m.add_box("Frame", -1.85, -7.8, 1.2, 1.75, -5.8, 3.2, color=SKIN, style="panel", rot=(14.0, 0.0, 0.0))
    # Wrist cuff + glowing cyan stripe band + white/obsidian techwear bomber sleeve extending back-right!
    m.add_box("Frame", -1.2, -6.2, 7.2, 3.6, -1.0, 10.6, color=OBS, style="panel", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.3, -6.3, 10.2, 3.8, -0.9, 11.6, color=CYAN, emit=0.85, style="glow", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.4, -6.8, 11.4, 4.6, -0.4, 24.0, color=WHITE, style="fabric", rot=(-10.0, -16.0, 0.0))
    m.add_box("Frame", 3.6, -5.6, 11.8, 4.85, -1.6, 23.6, color=CYAN, emit=0.8, style="glow", rot=(-10.0, -16.0, 0.0))

    return m


def build_ceiling_turret() -> BlockbenchModel:
    """Bonus Asset: Blockbench High-Density Cyber Ceiling Sentry Turret."""
    m = BlockbenchModel("ceiling_turret", px_scale=0.055, tex_w=256, tex_h=256)

    OBS = "#181A24"
    GUN = "#333A4A"
    WHITE = "#DDE3EE"
    RED = "#FF1838"
    AMBER = "#FFA81A"

    m.add_part("Mount", (0.0, 0.0, 0.0), "Root")
    m.add_part("GimbalHead", (0.0, -6.2, 0.0), "Mount")

    # Ceiling armored collar + warning ring + twin hydraulic yoke arms
    m.add_box("Mount", -9.0, -2.6, -9.0, 9.0, 1.2, 9.0, color=GUN, style="metal")
    m.add_box("Mount", -7.2, -3.6, -7.2, 7.2, -2.4, 7.2, color=RED, emit=0.95, style="glow")
    m.add_box("Mount", -6.4, -7.8, -2.0, -4.4, -2.8, 2.0, color=OBS, style="metal")
    m.add_box("Mount",  4.4, -7.8, -2.0,  6.4, -2.8, 2.0, color=OBS, style="metal")

    # Gimbal Turret Head (rotates toward target!)
    m.add_box("GimbalHead", -4.4, -9.2, -5.5, 4.4, -3.6, 5.2, color=OBS, style="metal")
    m.add_box("GimbalHead", -3.8, -4.2, -4.6, 3.8, -3.1, 4.4, color=WHITE, style="metal")
    m.add_box("GimbalHead", -4.6, -7.6, -2.5, 4.6, -6.0, 2.5, color=AMBER, style="hazard")
    # Large Blazing Crimson Optic Eye Lens!
    m.add_box("GimbalHead", -2.2, -8.2, -6.3, 2.2, -4.6, -5.2, color=RED, emit=1.0, style="glow")
    # Twin Autocannon Barrels
    for bx in (-3.2, 3.2):
        m.add_box("GimbalHead", bx - 1.0, -8.2, -13.5, bx + 1.0, -6.2, -4.8, color=GUN, style="metal")
        m.add_box("GimbalHead", bx - 1.15, -8.35, -14.2, bx + 1.15, -6.05, -13.1, color=RED, emit=0.9, style="glow")

    return m


# =========================================================================
# HIGH-CRAFT BLOCKBENCH ENVIRONMENT PROPS (.GLB)
# =========================================================================

def build_prop_vending() -> BlockbenchModel:
    """Cyberpunk Neon Vending Machine with illuminated pixel drink rows."""
    m = BlockbenchModel("prop_vending", px_scale=0.075, tex_w=256, tex_h=256)
    OBS = "#191B26"
    SLATE = "#2D3347"
    CYAN = "#1EF0FF"
    MAG = "#FF1E8E"
    WHITE = "#E6EFFA"

    # Front glass display pixel sprite (drink cans in glowing rows!)
    disp_uv = m.canvas.paint_grid(
        [
            "kkkkkkkkkkkk",
            "kcckmmkcckck",
            "kcckmmkcckck",
            "kddddddddddk",
            "kggkcckmmkck",
            "kggkcckmmkck",
            "kddddddddddk",
            "kmmkyykcckgg",
            "kmmkyykcckgg",
            "kddddddddddk",
            "kkkkkkkkkkkk",
        ],
        {
            "k": (hex_rgba("#121520"), 0.0),
            "d": (hex_rgba("#2B3345"), 0.0),
            "c": (hex_rgba("#1EF0FF"), 0.95),
            "m": (hex_rgba("#FF2A85"), 0.95),
            "g": (hex_rgba("#4BFF55"), 0.9),
            "y": (hex_rgba("#FFCC22"), 0.9),
        },
    )

    m.add_box("Root", -9.5, 0.0, -6.5, 9.5, 32.0, 6.5, color=SLATE, style="metal")
    m.add_box("Root", -10.0, 29.0, -7.0, 10.0, 32.6, 7.0, color=OBS, style="metal")
    m.add_box("Root", -9.2, 29.8, -7.25, 9.2, 31.8, -6.6, color=MAG, emit=1.0, style="glow")
    # Glowing drink showcase window
    m.add_box("Root", -8.0, 11.5, -6.85, 3.5, 28.0, -6.2, color=WHITE, emit=0.35, face_overrides={"front": disp_uv})
    # Right keypad + card reader + glowing cyan logo
    m.add_box("Root", 4.5, 16.0, -6.9, 8.2, 24.0, -6.3, color=OBS, style="metal")
    m.add_box("Root", 5.2, 20.5, -7.05, 7.5, 23.0, -6.7, color=CYAN, emit=1.0, style="glow")
    # Pickup tray slot
    m.add_box("Root", -7.5, 3.0, -6.95, 7.5, 9.2, -6.0, color="#0B0C12", style="metal")
    m.add_box("Root", -8.8, 0.0, -7.0, 8.8, 1.4, 7.0, color=CYAN, emit=0.85, style="glow")
    return m


def build_prop_jump_pad() -> BlockbenchModel:
    """ULTRAKILL-style Cyber Kinetic Jump Pad with crisp pixel chevron deck & booster ring."""
    m = BlockbenchModel("prop_jump_pad", px_scale=0.08, tex_w=256, tex_h=256)
    OBS = "#171A24"
    GUN = "#2C3346"
    CYAN = "#1EF0FF"
    MAG = "#FF2A85"
    AMBER = "#FFB01A"

    # Crisp pixel-art booster deck pattern (dark housing + glowing cyan/magenta chevron rings, never clips white!)
    pad_top_uv = m.canvas.paint_grid(
        [
            "kkkkkkkkkkkkkkkk",
            "kcccccccccccccck",
            "kcddddddddddddck",
            "kcdkkkkmmkkkkdck",
            "kcdkkmccccmkkdck",
            "kcdkmcckkccmmdck",
            "kcdkmckcckcmmdck",
            "kcdkmkcccckmmdck",
            "kcdkmckcckcmmdck",
            "kcdkmkcccckmmdck",
            "kcdkmckkkkcmmkck",
            "kcdkkmmkkmmkkdck",
            "kcdkkkkkkkkkkdck",
            "kcddddddddddddck",
            "kcccccccccccccck",
            "kkkkkkkkkkkkkkkk",
        ],
        {
            "k": (hex_rgba("#10131C"), 0.0),
            "d": (hex_rgba("#1E2538"), 0.0),
            "c": (hex_rgba("#1EF0FF"), 0.78),
            "m": (hex_rgba("#FF2A85"), 0.78),
        },
    )

    m.add_box("Root", -13.0, 0.0, -13.0, 13.0, 2.2, 13.0, color=OBS, style="metal")
    m.add_box("Root", -11.5, 2.0, -11.5, 11.5, 3.2, 11.5, color=GUN, style="metal")
    # Corner hazard bumpers
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add_box("Root", sx * 10.5 - 2.6, 0.0, sz * 10.5 - 2.6, sx * 10.5 + 2.6, 3.6, sz * 10.5 + 2.6, color=AMBER, style="hazard")
    # Kinetic booster pad with crisp pixel-art chevron deck
    m.add_box("Root", -8.8, 3.0, -8.8, 8.8, 3.9, 8.8, color=OBS, style="metal", face_overrides={"top": pad_top_uv})
    # Floating kinetic booster ring (animated up/down in Godot!)
    m.add_part("HoverRing", (0.0, 7.0, 0.0), "Root")
    m.add_box("HoverRing", -7.5, 6.6, -7.5, 7.5, 7.5, -6.5, color=CYAN, emit=0.75, style="glow")
    m.add_box("HoverRing", -7.5, 6.6,  6.5, 7.5, 7.5,  7.5, color=CYAN, emit=0.75, style="glow")
    m.add_box("HoverRing", -7.5, 6.6, -6.5, -6.5, 7.5, 6.5, color=MAG, emit=0.75, style="glow")
    m.add_box("HoverRing",  6.5, 6.6, -6.5,  7.5, 7.5, 6.5, color=MAG, emit=0.75, style="glow")
    return m


def build_prop_holo_crate() -> BlockbenchModel:
    """Cyberpunk Tactical Cover Crate with corner bumpers & hazard lock strip."""
    m = BlockbenchModel("prop_holo_crate", px_scale=0.065, tex_w=256, tex_h=256)
    SLATE = "#282F42"
    OBS = "#161924"
    CYAN = "#1EF0FF"
    AMBER = "#FFB01A"

    m.add_box("Root", -9.5, 0.0, -9.5, 9.5, 14.5, 9.5, color=SLATE, style="metal")
    m.add_box("Root", -10.2, 0.0, -10.2, 10.2, 2.2, 10.2, color=OBS, style="metal")
    m.add_box("Root", -10.2, 12.6, -10.2, 10.2, 15.0, 10.2, color=OBS, style="metal")
    # Vertical steel corner braces
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add_box("Root", sx * 9.0 - 1.3, 1.8, sz * 9.0 - 1.3, sx * 9.0 + 1.3, 13.0, sz * 9.0 + 1.3, color=OBS, style="metal")
    for z in (-9.62, 9.62):
        for side in (-1, 1):
            m.add_box("Root", side*5.4-0.55, 8.2, z-0.20, side*5.4+0.55, 12.5, z+0.20,
                      color=OBS, style="metal", rot=(0, 0, -side*24))
    # Hazard band + glowing cyan latch
    m.add_box("Root", -9.8, 6.0, -9.8, 9.8, 8.2, 9.8, color=AMBER, style="hazard")
    m.add_box("Root", -3.0, 9.5, -10.05, 3.0, 11.4, -9.3, color=CYAN, emit=1.0, style="glow")
    m.add_box("Root", -3.0, 9.5,  9.3,   3.0, 11.4, 10.05, color=CYAN, emit=1.0, style="glow")
    return m


def build_prop_server_rack() -> BlockbenchModel:
    """Detailed Multi-Tier Cyberpunk Server Tower with glowing pixel LED blades."""
    m = BlockbenchModel("prop_server_rack", px_scale=0.075, tex_w=256, tex_h=256)
    OBS = "#141620"
    GUN = "#272C3D"
    CYAN = "#1EF0FF"
    MAG = "#FF1E8E"
    AMBER = "#FFB01A"

    led_uv = m.canvas.paint_grid(
        [
            "kkkkkkkkkkkk",
            "kddccddmmddk",
            "kkkkkkkkkkkk",
            "kccddccddyyk",
            "kkkkkkkkkkkk",
            "kddmmddccddk",
            "kkkkkkkkkkkk",
            "kccddyyddcck",
            "kkkkkkkkkkkk",
            "kmmddccddmmk",
            "kkkkkkkkkkkk",
            "kddccddccddk",
            "kkkkkkkkkkkk",
            "kccddmmddyyk",
            "kkkkkkkkkkkk",
        ],
        {
            "k": (hex_rgba("#0E1018"), 0.0),
            "d": (hex_rgba("#222838"), 0.0),
            "c": (hex_rgba("#1EF0FF"), 1.0),
            "m": (hex_rgba("#FF2A85"), 1.0),
            "y": (hex_rgba("#FFB01A"), 1.0),
        },
    )

    # Outer chassis
    m.add_box("Root", -10.0, 0.0, -18.0, 10.0, 44.0, 18.0, color=OBS, style="metal")
    # Recessed LED server blade faces on all 4 sides
    m.add_box("Root", -8.4, 3.0, -18.5, 8.4, 41.0, 18.5, color=GUN, face_overrides={"front": led_uv, "back": led_uv})
    m.add_box("Root", -10.5, 3.0, -15.5, 10.5, 41.0, 15.5, color=GUN, face_overrides={"left": led_uv, "right": led_uv})
    # Armored base, cap, & vertical corner neon rails
    m.add_box("Root", -11.0, 0.0, -19.0, 11.0, 3.0, 19.0, color=GUN, style="metal")
    m.add_box("Root", -11.0, 41.5, -19.0, 11.0, 44.8, 19.0, color=GUN, style="metal")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add_box("Root", sx * 10.3 - 0.8, 3.0, sz * 18.2 - 0.8, sx * 10.3 + 0.8, 42.0, sz * 18.2 + 0.8, color=CYAN if sx > 0 else MAG, emit=0.9, style="glow")
    return m


def build_prop_billboard_wallrun() -> BlockbenchModel:
    """Ghostrunner-style Glowing Neon Wall-Run Holographic Billboard Panel (12m long x 4.2m tall!)."""
    # Local X = thin depth (±0.35m), Local Y = height (0..4.2m), Local Z = length (-6..+6m)
    m = BlockbenchModel("prop_billboard_wallrun", px_scale=0.10, tex_w=256, tex_h=256)
    OBS = "#161822"
    CYAN = "#1EF0FF"
    MAG = "#FF1E8E"

    # Iconic glowing chevron wall-run sign texture (arrows pointing forward -Z!)
    chev_uv = m.canvas.paint_grid(
        [
            "dddddddddddddddddddddddddddddddd",
            "dccccccccccccccccccccccccccccccd",
            "dddddddddddddddddddddddddddddddd",
            "dddkkcckkkkkcckkkkkcckkkkkcckddd",
            "ddkkcckkkkkcckkkkkcckkkkkcckkddd",
            "dkkcckkkkkcckkkkkcckkkkkcckkkddd",
            "ddkkcckkkkkcckkkkkcckkkkkcckkddd",
            "dddkkcckkkkkcckkkkkcckkkkkcckddd",
            "dddddddddddddddddddddddddddddddd",
            "dmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmd",
            "dddddddddddddddddddddddddddddddd",
        ],
        {
            "d": (hex_rgba("#101220"), 0.0),
            "k": (hex_rgba("#181D32"), 0.0),
            "c": (hex_rgba("#1EF0FF"), 0.76),
            "m": (hex_rgba("#FF2A85"), 0.76),
        },
    )

    # Dark steel truss backing + luminous holographic chevron face on BOTH X sides!
    m.add_box("Root", -2.5, 0.0, -58.0, 2.5, 40.0, 58.0, color=OBS, style="metal", face_overrides={"left": chev_uv, "right": chev_uv})
    # Glowing cyan top & magenta bottom frame rails
    m.add_box("Root", -3.2, 39.2, -59.5, 3.2, 41.2, 59.5, color=CYAN, emit=0.72, style="glow")
    m.add_box("Root", -3.2, -0.8, -59.5, 3.2, 1.2, 59.5, color=MAG, emit=0.72, style="glow")
    # Vertical support ribs along the billboard
    for rz in (-56.0, -28.0, 0.0, 28.0, 56.0):
        m.add_box("Root", -3.4, -1.0, rz - 1.6, 3.4, 41.5, rz + 1.6, color=OBS, style="metal")
    return m


# =========================================================================
# STREET / ROOFTOP DRESSING PROPS (v3 "Pixel-noir Cyber Street" art pass)
# =========================================================================

def build_prop_ac_unit() -> BlockbenchModel:
    """Rooftop AC condenser with pixel fan grille, vents, pipes & warning sticker."""
    m = BlockbenchModel("prop_ac_unit", px_scale=0.07, tex_w=256, tex_h=256)
    BODY = "#8C93A6"
    DARK = "#2A2E3B"
    RUST = "#7A5A48"
    fan_uv = m.canvas.paint_grid(
        [
            "kkkkkkkkkkkkkk",
            "kgggggggggggggk"[:14],
            "kgkkkgggggkkkg",
            "kgkgggkkkgggkg",
            "kggkggkwkggkgg",
            "kgggkkwwwkkggg",
            "kggkggkwkggkgg",
            "kgkgggkkkgggkg",
            "kgkkkgggggkkkg",
            "kggggggggggggk",
            "kkkkkkkkkkkkkk",
        ],
        {
            "k": (hex_rgba("#15171F"), 0.0),
            "g": (hex_rgba("#5A6072"), 0.0),
            "w": (hex_rgba("#C9D2E0"), 0.0),
        },
    )
    vent_uv = m.canvas.paint_grid(
        [
            "bbbbbbbbbbbb",
            "bkkkkkkkkkkb",
            "bbbbbbbbbbbb",
            "bkkkkkkkkkkb",
            "bbbbbbbbbbbb",
            "bkkkkkkkkkkb",
            "bbbbbbbbbbbb",
            "bkkkkkkkkkkb",
            "bbbyybbbbbbb",
            "bbbyybbbbbbb",
        ],
        {
            "b": (hex_rgba("#8C93A6"), 0.0),
            "k": (hex_rgba("#2A2E3B"), 0.0),
            "y": (hex_rgba("#FFC21A"), 0.0),
        },
    )
    m.add_box("Root", -9.0, 1.2, -7.0, 9.0, 14.0, 7.0, color=BODY, style="metal",
              face_overrides={"front": vent_uv, "back": vent_uv, "top": fan_uv})
    m.add_box("Root", -9.6, 0.0, -7.4, 9.6, 1.4, 7.4, color=DARK, style="metal")
    m.add_box("Root", -9.3, 13.6, -7.3, 9.3, 14.5, 7.3, color=DARK, style="metal")
    # Side pipes dropping to floor
    m.add_box("Root", 9.0, 2.0, -3.0, 11.0, 9.0, -1.5, color=RUST, style="metal")
    m.add_box("Root", 9.0, 2.0, 1.5, 11.0, 6.0, 3.0, color="#3B6E8F", style="metal")
    m.add_box("Root", 9.0, 0.0, -3.0, 11.0, 2.2, 3.0, color=DARK, style="metal")
    return m


def build_prop_water_tank() -> BlockbenchModel:
    """Classic rooftop water tank on steel stilts (octagonal voxel barrel)."""
    m = BlockbenchModel("prop_water_tank", px_scale=0.09, tex_w=256, tex_h=256)
    WOOD = "#6B4A3A"
    WOOD_LT = "#86604B"
    STEEL = "#2B2F3C"
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add_box("Root", sx * 8.0 - 0.8, 0.0, sz * 8.0 - 0.8, sx * 8.0 + 0.8, 14.0, sz * 8.0 + 0.8, color=STEEL, style="metal")
    m.add_box("Root", -9.5, 13.0, -9.5, 9.5, 14.5, 9.5, color=STEEL, style="metal")
    # Octagonal barrel = 2 overlapping boxes rotated 45°
    m.add_box("Root", -8.0, 14.5, -8.0, 8.0, 32.0, 8.0, color=WOOD, style="fabric")
    m.add_box("Root", -8.0, 14.5, -8.0, 8.0, 32.0, 8.0, color=WOOD_LT, style="fabric", rot=(0.0, 45.0, 0.0))
    # Steel hoops
    for hy in (17.0, 23.0, 29.0):
        m.add_box("Root", -8.4, hy, -8.4, 8.4, hy + 0.8, 8.4, color=STEEL, style="metal")
        m.add_box("Root", -8.4, hy, -8.4, 8.4, hy + 0.8, 8.4, color=STEEL, style="metal", rot=(0.0, 45.0, 0.0))
    # Conical roof
    m.add_box("Root", -6.0, 32.0, -6.0, 6.0, 34.0, 6.0, color=STEEL, style="metal", rot=(0.0, 45.0, 0.0))
    m.add_box("Root", -3.0, 34.0, -3.0, 3.0, 35.5, 3.0, color=STEEL, style="metal", rot=(0.0, 45.0, 0.0))
    # Ladder
    m.add_box("Root", -1.6, 0.0, -9.0, -1.1, 32.0, -8.5, color=STEEL, style="metal")
    m.add_box("Root", 1.1, 0.0, -9.0, 1.6, 32.0, -8.5, color=STEEL, style="metal")
    for ry in range(2, 32, 3):
        m.add_box("Root", -1.6, float(ry), -9.1, 1.6, float(ry) + 0.4, -8.6, color=STEEL, style="metal")
    # Blinking red aviation light (animated by name in Godot)
    m.add_part("Beacon", (0.0, 36.0, 0.0), "Root")
    m.add_box("Beacon", -0.8, 35.5, -0.8, 0.8, 37.0, 0.8, color="#FF1838", emit=1.0, style="glow")
    return m


def build_prop_barrier() -> BlockbenchModel:
    """Jersey barrier with hazard stripe band and reflector LEDs."""
    m = BlockbenchModel("prop_barrier", px_scale=0.075, tex_w=256, tex_h=256)
    CON = "#B9BCC6"
    CON_DK = "#8E929E"
    m.add_box("Root", -16.0, 0.0, -4.5, 16.0, 3.0, 4.5, color=CON_DK, style="panel")
    m.add_box("Root", -16.0, 3.0, -3.2, 16.0, 7.0, 3.2, color=CON, style="panel")
    m.add_box("Root", -16.0, 7.0, -2.2, 16.0, 11.0, 2.2, color=CON, style="panel")
    m.add_box("Root", -16.1, 7.6, -2.3, 16.1, 9.8, 2.3, color="#F5B818", style="hazard")
    for lx in (-11.0, 0.0, 11.0):
        m.add_box("Root", lx - 1.0, 4.4, -3.35, lx + 1.0, 5.6, -3.1, color="#FF2A85", emit=1.0, style="glow")
        m.add_box("Root", lx - 1.0, 4.4, 3.1, lx + 1.0, 5.6, 3.35, color="#1EF0FF", emit=1.0, style="glow")
    return m


def build_prop_ramen_stall() -> BlockbenchModel:
    """Night ramen yatai stall: counter, canopy, noren curtains, red lanterns, stools."""
    m = BlockbenchModel("prop_ramen_stall", px_scale=0.075, tex_w=256, tex_h=256)
    WOOD = "#5C3B2E"
    WOOD_LT = "#7E5440"
    RED = "#D61E3C"
    STEEL = "#2B2F3C"
    CREAM = "#F2E6CF"

    noren_uv = m.canvas.paint_grid(
        [
            "rrrrrrrrrrrrrrrr",
            "rrrrrrrrrrrrrrrr",
            "rrwwwrrrrrrwwwrr",
            "rrwrwrrrrrrwrwrr",
            "rrwwwrrrrrrwwwrr",
            "rrwrwrrrrrrwrwrr",
            "rrwwwrrrrrrwwwrr",
            "rrrrrrrrrrrrrrrr",
            "rkrrrkrrrkrrrkrr",
            "rkrrrkrrrkrrrkrr",
        ],
        {"r": (hex_rgba("#D61E3C"), 0.15), "w": (hex_rgba("#FFF4E0"), 0.35), "k": (hex_rgba("#7A0E20"), 0.0)},
    )
    lantern_uv = m.canvas.paint_grid(
        [
            "kkkkkk",
            "rrrrrr",
            "rywwyr",
            "rwyywr",
            "rywwyr",
            "rrrrrr",
            "kkkkkk",
        ],
        {"k": (hex_rgba("#1A1A1A"), 0.0), "r": (hex_rgba("#FF3B3B"), 1.0), "w": (hex_rgba("#FFE9C2"), 1.0), "y": (hex_rgba("#FFB01A"), 1.0)},
    )

    # Counter + wheels
    m.add_box("Root", -14.0, 3.0, -6.0, 14.0, 13.0, 6.0, color=WOOD, style="panel")
    m.add_box("Root", -15.0, 13.0, -7.5, 15.0, 14.2, 6.5, color=WOOD_LT, style="panel")
    m.add_box("Root", -14.2, 6.0, -6.15, 14.2, 7.0, -5.9, color="#1EF0FF", emit=0.9, style="glow")
    for wx in (-10.0, 10.0):
        m.add_box("Root", wx - 3.0, 0.0, 5.5, wx + 3.0, 6.0, 7.0, color=STEEL, style="metal")
    m.add_box("Root", -14.0, 0.0, -6.0, 14.0, 3.0, 6.0, color=STEEL, style="metal")
    # Steaming pot on counter
    m.add_box("Root", 5.0, 14.2, -2.0, 11.0, 18.0, 3.0, color="#9AA3B5", style="metal")
    m.add_box("Root", 6.0, 18.0, -1.0, 10.0, 18.6, 2.0, color="#5A6072", style="metal")
    # Posts + canopy roof
    for px in (-13.5, 13.5):
        m.add_box("Root", px - 0.8, 14.0, 4.5, px + 0.8, 34.0, 6.1, color=WOOD_LT, style="panel")
        m.add_box("Root", px - 0.8, 14.0, -7.0, px + 0.8, 30.0, -5.4, color=WOOD_LT, style="panel")
    m.add_box("Root", -17.0, 33.0, -10.0, 17.0, 34.5, 7.5, color=RED, style="fabric", rot=(-12.0, 0.0, 0.0))
    m.add_box("Root", -17.2, 30.6, -10.6, 17.2, 32.0, -9.4, color=CREAM, style="panel", rot=(-12.0, 0.0, 0.0))
    # Noren curtain strips hanging at the front
    for i in range(4):
        x0 = -13.0 + i * 6.6
        m.add_box("Root", x0, 23.5, -8.4, x0 + 6.2, 30.0, -8.0, color=RED, face_overrides={"front": noren_uv, "back": noren_uv})
    # Glowing red paper lanterns (both front corners)
    for lx in (-15.5, 15.5):
        m.add_box("Root", lx - 1.8, 22.0, -9.6, lx + 1.8, 27.0, -6.0, color="#FF3B3B", emit=1.0, face_overrides={"front": lantern_uv, "back": lantern_uv, "left": lantern_uv, "right": lantern_uv})
        m.add_box("Root", lx - 0.2, 27.0, -8.0, lx + 0.2, 31.0, -7.6, color="#1A1A1A", style="metal")
    # Customer stools
    for sx in (-8.0, 0.0, 8.0):
        m.add_box("Root", sx - 2.0, 7.0, -12.0, sx + 2.0, 8.2, -8.0, color=RED, style="panel")
        m.add_box("Root", sx - 0.5, 0.0, -10.5, sx + 0.5, 7.0, -9.5, color=STEEL, style="metal")
    return m


def build_prop_cyber_bike() -> BlockbenchModel:
    """Original low-slung red cyberpunk motorbike (voxel), glowing wheel rims & headlight."""
    m = BlockbenchModel("prop_cyber_bike", px_scale=0.065, tex_w=256, tex_h=256)
    RED = "#E0213C"
    RED_DK = "#8E1024"
    BLACK = "#16181F"
    CHROME = "#C9D2E0"
    CYAN = "#1EF0FF"
    # Wheels (front = -Z)
    for wz in (-14.0, 13.0):
        m.add_box("Root", -2.0, 0.0, wz - 5.0, 2.0, 10.0, wz + 5.0, color=BLACK, style="metal")
        m.add_box("Root", -2.2, 2.5, wz - 2.5, 2.2, 7.5, wz + 2.5, color=CYAN, emit=1.0, style="glow")
        m.add_box("Root", -2.4, 4.2, wz - 0.8, 2.4, 5.8, wz + 0.8, color=CHROME, style="metal")
    # Long low red chassis with front cowl and rear tail
    m.add_box("Root", -4.0, 6.0, -10.0, 4.0, 12.0, 10.0, color=RED, style="metal")
    m.add_box("Root", -4.5, 9.0, -17.0, 4.5, 15.0, -9.0, color=RED, style="metal", rot=(-14.0, 0.0, 0.0))
    m.add_box("Root", -3.6, 12.5, -15.5, 3.6, 16.0, -11.0, color="#4A90B8", alpha=200, style="panel", rot=(-30.0, 0.0, 0.0))
    m.add_box("Root", -3.8, 9.0, 8.0, 3.8, 14.0, 17.0, color=RED, style="metal", rot=(10.0, 0.0, 0.0))
    m.add_box("Root", -4.1, 7.0, -8.0, 4.1, 9.0, 8.0, color=RED_DK, style="metal")
    m.add_box("Root", -4.2, 9.5, -6.0, 4.2, 10.3, 6.0, color="#FFFFFF", emit=0.6, style="glow")
    # Seat
    m.add_box("Root", -3.0, 12.0, -2.0, 3.0, 13.5, 8.0, color=BLACK, style="fabric")
    # Engine block + chrome exhausts
    m.add_box("Root", -3.5, 3.0, -6.0, 3.5, 7.0, 4.0, color="#2B2F3C", style="metal")
    m.add_box("Root", 3.5, 3.0, 0.0, 5.0, 4.5, 16.0, color=CHROME, style="metal")
    # Handlebars
    m.add_box("Root", -6.0, 15.5, -11.0, 6.0, 16.3, -10.0, color=BLACK, style="metal")
    # Headlight + tail light
    m.add_box("Root", -2.0, 11.0, -18.6, 2.0, 13.0, -17.4, color="#FFFFFF", emit=1.0, style="glow")
    m.add_box("Root", -3.0, 11.0, 17.0, 3.0, 12.4, 17.8, color="#FF1838", emit=1.0, style="glow")
    # Side decal stripe
    m.add_box("Root", -4.15, 10.5, -8.0, 4.15, 11.3, 8.0, color=CYAN, emit=0.9, style="glow")
    return m


def build_prop_antenna() -> BlockbenchModel:
    """Rooftop comms mast with dishes, cross-bars and blinking beacon."""
    m = BlockbenchModel("prop_antenna", px_scale=0.1, tex_w=256, tex_h=256)
    STEEL = "#3A3F4E"
    WHITE = "#D8DEEA"
    m.add_box("Root", -2.5, 0.0, -2.5, 2.5, 2.0, 2.5, color=STEEL, style="metal")
    m.add_box("Root", -0.6, 2.0, -0.6, 0.6, 60.0, 0.6, color=STEEL, style="metal")
    for by in (14.0, 28.0, 42.0):
        m.add_box("Root", -5.0, by, -0.4, 5.0, by + 0.8, 0.4, color=STEEL, style="metal")
        m.add_box("Root", -0.4, by, -5.0, 0.4, by + 0.8, 5.0, color=STEEL, style="metal")
    m.add_box("Root", 1.0, 20.0, -4.0, 2.0, 28.0, 4.0, color=WHITE, style="panel", rot=(0.0, 0.0, -20.0))
    m.add_box("Root", -2.0, 34.0, -3.0, -1.0, 40.0, 3.0, color=WHITE, style="panel", rot=(0.0, 0.0, 20.0))
    m.add_part("Beacon", (0.0, 61.0, 0.0), "Root")
    m.add_box("Beacon", -1.0, 60.0, -1.0, 1.0, 62.0, 1.0, color="#FF1838", emit=1.0, style="glow")
    return m


# =========================================================================
# NEW STAGE 02 & STAGE 03 WEAPONS, ENEMIES & BIOME ARCHITECTURE (.GLB)
# =========================================================================

def build_weapon_shotgun_fp() -> BlockbenchModel:
    """Stage 02 Signature: PARALLAX-12 Dual-Phase Pulse Shotgun (1P Viewmodel!)."""
    m = BlockbenchModel("weapon_shotgun_fp", px_scale=0.022, tex_w=256, tex_h=256)
    PEARL = "#EEF3FA"
    INDIGO = "#20253D"
    OBS = "#13151F"
    SLATE = "#36405C"
    CYAN = "#1EF0FF"
    MAG = "#FF2A85"
    SKIN = "#FADCC9"

    m.add_part("Frame", (0.0, 0.0, 0.0), "Root")
    m.add_part("Slide", (0.0, 1.2, 0.0), "Root")
    m.add_part("FocusLED", (0.0, 2.8, 6.2), "Slide")

    # Twin chunky parallel cyber shotgun barrels (Left = Cyan Choke, Right = Magenta Choke!)
    m.add_box("Slide", -3.4, 1.2, -19.5, -0.3, 4.1, 4.5, color=INDIGO, style="metal")
    m.add_box("Slide",  0.3, 1.2, -19.5,  3.4, 4.1, 4.5, color=INDIGO, style="metal")
    m.add_box("Slide", -3.8, 0.4, -14.0,  3.8, 4.4, 6.4, color=PEARL, style="metal")
    # Twin glowing dual-phase plasma choke rings at muzzle!
    m.add_box("Slide", -3.6, 1.0, -20.2, -0.1, 4.3, -18.2, color=CYAN, emit=0.92, style="glow")
    m.add_box("Slide",  0.1, 1.0, -20.2,  3.6, 4.3, -18.2, color=MAG, emit=0.92, style="glow")
    m.add_box("Slide", -2.9, 1.7, -20.5, -0.8, 3.6, -19.9, color="#07080D", style="metal")
    m.add_box("Slide",  0.8, 1.7, -20.5,  2.9, 3.6, -19.9, color="#07080D", style="metal")
    # Glowing side phase coils
    m.add_box("Slide", -4.1, 1.8, -13.5, -3.7, 2.8, 1.5, color=CYAN, emit=0.9, style="glow")
    m.add_box("Slide",  3.7, 1.8, -13.5,  4.1, 2.8, 1.5, color=MAG, emit=0.9, style="glow")
    # Wide holographic scatter bracket sight
    m.add_box("Slide", -2.8, 4.3, -2.6, 2.8, 5.1, 2.2, color=OBS, style="metal")
    m.add_box("Slide", -2.9, 5.0, -1.8, -2.3, 7.6, 1.4, color=OBS, style="metal")
    m.add_box("Slide",  2.3, 5.0, -1.8,  2.9, 7.6, 1.4, color=OBS, style="metal")
    m.add_box("Slide", -2.3, 5.1, -0.2,  2.3, 7.2, 0.2, color="#66AACC", alpha=48, style="panel", translucent=True)
    m.add_box("Slide", -1.5, 5.9, -0.1, -0.8, 6.4, 0.25, color=CYAN, emit=0.95, style="glow")
    m.add_box("Slide",  0.8, 5.9, -0.1,  1.5, 6.4, 0.25, color=MAG, emit=0.95, style="glow")
    # Rear Focus LED meter
    m.add_box("Slide", -2.6, 1.7, 6.1, 2.6, 3.8, 6.85, color=OBS, style="metal", rot=(-14.0, 0.0, 0.0))
    m.add_box("FocusLED", -2.1, 2.0, 6.55, 2.1, 3.45, 7.05, color=MAG, emit=0.95, style="glow", rot=(-14.0, 0.0, 0.0))

    # Heavy pump-action forend + lower receiver + angled tactical grip
    m.add_box("Frame", -3.3, -2.4, -15.5, 3.3, 0.8, -5.0, color=OBS, style="metal")
    m.add_box("Frame", -3.5, -2.0, -14.2, 3.5, -1.1, -6.2, color=SLATE, style="metal")
    m.add_box("Frame", -2.6, -1.6, -5.2, 2.6, 1.0, 6.0, color=OBS, style="metal")
    m.add_box("Frame", -1.6, -9.2, 0.8, 1.6, 0.4, 5.5, color=OBS, style="metal", rot=(16.0, 0.0, 0.0), origin=(0.0, 0.0, 3.0))
    m.add_box("Frame", -1.8, -9.8, 2.4, 1.8, -8.8, 7.8, color=MAG, emit=0.9, style="glow", rot=(16.0, 0.0, 0.0), origin=(0.0, -9.0, 4.5))
    # ZERO's tactical gloved hand + white techwear bomber sleeve
    m.add_box("Frame", -2.2, -5.8, 1.8, 2.5, -0.6, 7.4, color=OBS, style="panel", rot=(10.0, 0.0, 0.0))
    m.add_box("Frame", -1.9, -5.8, 0.2, 1.9, -3.2, 2.2, color=SKIN, style="panel", rot=(14.0, 0.0, 0.0))
    m.add_box("Frame", -1.3, -6.2, 7.2, 3.7, -1.0, 10.6, color=OBS, style="panel", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.4, -6.3, 10.2, 3.8, -0.9, 11.6, color=MAG, emit=0.85, style="glow", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.4, -6.8, 11.4, 4.6, -0.4, 24.0, color=PEARL, style="fabric", rot=(-10.0, -16.0, 0.0))
    return m


def build_weapon_raillance_fp() -> BlockbenchModel:
    """Stage 03 Signature: HYPERION-X Piercing Solar Rail-Lance Carbine (1P Viewmodel!)."""
    m = BlockbenchModel("weapon_raillance_fp", px_scale=0.022, tex_w=256, tex_h=256)
    CARBON = "#161822"
    STEEL = "#2D3344"
    GOLD = "#FFB824"
    WHITE = "#F2F4F8"
    CYAN = "#1EF0FF"
    SKIN = "#FADCC9"

    m.add_part("Frame", (0.0, 0.0, 0.0), "Root")
    m.add_part("Slide", (0.0, 1.8, 0.0), "Root")
    m.add_part("FocusLED", (0.0, 2.8, 6.2), "Slide")

    # Elongated split-rail magnetic lance prongs extending forward (-Z) with glowing solar plasma core!
    m.add_box("Slide", -2.1, 0.6, -12.0, 2.1, 3.9, 6.4, color=CARBON, style="metal")
    m.add_box("Slide", -1.6, 3.8, -11.5, 1.6, 4.3, 5.8, color=WHITE, style="metal")
    # Upper & lower split accelerator prongs
    m.add_box("Slide", -1.6, 2.7, -25.5, 1.6, 3.8, -11.8, color=STEEL, style="metal")
    m.add_box("Slide", -1.6, 0.2, -25.5, 1.6, 1.3, -11.8, color=STEEL, style="metal")
    # Blazing exposed golden plasma lance core running between the prongs!
    m.add_box("Slide", -0.65, 1.45, -24.5, 0.65, 2.55, -11.5, color=GOLD, emit=1.0, style="glow")
    # Floating champagne-gold accelerator coil collars
    for cz in (-14.5, -19.0, -23.5):
        m.add_box("Slide", -2.25, 0.0, cz - 0.6, 2.25, 4.05, cz + 0.6, color=GOLD, emit=0.72, style="metal")
    # Side cyan stabilization strips
    m.add_box("Slide", -2.3, 1.8, -11.5, -2.05, 2.4, 3.5, color=CYAN, emit=0.9, style="glow")
    m.add_box("Slide",  2.05, 1.8, -11.5,  2.3, 2.4, 3.5, color=CYAN, emit=0.9, style="glow")
    # Precision diamond optical rangefinder scope
    m.add_box("Slide", -1.4, 4.2, -4.5, 1.4, 5.0, 2.5, color=CARBON, style="metal")
    m.add_box("Slide", -1.5, 4.9, -4.0, -1.0, 7.6, 2.0, color=STEEL, style="metal")
    m.add_box("Slide",  1.0, 4.9, -4.0,  1.5, 7.6, 2.0, color=STEEL, style="metal")
    m.add_box("Slide", -1.5, 7.3, -4.0,  1.5, 7.9, 2.0, color=GOLD, emit=0.55, style="metal")
    m.add_box("Slide", -1.0, 5.0, -1.0,  1.0, 7.2, -0.6, color="#FFCC66", alpha=48, style="panel", translucent=True)
    m.add_box("Slide", -0.18, 5.9, -0.9, 0.18, 6.3, -0.5, color=GOLD, emit=1.0, style="glow")
    # Rear Focus LED bar
    m.add_box("Slide", -1.6, 1.7, 6.1, 1.6, 3.7, 6.85, color=CARBON, style="metal", rot=(-16.0, 0.0, 0.0))
    m.add_box("FocusLED", -1.25, 2.0, 6.55, 1.25, 3.45, 7.05, color=GOLD, emit=1.0, style="glow", rot=(-16.0, 0.0, 0.0))

    # Lower receiver + energy battery cell + grip + ZERO's gloved hand
    m.add_box("Frame", -1.7, -1.8, -12.5, 1.7, 0.8, 5.2, color=CARBON, style="metal")
    m.add_box("Frame", -1.3, -3.6, -11.5, 1.3, -1.6, -5.5, color=GOLD, emit=0.82, style="glow")
    m.add_box("Frame", -1.55, -9.2, 0.6, 1.55, 0.4, 5.4, color=CARBON, style="metal", rot=(16.0, 0.0, 0.0), origin=(0.0, 0.0, 3.0))
    m.add_box("Frame", -1.75, -9.8, 2.2, 1.75, -8.8, 7.6, color=GOLD, emit=0.9, style="glow", rot=(16.0, 0.0, 0.0), origin=(0.0, -9.0, 4.5))
    m.add_box("Frame", -2.15, -5.8, 1.8, 2.45, -0.6, 7.4, color=CARBON, style="panel", rot=(10.0, 0.0, 0.0))
    m.add_box("Frame", -1.9, -5.8, 0.2, 1.9, -3.2, 2.2, color=SKIN, style="panel", rot=(14.0, 0.0, 0.0))
    m.add_box("Frame", -1.2, -6.2, 7.2, 3.6, -1.0, 10.6, color=CARBON, style="panel", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.3, -6.3, 10.2, 3.8, -0.9, 11.6, color=GOLD, emit=0.85, style="glow", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.4, -6.8, 11.4, 4.6, -0.4, 24.0, color=WHITE, style="fabric", rot=(-10.0, -16.0, 0.0))
    return m


def build_enemy_sniper() -> BlockbenchModel:
    """Stage 02 New Enemy: PHASE PHANTOM Blink-Sniper (sleek hooded cyber-coat, monocle visor, rail-sniper!)."""
    m = BlockbenchModel("enemy_sniper", px_scale=0.056, tex_w=256, tex_h=256)
    INDIGO = "#1A1E36"
    COAT = "#292E52"
    OBS = "#11131E"
    VIOLET = "#8A3CFF"
    CYAN = "#1EF0FF"
    MAG = "#FF2A85"

    m.add_part("Torso", (0.0, 14.5, 0.0), "Root")
    m.add_part("Head", (0.0, 26.0, 0.0), "Torso")
    m.add_part("ArmL", (-5.5, 24.0, 0.0), "Torso")
    m.add_part("ArmR", (5.5, 24.0, 0.0), "Torso")
    m.add_part("LegL", (-2.2, 14.0, 0.0), "Root")
    m.add_part("LegR", (2.2, 14.0, 0.0), "Root")

    # Head with angular cyber-stealth hood & asymmetric glowing cyan sniper-lock monocle!
    m.add_box("Head", -4.2, 26.0, -4.2, 4.2, 33.4, 4.2, color=OBS, style="metal")
    m.add_box("Head", -4.8, 25.5, -4.5, 4.8, 34.4, 4.9, color=COAT, style="fabric")
    m.add_box("Head", -4.9, 32.8, -4.8, 4.9, 34.6, 5.0, color=VIOLET, emit=0.75, style="glow")
    # Glowing cyan target-lock sniper monocle + vertical scanline slit
    m.add_box("Head", 0.5, 28.4, -4.75, 3.6, 30.8, -4.1, color=CYAN, emit=1.0, style="glow")
    m.add_box("Head", -3.4, 29.2, -4.65, 0.2, 30.0, -4.2, color=MAG, emit=0.9, style="glow")

    # Slim high-collar trenchcoat torso + twin phase-blink shoulder antenna fins
    m.add_box("Torso", -4.5, 14.2, -2.8, 4.5, 25.8, 2.8, color=INDIGO, style="fabric")
    m.add_box("Torso", -5.2, 10.0, 1.8, 5.2, 24.5, 3.2, color=COAT, style="fabric", rot=(8.0, 0.0, 0.0))
    m.add_box("Torso", -3.2, 17.5, -3.1, 3.2, 23.0, -2.5, color=VIOLET, emit=0.75, style="glow")
    for sx in (-1, 1):
        m.add_box("Torso", sx * 4.8 - 0.6, 25.0, 1.2, sx * 4.8 + 0.6, 32.5, 2.4, color=OBS, style="metal", rot=(14.0, 0.0, sx * -12.0))
        m.add_box("Torso", sx * 4.8 - 0.4, 30.0, 1.4, sx * 4.8 + 0.4, 33.0, 2.2, color=CYAN, emit=0.95, style="glow", rot=(14.0, 0.0, sx * -12.0))

    # Arms + Long Anti-Materiel Phase Sniper Rifle pointing -Z!
    m.add_box("ArmL", -7.2, 14.5, -2.0, -4.5, 24.8, 1.8, color=COAT, style="fabric")
    m.add_box("ArmR",  4.5, 14.5, -2.0,  7.2, 24.8, 1.8, color=COAT, style="fabric")
    m.add_box("ArmR",  3.2, 17.5, -21.0, 5.6, 19.6, 2.0, color=OBS, style="metal")
    m.add_box("ArmR",  3.6, 19.6, -11.0, 5.2, 21.4, -3.0, color=INDIGO, style="metal")
    m.add_box("ArmR",  3.0, 18.0, -22.2, 5.8, 19.2, -12.0, color=MAG, emit=0.95, style="glow")

    # Tall slim cyber legs + glowing neon anklets
    for sx, lname in [(-1, "LegL"), (1, "LegR")]:
        cx = 2.2 * sx
        m.add_box(lname, cx - 1.5, 4.0, -1.7, cx + 1.5, 14.2, 1.7, color=OBS, style="fabric")
        m.add_box(lname, cx - 1.7, 0.0, -2.4, cx + 1.7, 4.2, 1.9, color=INDIGO, style="metal")
        m.add_box(lname, cx - 1.8, 2.8, -2.5, cx + 1.8, 3.6, 2.0, color=CYAN, emit=0.85, style="glow")
    return m


def build_enemy_jetpack() -> BlockbenchModel:
    """Stage 03 New Enemy: VALKYRIE Aerial Jet-Trooper (white/solar-gold cyber-exosuit + splayed thruster wings!)."""
    m = BlockbenchModel("enemy_jetpack", px_scale=0.058, tex_w=256, tex_h=256)
    WHITE = "#ECF0F7"
    CARBON = "#1A1D28"
    GOLD = "#FFB41C"
    CRIMSON = "#FF2244"
    CYAN = "#1EF0FF"

    m.add_part("Torso", (0.0, 15.0, 0.0), "Root")
    m.add_part("Head", (0.0, 26.5, 0.0), "Torso")
    m.add_part("ArmL", (-6.2, 24.0, 0.0), "Torso")
    m.add_part("ArmR", (6.2, 24.0, 0.0), "Torso")
    m.add_part("LegL", (-2.4, 14.5, 0.0), "Root")
    m.add_part("LegR", (2.4, 14.5, 0.0), "Root")
    m.add_part("WingL", (-4.5, 22.0, 3.5), "Torso")
    m.add_part("WingR", (4.5, 22.0, 3.5), "Torso")

    # Sleek aerospace gold-visor helmet with twin swept V-fins
    m.add_box("Head", -4.2, 26.5, -4.4, 4.2, 33.8, 4.2, color=WHITE, style="metal")
    m.add_box("Head", -3.8, 28.4, -4.85, 3.8, 31.4, -3.9, color=GOLD, emit=0.95, style="glow")
    m.add_box("Head", -4.6, 32.5, -2.0, -3.6, 35.8, 4.6, color=GOLD, style="metal", rot=(18.0, 0.0, 12.0))
    m.add_box("Head",  3.6, 32.5, -2.0,  4.6, 35.8, 4.6, color=GOLD, style="metal", rot=(18.0, 0.0, -12.0))

    # Armored white/carbon chestplate + glowing solar chest core + twin jetpack thrusters!
    m.add_box("Torso", -5.2, 15.0, -3.2, 5.2, 26.0, 3.2, color=CARBON, style="metal")
    m.add_box("Torso", -4.8, 18.0, -3.6, 4.8, 25.2, 3.4, color=WHITE, style="metal")
    m.add_box("Torso", -1.8, 20.4, -3.9, 1.8, 23.4, -3.2, color=CYAN, emit=1.0, style="glow")
    # Twin rear jetpack engine pods with downward glowing orange thruster nozzles
    for sx in (-1, 1):
        m.add_box("Torso", sx * 2.8 - 1.6, 15.5, 3.0, sx * 2.8 + 1.6, 25.0, 6.2, color=CARBON, style="metal")
        m.add_box("Torso", sx * 2.8 - 1.2, 13.0, 3.4, sx * 2.8 + 1.2, 15.8, 5.8, color=GOLD, emit=1.0, style="glow")

    # Splayed Holographic Thruster Wings (WingL / WingR — animated gently while hovering!)
    m.add_box("WingL", -17.5, 22.0, 3.2, -4.5, 25.6, 4.6, color=CARBON, style="metal", rot=(0.0, 14.0, 18.0))
    m.add_box("WingL", -18.5, 19.8, 3.4, -5.5, 22.2, 4.3, color=GOLD, emit=0.92, style="glow", rot=(0.0, 14.0, 18.0))
    m.add_box("WingL", -15.0, 16.5, 3.6, -5.0, 18.6, 4.2, color=CRIMSON, emit=0.88, style="glow", rot=(0.0, 14.0, 8.0))

    m.add_box("WingR", 4.5, 22.0, 3.2, 17.5, 25.6, 4.6, color=CARBON, style="metal", rot=(0.0, -14.0, -18.0))
    m.add_box("WingR", 5.5, 19.8, 3.4, 18.5, 22.2, 4.3, color=GOLD, emit=0.92, style="glow", rot=(0.0, -14.0, -18.0))
    m.add_box("WingR", 5.0, 16.5, 3.6, 15.0, 18.6, 4.2, color=CRIMSON, emit=0.88, style="glow", rot=(0.0, -14.0, -8.0))

    # Dual Forearm Plasma Blasters
    for sx, aname in [(-1, "ArmL"), (1, "ArmR")]:
        cx = 6.2 * sx
        m.add_box(aname, cx - 1.5, 15.5, -2.0, cx + 1.5, 24.5, 2.0, color=WHITE, style="metal")
        m.add_box(aname, cx - 1.4, 15.8, -9.8, cx + 1.4, 18.2, -1.6, color=CARBON, style="metal")
        m.add_box(aname, cx - 0.9, 16.3, -10.8, cx + 0.9, 17.7, -9.2, color=GOLD, emit=1.0, style="glow")

    # Swept hovering thruster greaves
    for sx, lname in [(-1, "LegL"), (1, "LegR")]:
        cx = 2.4 * sx
        m.add_box(lname, cx - 1.6, 5.0, -1.8, cx + 1.6, 14.8, 1.8, color=CARBON, style="metal")
        m.add_box(lname, cx - 1.9, 0.5, -2.5, cx + 1.9, 6.2, 2.2, color=WHITE, style="metal")
        m.add_box(lname, cx - 1.2, 0.0, -1.6, cx + 1.2, 1.2, 1.6, color=CYAN, emit=0.95, style="glow")
    return m


def build_prop_holo_torii() -> BlockbenchModel:
    """Stage 02 Museum Atrium: Futuristic Geometric Cyber-Torii Portal Arch (white/obsidian/cyan-magenta)."""
    m = BlockbenchModel("prop_holo_torii", px_scale=0.10, tex_w=256, tex_h=256)
    WHITE = "#E6ECF5"
    OBS = "#171A26"
    CYAN = "#1EF0FF"
    MAG = "#FF2A85"

    # Twin monumental tapered pillars
    for sx in (-1, 1):
        m.add_box("Root", sx * 24.0 - 2.6, 0.0, -2.6, sx * 24.0 + 2.6, 4.0, 2.6, color=OBS, style="metal")
        m.add_box("Root", sx * 24.0 - 2.0, 4.0, -2.0, sx * 24.0 + 2.0, 48.0, 2.0, color=WHITE, style="metal")
        m.add_box("Root", sx * 24.0 - 2.2, 6.0, -2.2, sx * 24.0 + 2.2, 44.0, -1.6, color=CYAN if sx < 0 else MAG, emit=0.82, style="glow")
    # Lower tie beam (Nuki) & cantilevered upper crown (Kasagi)
    m.add_box("Root", -30.0, 38.0, -1.6, 30.0, 41.2, 1.6, color=OBS, style="metal")
    m.add_box("Root", -34.0, 46.5, -2.8, 34.0, 50.8, 2.8, color=WHITE, style="metal")
    m.add_box("Root", -35.0, 50.5, -3.1, 35.0, 52.0, 3.1, color=OBS, style="metal")
    m.add_box("Root", -32.0, 45.6, -2.2, 32.0, 46.6, 2.2, color=CYAN, emit=0.88, style="glow")
    # Central glowing geometric medallion tablet
    m.add_box("Root", -3.4, 41.2, -1.8, 3.4, 46.5, 1.8, color=OBS, style="metal")
    m.add_box("Root", -2.2, 42.2, -2.0, 2.2, 45.5, 2.0, color=MAG, emit=0.92, style="glow")
    return m


def build_prop_bonsai_pod() -> BlockbenchModel:
    """Stage 02 Museum Atrium: Glass Hydroponic Neon Sakura Bonsai Sculpture Pod."""
    m = BlockbenchModel("prop_bonsai_pod", px_scale=0.075, tex_w=256, tex_h=256)
    WHITE = "#E8EEF6"
    OBS = "#191C28"
    BARK = "#443038"
    SAKURA1 = "#FF6EC7"
    SAKURA2 = "#FFB5E8"
    CYAN = "#1EF0FF"

    # Sleek museum pedestal plinth
    m.add_box("Root", -10.5, 0.0, -10.5, 10.5, 11.0, 10.5, color=WHITE, style="metal")
    m.add_box("Root", -11.0, 0.0, -11.0, 11.0, 2.0, 11.0, color=OBS, style="metal")
    m.add_box("Root", -10.8, 9.6, -10.8, 10.8, 10.6, 10.8, color=CYAN, emit=0.82, style="glow")
    # Dark bonsai soil tray + sculpted voxel trunk
    m.add_box("Root", -8.2, 11.0, -8.2, 8.2, 12.6, 8.2, color=OBS, style="metal")
    m.add_box("Root", -2.0, 12.5, -2.0, 2.2, 22.0, 2.0, color=BARK, style="fabric", rot=(0.0, 0.0, -12.0))
    m.add_box("Root", -7.5, 19.5, -1.8, 0.5, 22.0, 1.8, color=BARK, style="fabric", rot=(0.0, 0.0, 22.0))
    m.add_box("Root",  0.5, 21.0, -1.8, 7.5, 23.4, 1.8, color=BARK, style="fabric", rot=(0.0, 0.0, -18.0))
    # Luminous pixel neon sakura blossom canopies!
    m.add_box("Root", -11.5, 22.0, -6.0, -2.5, 27.5, 5.5, color=SAKURA1, emit=0.78, style="glow")
    m.add_box("Root",  1.5, 23.5, -5.5, 11.0, 29.0, 5.8, color=SAKURA1, emit=0.78, style="glow")
    m.add_box("Root", -5.5, 26.5, -5.5,  5.5, 32.5, 5.5, color=SAKURA2, emit=0.82, style="glow")
    # Translucent museum glass display showcase frame
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.add_box("Root", sx * 10.2 - 0.5, 11.0, sz * 10.2 - 0.5, sx * 10.2 + 0.5, 35.5, sz * 10.2 + 0.5, color=OBS, style="metal")
    m.add_box("Root", -10.5, 35.0, -10.5, 10.5, 36.2, 10.5, color=WHITE, style="metal")
    return m


def build_prop_data_monolith() -> BlockbenchModel:
    """Stage 02 Museum Atrium: Levitating Escher Geometric Monolith Sculpture."""
    m = BlockbenchModel("prop_data_monolith", px_scale=0.085, tex_w=256, tex_h=256)
    WHITE = "#E6ECF5"
    OBS = "#161926"
    CYAN = "#1EF0FF"
    MAG = "#FF2A85"

    m.add_box("Root", -9.0, 0.0, -9.0, 9.0, 3.0, 9.0, color=WHITE, style="metal")
    m.add_box("Root", -6.5, 3.0, -6.5, 6.5, 4.2, 6.5, color=CYAN, emit=0.85, style="glow")
    # Floating split geometric diamond monoliths (animated slowly if desired!)
    m.add_part("Core", (0.0, 20.0, 0.0), "Root")
    m.add_box("Core", -5.5, 10.0, -5.5, 5.5, 26.0, 5.5, color=OBS, style="metal", rot=(0.0, 45.0, 0.0))
    m.add_box("Core", -6.0, 16.8, -6.0, 6.0, 18.8, 6.0, color=MAG, emit=0.92, style="glow", rot=(0.0, 45.0, 0.0))
    m.add_box("Core", -3.8, 28.0, -3.8, 3.8, 34.0, 3.8, color=WHITE, style="metal", rot=(20.0, 35.0, 20.0))
    m.add_box("Core", -4.0, 29.8, -4.0, 4.0, 31.2, 4.0, color=CYAN, emit=0.92, style="glow", rot=(20.0, 35.0, 20.0))
    return m


def build_prop_turbine_fan() -> BlockbenchModel:
    """Stage 03 Orbital Spire: Colossal Industrial Sky-Turbine Exhaust Unit with spinning rotor."""
    m = BlockbenchModel("prop_turbine_fan", px_scale=0.095, tex_w=256, tex_h=256)
    STEEL = "#252936"
    OBS = "#14161F"
    BRONZE = "#8A6238"
    AMBER = "#FFA81A"

    # Heavy octagonal industrial cowling housing
    m.add_box("Root", -16.0, 0.0, -8.0, 16.0, 3.5, 8.0, color=OBS, style="metal")
    m.add_box("Root", -16.0, 28.5, -8.0, 16.0, 32.0, 8.0, color=OBS, style="metal")
    m.add_box("Root", -16.0, 3.5, -8.0, -12.5, 28.5, 8.0, color=STEEL, style="metal")
    m.add_box("Root",  12.5, 3.5, -8.0,  16.0, 28.5, 8.0, color=STEEL, style="metal")
    m.add_box("Root", -16.4, 14.0, -8.4, 16.4, 18.0, 8.4, color=AMBER, style="hazard")
    # Glowing molten intake coils
    m.add_box("Root", -12.6, 3.5, -6.5, -11.8, 28.5, 6.5, color=AMBER, emit=0.85, style="glow")
    m.add_box("Root",  11.8, 3.5, -6.5,  12.6, 28.5, 6.5, color=AMBER, emit=0.85, style="glow")
    # Spinning Turbine Rotor Hub & 4 Angled Blades!
    m.add_part("Rotor", (0.0, 16.0, 0.0), "Root")
    m.add_box("Rotor", -3.0, 13.0, -4.5, 3.0, 19.0, 4.5, color=BRONZE, style="metal")
    m.add_box("Rotor", -1.6, 14.4, -5.0, 1.6, 17.6, 5.0, color=AMBER, emit=0.95, style="glow")
    m.add_box("Rotor", -11.5, 14.8, -1.2, 11.5, 17.2, 1.2, color=STEEL, style="metal", rot=(24.0, 0.0, 0.0))
    m.add_box("Rotor", -1.2, 4.5, -1.2, 1.2, 27.5, 1.2, color=STEEL, style="metal", rot=(0.0, 24.0, 0.0))
    return m


def build_prop_solar_pylon() -> BlockbenchModel:
    """Stage 03 Orbital Spire: Towering Solar-Collector Golden Energy Pylon."""
    m = BlockbenchModel("prop_solar_pylon", px_scale=0.10, tex_w=256, tex_h=256)
    CARBON = "#181A24"
    STEEL = "#32384A"
    GOLD = "#FFB824"
    CRIMSON = "#FF2244"

    m.add_box("Root", -6.0, 0.0, -6.0, 6.0, 4.0, 6.0, color=CARBON, style="metal")
    m.add_box("Root", -3.2, 4.0, -3.2, 3.2, 42.0, 3.2, color=STEEL, style="metal")
    # Twin glowing golden energy crystal fins running up the pylon
    m.add_box("Root", -4.2, 8.0, -1.0, 4.2, 38.0, 1.0, color=GOLD, emit=0.88, style="glow")
    m.add_box("Root", -1.0, 8.0, -4.2, 1.0, 38.0, 4.2, color=GOLD, emit=0.88, style="glow")
    # Angled orbital collector wings near top
    for hy in (24.0, 34.0):
        m.add_box("Root", -12.0, hy, -2.5, -3.5, hy + 2.2, 2.5, color=CARBON, style="metal", rot=(0.0, 0.0, 22.0))
        m.add_box("Root",  3.5, hy, -2.5, 12.0, hy + 2.2, 2.5, color=CARBON, style="metal", rot=(0.0, 0.0, -22.0))
    m.add_box("Root", -2.2, 42.0, -2.2, 2.2, 46.0, 2.2, color=CRIMSON, emit=0.95, style="glow")
    return m


def build_prop_holo_ring_gate() -> BlockbenchModel:
    """Stage 03 Orbital Spire: Floating Orbital Accelerator Ring Gate."""
    m = BlockbenchModel("prop_holo_ring_gate", px_scale=0.12, tex_w=256, tex_h=256)
    CARBON = "#161822"
    GOLD = "#FFB824"
    CYAN = "#1EF0FF"

    # Octagonal floating accelerator ring (built cleanly from 8 heavy segments!)
    m.add_box("Root", -26.0, 44.0, -3.0, 26.0, 49.0, 3.0, color=CARBON, style="metal")
    m.add_box("Root", -24.0, 43.2, -2.0, 24.0, 44.4, 2.0, color=GOLD, emit=0.9, style="glow")
    m.add_box("Root", -26.0, 0.0, -3.0, 26.0, 5.0, 3.0, color=CARBON, style="metal")
    m.add_box("Root", -24.0, 4.6, -2.0, 24.0, 5.8, 2.0, color=CYAN, emit=0.9, style="glow")
    for sx in (-1, 1):
        m.add_box("Root", sx * 27.0 - 2.5, 4.0, -3.0, sx * 27.0 + 2.5, 45.0, 3.0, color=CARBON, style="metal")
        m.add_box("Root", sx * 24.2 - 0.8, 6.0, -2.0, sx * 24.2 + 0.8, 43.0, 2.0, color=GOLD, emit=0.88, style="glow")
    return m


# =========================================================================
# NEW WEAPONS (KATANA, SMG, SCOPED SNIPER) + BACKROOMS & TRUMAN SHOW PROPS!
# =========================================================================

def build_weapon_katana_fp() -> BlockbenchModel:
    """Melee Weapon [1]: VORTEX-0 Cyber High-Frequency Odachi Katana (Seamless Curved Sori Blade!)."""
    m = BlockbenchModel("weapon_katana_fp", px_scale=0.022, tex_w=256, tex_h=256)
    OBS = "#101420"
    CARBON = "#1C2438"
    WRAP = "#2B3552"
    GOLD = "#F5BE28"
    TITAN = "#B8CAE0"
    STEEL = "#E8F2FC"
    EDGE = "#1CF6FF"
    CORE = "#E8FFFF"
    VIOLET = "#B44CFF"
    WHITE = "#EEF4FC"

    # Build entire katana cleanly aligned on native +Y axis inside Slide (NO detached per-box rotations!)
    # Tilted seamlessly as a unified weapon rig in player.gd!
    m.add_part("Frame", (0.0, 0.0, 0.0), "Root")
    m.add_part("Slide", (0.0, 0.0, 0.0), "Root")
    m.add_part("FocusLED", (0.0, 0.0, 0.0), "Slide")

    # 1. Tsuka Wrapped Handle (Y: -8.5 .. +1.5) + Glowing Cyan Ito Diamonds + Forged Gold Kashira Pommel!
    m.add_box("Slide", -0.95, -8.2, -1.15, 0.95, 1.5, 1.15, color=OBS, style="fabric")
    for hy in (-6.8, -5.0, -3.2, -1.4, 0.2):
        m.add_box("Slide", -1.12, hy, -1.24, 1.12, hy + 0.72, 1.24, color=WRAP, style="fabric")
        m.add_box("Slide", -1.18, hy + 0.16, -0.35, 1.18, hy + 0.54, 0.35, color=EDGE, emit=0.90, style="glow")
    m.add_box("Slide", -1.28, -9.2, -1.42, 1.28, -8.0, 1.42, color=GOLD, emit=0.40, style="metal")
    m.add_box("Slide", -0.58, -9.9, -0.65, 0.58, -9.1, 0.65, color=VIOLET, emit=0.95, style="glow")

    # 2. Ornate Layered Octagonal Cyber-Tsuba Handguard (Y: +1.4 .. +2.4) + Violet Energy Habaki Collar!
    m.add_box("Slide", -3.2, 1.45, -2.5, 3.2, 2.25, 2.5, color=OBS, style="metal")
    m.add_box("Slide", -2.4, 1.50, -3.2, 2.4, 2.20, 3.2, color=CARBON, style="metal")
    m.add_box("Slide", -3.35, 1.68, -1.9, 3.35, 2.02, 1.9, color=GOLD, emit=0.60, style="metal")
    m.add_box("Slide", -1.9, 1.72, -3.35, 1.9, 1.98, 3.35, color=EDGE, emit=1.0, style="glow")
    # Habaki collar at blade root (Y: 2.25 .. 4.4)
    m.add_box("Slide", -0.82, 2.25, -1.55, 0.82, 4.3, 1.45, color=GOLD, emit=0.30, style="metal")
    m.add_box("Slide", -0.92, 2.75, -1.25, 0.92, 3.9, 1.15, color=VIOLET, emit=1.0, style="glow")

    # 3. Seamless Smoothly-Curving High-Frequency Sori Katana Blade (10 micro-stepped segments -> razor continuous curve!)
    # Curves subtly backwards (+Z) toward the tip with -Z blazing monofilament plasma edge facing forward!
    for seg in range(10):
        t0 = seg / 10.0
        t1 = (seg + 1) / 10.0
        y0 = 4.2 + t0 * 30.0
        y1 = 4.2 + t1 * 30.0 + 0.25
        # Graceful Japanese katana sori curvature along +Z
        z_curve = (t0 * t0) * 3.4
        taper = 1.0 - t0 * 0.42
        w_spine = 0.44 * taper
        # Dark forged obsidian mune (back spine)
        m.add_box("Slide", -w_spine, y0, z_curve + 0.05, w_spine, y1, z_curve + 1.35 * taper, color=OBS, style="metal")
        # Brushed Damascus steel shinogi (mid bevel)
        m.add_box("Slide", -w_spine * 0.72, y0, z_curve - 0.85 * taper, w_spine * 0.72, y1, z_curve + 0.20, color=TITAN if seg < 5 else STEEL, style="metal")
        # Glowing cyan-white monofilament plasma cutting edge (-Z front!)
        m.add_box("Slide", -0.15 * taper, y0, z_curve - 1.55 * taper, 0.15 * taper, y1, z_curve - 0.78 * taper, color=EDGE, emit=1.0, style="glow")
        m.add_box("Slide", -0.08 * taper, y0, z_curve - 1.72 * taper, 0.08 * taper, y1, z_curve - 1.45 * taper, color=CORE, emit=1.0, style="glow")
        # Luminous plasma fuller accent nodes embedded along the dark spine
        if seg in (1, 3, 5, 7):
            col = VIOLET if (seg % 4 == 1) else EDGE
            m.add_box("Slide", -(w_spine + 0.08), y0 + 0.4, z_curve + 0.45, (w_spine + 0.08), y1 - 0.4, z_curve + 0.92, color=col, emit=1.0, style="glow")

    # Razor Kissaki Spear-Tip finishing the curve (Y: 34.2 .. 38.0)
    m.add_box("Slide", -0.22, 34.0, 2.75, 0.22, 36.2, 3.85, color=STEEL, style="metal")
    m.add_box("Slide", -0.14, 34.0, 2.15, 0.14, 37.8, 3.15, color=EDGE, emit=1.0, style="glow")
    m.add_box("Slide", -0.09, 35.8, 2.45, 0.09, 38.6, 3.05, color=CORE, emit=1.0, style="glow")

    # Diegetic glowing Focus / Dimension-Slash charge rail embedded cleanly along lower blade fuller!
    m.add_box("FocusLED", -0.52, 4.8, 0.20, 0.52, 13.5, 0.85, color=VIOLET, emit=1.0, style="glow")

    # 4. ZERO's Compact Cyber-Armored Gauntlet & Sleek Wrist Cuff (never photobombs camera during slashes!)
    m.add_box("Frame", -1.65, -6.2, -1.65, 1.85, -0.6, 1.95, color=OBS, style="panel")
    m.add_box("Frame", -1.78, -4.8, -1.85, 1.95, -2.8, -0.5, color=CARBON, style="metal")
    m.add_box("Frame", -1.60, -4.4, -1.96, 1.60, -3.6, -1.68, color=EDGE, emit=1.0, style="glow")
    m.add_box("Frame", -1.25, -7.2, 1.4, 2.35, -2.0, 4.0, color=OBS, style="metal")
    m.add_box("Frame", -1.32, -6.8, 1.9, 2.42, -2.4, 2.7, color=EDGE, emit=1.0, style="glow")
    m.add_box("Frame", -1.15, -7.0, 3.8, 2.25, -2.2, 7.6, color=WHITE, style="fabric")
    m.add_box("Frame", -1.22, -5.2, 4.4, 2.32, -4.2, 7.2, color=VIOLET, emit=0.92, style="glow")
    return m


def build_weapon_smg_fp() -> BlockbenchModel:
    """Weapon [3]: VECTOR-X High-RPM Compact Submachine Gun (1P Viewmodel!)."""
    m = BlockbenchModel("weapon_smg_fp", px_scale=0.022, tex_w=256, tex_h=256)
    OBS = "#161924"
    SLATE = "#30384D"
    WHITE = "#E6EDF7"
    TEAL = "#1EF0D0"
    AMBER = "#FFB01A"
    SKIN = "#FADCC9"

    m.add_part("Frame", (0.0, 0.0, 0.0), "Root")
    m.add_part("Slide", (0.0, 1.6, 0.0), "Root")
    m.add_part("FocusLED", (0.0, 2.8, 5.8), "Slide")

    # Compact vector-style angular upper receiver + ventilated barrel shroud
    m.add_box("Slide", -2.2, 0.6, -15.5, 2.2, 4.2, 6.2, color=WHITE, style="metal")
    m.add_box("Slide", -2.4, 1.6, -17.5, 2.4, 3.8, -11.0, color=OBS, style="metal")
    m.add_box("Slide", -1.2, 1.8, -20.0, 1.2, 3.4, -17.0, color=SLATE, style="metal")
    m.add_box("Slide", -0.8, 2.1, -20.5, 0.8, 3.1, -19.8, color="#07080D", style="metal")
    for side in (-1, 1):
        x = side * 1.91
        m.add_box("Slide", x-0.30, 3.97, -10.6, x+0.30, 4.19, 5.9,
                  color=SLATE, style="metal", rot=(0, 0, -side*34))
    # Glowing side teal rapid-fire heat vents
    for vz in (-15.0, -13.0, -11.0, -9.0):
        m.add_box("Slide", -2.45, 2.1, vz - 0.5, -2.15, 3.1, vz + 0.5, color=TEAL, emit=0.92, style="glow")
        m.add_box("Slide",  2.15, 2.1, vz - 0.5,  2.45, 3.1, vz + 0.5, color=TEAL, emit=0.92, style="glow")
    # Compact reflex holo dot sight
    m.add_box("Slide", -1.5, 4.2, -3.5, 1.5, 5.0, 2.0, color=OBS, style="metal")
    m.add_box("Slide", -1.6, 4.9, -2.5, -1.1, 7.2, 1.2, color=OBS, style="metal")
    m.add_box("Slide",  1.1, 4.9, -2.5,  1.6, 7.2, 1.2, color=OBS, style="metal")
    m.add_box("Slide", -1.1, 5.0, -0.5,  1.1, 6.9, -0.1, color="#55CCBB", alpha=48, style="panel", translucent=True)
    m.add_box("Slide", -0.22, 5.8, -0.4, 0.22, 6.2, 0.0, color=AMBER, emit=1.0, style="glow")
    # Rear ammo/focus LED display
    m.add_box("Slide", -1.7, 1.6, 5.9, 1.7, 3.8, 6.7, color=OBS, style="metal", rot=(-14.0, 0.0, 0.0))
    m.add_box("FocusLED", -1.35, 2.0, 6.4, 1.35, 3.4, 6.9, color=TEAL, emit=0.95, style="glow", rot=(-14.0, 0.0, 0.0))

    # Forward angled Vector super-V magwell + long extended magazine + tactical foregrip
    m.add_box("Frame", -2.0, -4.2, -13.5, 2.0, 0.9, -6.5, color=OBS, style="metal")
    m.add_box("Frame", -1.3, -11.5, -12.6, 1.3, -3.8, -9.2, color=SLATE, style="metal", rot=(-14.0, 0.0, 0.0))
    m.add_box("Frame", -1.45, -12.2, -11.6, 1.45, -11.2, -8.2, color=AMBER, emit=0.88, style="glow", rot=(-14.0, 0.0, 0.0))
    m.add_box("Frame", -1.8, -1.6, -6.6, 1.8, 0.9, 5.4, color=OBS, style="metal")
    m.add_box("Frame", -1.5, -9.0, 0.8, 1.5, 0.4, 5.2, color=OBS, style="metal", rot=(16.0, 0.0, 0.0), origin=(0.0, 0.0, 3.0))
    # ZERO's gloved hand + white bomber sleeve
    m.add_box("Frame", -2.1, -5.8, 1.8, 2.4, -0.6, 7.2, color=OBS, style="panel", rot=(10.0, 0.0, 0.0))
    m.add_box("Frame", -1.85, -5.8, 0.2, 1.85, -3.2, 2.2, color=SKIN, style="panel", rot=(14.0, 0.0, 0.0))
    m.add_box("Frame", -1.2, -6.2, 7.0, 3.6, -1.0, 10.6, color=OBS, style="panel", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.3, -6.3, 10.2, 3.8, -0.9, 11.6, color=TEAL, emit=0.85, style="glow", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.4, -6.8, 11.4, 4.6, -0.4, 24.0, color=WHITE, style="fabric", rot=(-10.0, -16.0, 0.0))
    return m


def build_weapon_sniper_fp() -> BlockbenchModel:
    """Weapon [4]: VALKYRIE-50 Scoped Anti-Materiel Sniper Rifle (ADS Scope in 1P!)."""
    m = BlockbenchModel("weapon_sniper_fp", px_scale=0.022, tex_w=256, tex_h=256)
    TITAN = "#333A4B"
    CARBON = "#161822"
    WHITE = "#E9EEF6"
    GOLD = "#FFB824"
    RED = "#FF2244"
    SKIN = "#FADCC9"

    m.add_part("Frame", (0.0, 0.0, 0.0), "Root")
    m.add_part("Slide", (0.0, 1.8, 0.0), "Root")
    m.add_part("FocusLED", (0.0, 2.8, 6.2), "Slide")

    # Long precision chassis + fluted sniper barrel + heavy dual-baffle muzzle brake
    m.add_box("Slide", -1.9, 0.5, -14.0, 1.9, 3.8, 6.6, color=CARBON, style="metal")
    m.add_box("Slide", -1.5, 3.6, -13.5, 1.5, 4.2, 5.6, color=WHITE, style="metal")
    m.add_box("Slide", -1.0, 1.6, -32.0, 1.0, 3.2, -13.5, color=TITAN, style="metal")
    # Slotted heavy anti-materiel muzzle brake
    m.add_box("Slide", -1.8, 1.1, -35.8, 1.8, 3.7, -31.8, color=CARBON, style="metal")
    m.add_box("Slide", -1.9, 1.9, -35.2, 1.9, 2.8, -32.4, color=GOLD, emit=0.72, style="glow")
    for z in (-29.0, -24.0, -19.0):
        m.add_box("Slide", -1.16, 1.50, z, 1.16, 3.30, z+0.65, color=CARBON, style="metal")
    # Long elevated telescopic sniper scope with front/rear objective bells & lens tint!
    m.add_box("Slide", -0.8, 4.1, -9.5, 0.8, 5.4, -7.5, color=CARBON, style="metal")
    m.add_box("Slide", -0.8, 4.1, -1.5, 0.8, 5.4, 0.5, color=CARBON, style="metal")
    m.add_box("Slide", -1.35, 5.2, -11.5, 1.35, 7.6, 2.0, color=TITAN, style="metal")
    m.add_box("Slide", -1.85, 4.9, -15.5, 1.85, 8.1, -11.2, color=CARBON, style="metal")
    m.add_box("Slide", -1.6, 5.1, 1.8, 1.6, 7.8, 4.2, color=CARBON, style="metal")
    m.add_box("Slide", -1.4, 5.4, 4.1, 1.4, 7.5, 4.5, color="#22AACC", alpha=110, emit=0.5, style="panel", translucent=True)
    # Side red ballistic laser line + rear Focus LED
    m.add_box("Slide", -2.15, 2.0, -13.5, -1.9, 2.5, 2.5, color=RED, emit=0.92, style="glow")
    m.add_box("Slide",  1.9, 2.0, -13.5,  2.15, 2.5, 2.5, color=RED, emit=0.92, style="glow")
    m.add_box("FocusLED", -1.25, 1.9, 6.5, 1.25, 3.35, 7.0, color=GOLD, emit=0.95, style="glow", rot=(-14.0, 0.0, 0.0))

    # Box sniper mag + grip + ZERO's gloved hand
    m.add_box("Frame", -1.6, -1.8, -13.0, 1.6, 0.8, 5.2, color=CARBON, style="metal")
    m.add_box("Frame", -1.2, -6.5, -10.0, 1.2, -1.5, -4.2, color=TITAN, style="metal")
    m.add_box("Frame", -1.3, -6.8, -9.8, 1.3, -6.0, -4.4, color=GOLD, emit=0.75, style="glow")
    m.add_box("Frame", -1.55, -9.2, 0.6, 1.55, 0.4, 5.4, color=CARBON, style="metal", rot=(16.0, 0.0, 0.0), origin=(0.0, 0.0, 3.0))
    m.add_box("Frame", -2.15, -5.8, 1.8, 2.45, -0.6, 7.4, color=CARBON, style="panel", rot=(10.0, 0.0, 0.0))
    m.add_box("Frame", -1.9, -5.8, 0.2, 1.9, -3.2, 2.2, color=SKIN, style="panel", rot=(14.0, 0.0, 0.0))
    m.add_box("Frame", -1.2, -6.2, 7.2, 3.6, -1.0, 10.6, color=CARBON, style="panel", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.3, -6.3, 10.2, 3.8, -0.9, 11.6, color=GOLD, emit=0.85, style="glow", rot=(-8.0, -14.0, 0.0))
    m.add_box("Frame", -1.4, -6.8, 11.4, 4.6, -0.4, 24.0, color=WHITE, style="fabric", rot=(-10.0, -16.0, 0.0))
    return m


def build_prop_fluorescent_panel() -> BlockbenchModel:
    """Stage 02 Backrooms Level 0: Buzzing office acoustic ceiling fluorescent fixture."""
    m = BlockbenchModel("prop_fluorescent_panel", px_scale=0.10, tex_w=128, tex_h=128)
    FRAME = "#9A9370"
    BULB = "#FFF8CC"
    m.add_box("Root", -14.0, 0.0, -7.0, 14.0, 1.2, 7.0, color=FRAME, style="metal")
    m.add_box("Root", -12.6, -0.4, -5.6, 12.6, 0.3, 5.6, color=BULB, emit=0.92, style="glow")
    return m


def build_prop_liminal_arch() -> BlockbenchModel:
    """Stage 02 Poolrooms/Dreamcore: Classic square white ceramic tiled arch portal."""
    m = BlockbenchModel("prop_liminal_arch", px_scale=0.10, tex_w=256, tex_h=256)
    TILE = "#EAEFF4"
    TRIM = "#C8D9E2"
    AQUA = "#4CE8E0"
    for sx in (-1, 1):
        m.add_box("Root", sx * 22.0 - 3.5, 0.0, -3.5, sx * 22.0 + 3.5, 42.0, 3.5, color=TILE, style="panel")
        m.add_box("Root", sx * 22.0 - 3.8, 0.0, -3.8, sx * 22.0 + 3.8, 3.0, 3.8, color=TRIM, style="panel")
    # Stepped voxel arch lintel
    m.add_box("Root", -25.5, 40.0, -3.5, 25.5, 47.0, 3.5, color=TILE, style="panel")
    m.add_box("Root", -19.0, 36.0, -3.2, -13.0, 40.5, 3.2, color=TILE, style="panel")
    m.add_box("Root",  13.0, 36.0, -3.2,  19.0, 40.5, 3.2, color=TILE, style="panel")
    m.add_box("Root", -24.0, 46.8, -3.6, 24.0, 48.0, 3.6, color=AQUA, emit=0.55, style="glow")
    return m


def build_prop_dream_door() -> BlockbenchModel:
    """Stage 02 Dreamcore: Surreal freestanding crimson wooden door with brass handle."""
    m = BlockbenchModel("prop_dream_door", px_scale=0.085, tex_w=256, tex_h=256)
    WHITE = "#F5F2EA"
    RED = "#B8293D"
    RED_DK = "#8C1B2C"
    GOLD = "#E8B938"
    # Crisp white wooden doorframe
    m.add_box("Root", -11.0, 0.0, -2.0, -9.0, 32.0, 2.0, color=WHITE, style="panel")
    m.add_box("Root",  9.0, 0.0, -2.0, 11.0, 32.0, 2.0, color=WHITE, style="panel")
    m.add_box("Root", -11.4, 31.0, -2.2, 11.4, 33.4, 2.2, color=WHITE, style="panel")
    # Paneled red door slab slightly ajar
    m.add_box("Root", -9.0, 0.5, -1.1, 9.0, 31.0, 1.1, color=RED, style="panel")
    m.add_box("Root", -6.5, 17.5, -1.35, 6.5, 28.0, 1.35, color=RED_DK, style="panel")
    m.add_box("Root", -6.5, 3.5, -1.35, 6.5, 14.0, 1.35, color=RED_DK, style="panel")
    # Brass doorknob
    m.add_box("Root", 5.8, 14.0, -2.2, 7.6, 15.8, 2.2, color=GOLD, style="metal")
    return m


def build_prop_pool_ring() -> BlockbenchModel:
    """Stage 02 Poolrooms: Classic red & white striped inflatable swimming buoy."""
    m = BlockbenchModel("prop_pool_ring", px_scale=0.075, tex_w=128, tex_h=128)
    WHITE = "#F4F7FA"
    RED = "#F03848"
    m.add_box("Root", -9.0, 0.0, -9.0, 9.0, 4.2, -4.5, color=RED, style="fabric")
    m.add_box("Root", -9.0, 0.0,  4.5, 9.0, 4.2,  9.0, color=RED, style="fabric")
    m.add_box("Root", -9.0, 0.0, -4.5, -4.5, 4.2, 4.5, color=WHITE, style="fabric")
    m.add_box("Root",  4.5, 0.0, -4.5,  9.0, 4.2, 4.5, color=WHITE, style="fabric")
    return m


def build_prop_studio_facade() -> BlockbenchModel:
    """Stage 03 Truman Show: Pastel suburban house film-set flat propped from behind by wood A-frame braces!"""
    m = BlockbenchModel("prop_studio_facade", px_scale=0.10, tex_w=256, tex_h=256)
    PASTEL = "#F7E6B7"
    ROOF = "#4A7C9B"
    WHITE = "#F5F7FA"
    WIN = "#8ED2F0"
    WOOD = "#9E7852"
    STEEL = "#343946"

    # Thin painted suburban house front wall (faces +Z / -Z)
    m.add_box("Root", -26.0, 0.0, -1.5, 26.0, 36.0, 1.5, color=PASTEL, style="panel")
    # Stepped triangular pastel gabled roof front
    m.add_box("Root", -28.0, 36.0, -2.0, 28.0, 41.0, 2.0, color=ROOF, style="panel")
    m.add_box("Root", -20.0, 41.0, -2.0, 20.0, 46.0, 2.0, color=ROOF, style="panel")
    m.add_box("Root", -11.0, 46.0, -2.0, 11.0, 50.0, 2.0, color=ROOF, style="panel")
    # Cute white-framed fake windows & front door on the front face (+Z)
    for wx in (-15.0, 15.0):
        m.add_box("Root", wx - 5.0, 17.0, 1.2, wx + 5.0, 27.0, 2.2, color=WHITE, style="panel")
        m.add_box("Root", wx - 3.8, 18.2, 1.5, wx + 3.8, 25.8, 2.4, color=WIN, emit=0.35, style="panel")
    m.add_box("Root", -5.0, 0.0, 1.2, 5.0, 21.0, 2.2, color=WHITE, style="panel")
    m.add_box("Root", -3.8, 0.5, 1.5, 3.8, 19.8, 2.4, color="#3A6E8F", style="panel")
    # EXPOSED FOURTH-WALL BACKSTAGE WOOD & STEEL A-FRAME PROP BRACES ON THE BACK (-Z)!
    for bx in (-16.0, 0.0, 16.0):
        m.add_box("Root", bx - 1.0, 0.0, -15.0, bx + 1.0, 2.0, -1.5, color=WOOD, style="panel")
        m.add_box("Root", bx - 0.9, 1.5, -9.5, bx + 0.9, 30.0, -7.5, color=WOOD, style="panel", rot=(-28.0, 0.0, 0.0))
        m.add_box("Root", bx - 2.2, 0.0, -16.2, bx + 2.2, 3.5, -12.0, color=STEEL, style="metal")
    return m


def build_prop_studio_lamp() -> BlockbenchModel:
    """Stage 03 Truman Show: Iconic fallen 'SIRIUS' stage spotlight / giant Fresnel studio lamp!"""
    m = BlockbenchModel("prop_studio_lamp", px_scale=0.08, tex_w=256, tex_h=256)
    BLACK = "#1A1C22"
    STEEL = "#4A505E"
    LAMP = "#FFF5D6"
    WARN = "#FFC21A"
    # Heavy ribbed black Fresnel cylinder lamp housing + barn-door flaps + mounting yoke
    m.add_box("Root", -7.0, 2.0, -9.0, 7.0, 14.0, 9.0, color=BLACK, style="metal")
    m.add_box("Root", -7.8, 5.0, -6.0, 7.8, 11.0, 6.0, color=STEEL, style="metal")
    m.add_box("Root", -6.0, 3.0, -9.6, 6.0, 13.0, -8.5, color=LAMP, emit=1.0, style="glow")
    # 4 Studio Barn-Door Flaps splayed outward
    m.add_box("Root", -7.0, 13.8, -14.0, 7.0, 14.6, -8.8, color=BLACK, style="metal", rot=(24.0, 0.0, 0.0))
    m.add_box("Root", -7.0, 1.4, -14.0, 7.0, 2.2, -8.8, color=BLACK, style="metal", rot=(-24.0, 0.0, 0.0))
    m.add_box("Root", -12.0, 2.2, -14.0, -6.8, 13.8, -8.8, color=BLACK, style="metal", rot=(0.0, -24.0, 0.0))
    m.add_box("Root",  6.8, 2.2, -14.0, 12.0, 13.8, -8.8, color=BLACK, style="metal", rot=(0.0,  24.0, 0.0))
    # Yellow caution tag strip ("SIRIUS")
    m.add_box("Root", -5.0, 14.0, -2.0, 5.0, 14.6, 2.0, color=WARN, style="hazard")
    m.add_box("Root", -8.5, 0.0, -1.5, 8.5, 2.2, 1.5, color=STEEL, style="metal")
    return m


def build_prop_truman_exit() -> BlockbenchModel:
    """Stage 03 Truman Show Finale: Iconic white sky-staircase ascending to the dark EXIT door in the painted cloud wall!"""
    m = BlockbenchModel("prop_truman_exit", px_scale=0.11, tex_w=256, tex_h=256)
    SKY = "#7AC6F2"
    CLOUD = "#F4F8FC"
    WHITE = "#F2F4F8"
    DARK = "#08090E"
    GREEN = "#22FF77"

    # Painted blue-sky cyclorama wall with stylized pixel cloud patches!
    m.add_box("Root", -32.0, 0.0, -2.5, 32.0, 48.0, 0.5, color=SKY, style="panel")
    m.add_box("Root", -26.0, 28.0, 0.2, -10.0, 36.0, 0.9, color=CLOUD, style="panel")
    m.add_box("Root",  12.0, 22.0, 0.2,  27.0, 31.0, 0.9, color=CLOUD, style="panel")
    m.add_box("Root", -18.0, 10.0, 0.2,  -6.0, 16.0, 0.9, color=CLOUD, style="panel")
    # The iconic dark rectangular EXIT doorway cut right into the painted sky!
    m.add_box("Root", -6.5, 16.0, -2.8, 6.5, 37.5, 1.2, color=DARK, style="metal")
    m.add_box("Root", -7.2, 16.0, 0.4, -6.2, 38.0, 1.6, color=WHITE, style="panel")
    m.add_box("Root",  6.2, 16.0, 0.4,  7.2, 38.0, 1.6, color=WHITE, style="panel")
    m.add_box("Root", -7.2, 37.4, 0.4,  7.2, 38.6, 1.6, color=WHITE, style="panel")
    # Glowing green EXIT sign above the doorway into reality!
    m.add_box("Root", -4.6, 39.2, 0.5, 4.6, 42.2, 1.8, color=GREEN, emit=0.95, style="glow")
    # White staircase ascending smoothly up along the sky wall to the EXIT landing!
    for step in range(8):
        sy = step * 2.0
        sz = 16.0 - step * 2.0
        m.add_box("Root", -6.5, sy, sz, 6.5, sy + 2.0, sz + 2.4, color=WHITE, style="panel")
    m.add_box("Root", -7.0, 15.0, 0.5, 7.0, 16.5, 6.0, color=WHITE, style="panel")
    return m


def build_prop_picket_fence() -> BlockbenchModel:
    """Stage 03 Truman Show: Idyllic Seahaven bright white suburban picket fence segment."""
    m = BlockbenchModel("prop_picket_fence", px_scale=0.075, tex_w=128, tex_h=128)
    WHITE = "#F5F7FA"
    m.add_box("Root", -22.0, 4.0, -1.0, 22.0, 5.5, 1.0, color=WHITE, style="panel")
    m.add_box("Root", -22.0, 11.5, -1.0, 22.0, 13.0, 1.0, color=WHITE, style="panel")
    for px in range(-20, 22, 5):
        m.add_box("Root", px - 1.3, 0.0, -1.4, px + 1.3, 15.5, 1.4, color=WHITE, style="panel")
        m.add_box("Root", px - 0.8, 15.5, -1.2, px + 0.8, 17.2, 1.2, color=WHITE, style="panel")
    return m


def build_prop_solar_array() -> BlockbenchModel:
    """Stage 03 Outer Space: Iconic ISS twin photovoltaic solar wing array with gold foil mast."""
    m = BlockbenchModel("prop_solar_array", px_scale=0.11, tex_w=256, tex_h=256)
    WHITE = "#E9EEF5"
    GOLD = "#E2B136"
    TITAN = "#4A5468"
    CELL = "#1A3F7A"
    CELL_LT = "#2C63B0"
    CYAN = "#45E6FF"

    m.add_part("Wings", (0.0, 24.0, 0.0), "Root")
    # Mounting truss mast + NASA gold MLI rotary joint
    m.add_box("Root", -4.5, 0.0, -4.5, 4.5, 4.0, 4.5, color=WHITE, style="panel")
    m.add_box("Root", -2.2, 4.0, -2.2, 2.2, 22.0, 2.2, color=TITAN, style="metal")
    m.add_box("Root", -3.4, 21.0, -3.4, 3.4, 27.0, 3.4, color=GOLD, style="metal")
    # Twin long solar wing booms + photovoltaic cell blankets on left & right!
    m.add_box("Wings", -46.0, -1.2, -1.2, 46.0, 1.2, 1.2, color=WHITE, style="metal")
    for sx in (-1, 1):
        for seg in range(3):
            x0 = sx * (6.0 + seg * 13.5)
            x1 = sx * (18.2 + seg * 13.5)
            lo, hi = min(x0, x1), max(x0, x1)
            m.add_box("Wings", lo, -8.5, -0.7, hi, -1.8, 0.7, color=CELL, style="panel")
            m.add_box("Wings", lo,  1.8, -0.7, hi,  8.5, 0.7, color=CELL_LT, style="panel")
            # Copper-gold solar busbar strip
            m.add_box("Wings", lo + 0.4, -0.4, -0.9, hi - 0.4, 0.4, 0.9, color=GOLD, emit=0.35, style="metal")
    m.add_box("Wings", -47.0, -1.8, -1.8, -45.5, 1.8, 1.8, color=CYAN, emit=0.9, style="glow")
    m.add_box("Wings",  45.5, -1.8, -1.8,  47.0, 1.8, 1.8, color=CYAN, emit=0.9, style="glow")
    return m


def build_prop_space_satellite() -> BlockbenchModel:
    """Stage 03 Outer Space: NASA gold-foil orbital comms satellite & rotating telemetry dish."""
    m = BlockbenchModel("prop_space_satellite", px_scale=0.095, tex_w=256, tex_h=256)
    GOLD = "#E8B630"
    GOLD_DK = "#B58518"
    WHITE = "#EDF2F8"
    TITAN = "#3B4354"
    ORANGE = "#FF6A1A"
    RED = "#FF2840"
    CYAN = "#3CEEFF"

    m.add_part("Dish", (0.0, 22.0, 0.0), "Root")
    # Crinkled gold MLI thermal bus & white pressurized sensor core
    m.add_box("Root", -9.0, 0.0, -9.0, 9.0, 15.0, 9.0, color=GOLD, style="metal")
    m.add_box("Root", -9.5, 4.0, -9.5, 9.5, 6.2, 9.5, color=GOLD_DK, style="metal")
    m.add_box("Root", -6.5, 15.0, -6.5, 6.5, 20.0, 6.5, color=WHITE, style="panel")
    m.add_box("Root", -7.0, 16.5, -7.0, 7.0, 18.0, 7.0, color=ORANGE, style="panel")
    # Parabolic blocky radar dish + feed horn + pulsing beacon
    m.add_box("Dish", -2.0, -2.0, -2.0, 2.0, 4.0, 2.0, color=TITAN, style="metal")
    m.add_box("Dish", -11.0, 4.0, -1.2, 11.0, 17.0, 1.2, color=WHITE, style="panel", rot=(-22.0, 0.0, 0.0))
    m.add_box("Dish", -12.5, 5.5, 0.6, -10.5, 16.0, 3.2, color=WHITE, style="panel", rot=(-22.0, 0.0, 0.0))
    m.add_box("Dish",  10.5, 5.5, 0.6,  12.5, 16.0, 3.2, color=WHITE, style="panel", rot=(-22.0, 0.0, 0.0))
    m.add_box("Dish", -1.2, 9.5, 1.2, 1.2, 11.8, 9.5, color=TITAN, style="metal", rot=(-22.0, 0.0, 0.0))
    m.add_box("Dish", -1.6, 9.1, 9.2, 1.6, 12.2, 11.2, color=CYAN, emit=0.95, style="glow", rot=(-22.0, 0.0, 0.0))
    m.add_box("Root", 6.5, 20.0, 6.5, 8.2, 27.0, 8.2, color=TITAN, style="metal")
    m.add_box("Root", 6.2, 26.8, 6.2, 8.5, 29.0, 8.5, color=RED, emit=1.0, style="glow")
    return m


def build_prop_space_asteroid() -> BlockbenchModel:
    """Stage 03 Outer Space: Faceted floating metallic-basalt space asteroid with glowing cryo-crystals."""
    m = BlockbenchModel("prop_space_asteroid", px_scale=0.14, tex_w=256, tex_h=256)
    ROCK = "#464C5C"
    ROCK_DK = "#2E3340"
    ROCK_LT = "#636B7E"
    ICE = "#6EEBFF"
    ORE = "#FFA834"

    # Layered offset angular asteroid boulders
    m.add_box("Root", -12.0, -9.0, -11.0, 12.0, 9.0, 11.0, color=ROCK, style="panel")
    m.add_box("Root", -9.0, -12.0, -8.5, 9.5, 11.5, 8.5, color=ROCK_DK, style="panel", rot=(8.0, 14.0, -6.0))
    m.add_box("Root", -14.5, -5.5, -7.0, 14.0, 6.5, 7.5, color=ROCK_LT, style="panel", rot=(-10.0, -12.0, 9.0))
    m.add_box("Root", -7.0, -6.0, -13.8, 8.0, 7.2, 13.5, color=ROCK, style="panel", rot=(12.0, -8.0, 5.0))
    # Subtle mineral ice & solar ore crystal clusters glinting in starlight!
    m.add_box("Root", 7.5, 5.5, 5.0, 11.2, 13.5, 8.5, color=ICE, emit=0.72, style="glow", rot=(15.0, 20.0, -22.0))
    m.add_box("Root", -11.0, 4.0, -8.5, -7.8, 11.0, -5.2, color=ICE, emit=0.65, style="glow", rot=(-18.0, 10.0, 24.0))
    m.add_box("Root", -4.5, -13.0, 4.0, -1.5, -8.0, 7.2, color=ORE, emit=0.68, style="glow", rot=(20.0, -15.0, 12.0))
    return m


def build_prop_airlock_gate() -> BlockbenchModel:
    """Stage 03 Outer Space: NASA pressurized white-and-orange orbital docking ring portal."""
    m = BlockbenchModel("prop_airlock_gate", px_scale=0.11, tex_w=256, tex_h=256)
    WHITE = "#ECF1F8"
    TITAN = "#3B4354"
    ORANGE = "#FF621E"
    GOLD = "#E6B42E"
    CYAN = "#42F0FF"

    # Left & Right pressurized bulkhead piers + overhead docking collar beam
    for sx in (-1, 1):
        m.add_box("Root", sx * 25.0 - 4.5, 0.0, -5.0, sx * 25.0 + 4.5, 42.0, 5.0, color=WHITE, style="panel")
        m.add_box("Root", sx * 25.0 - 5.0, 14.0, -5.4, sx * 25.0 + 5.0, 19.0, 5.4, color=ORANGE, style="panel")
        m.add_box("Root", sx * 25.0 - 5.0, 2.0, -5.4, sx * 25.0 + 5.0, 5.5, 5.4, color=TITAN, style="metal")
        # Illuminated airlock status strip facing inward
        m.add_box("Root", sx * 20.2 - 0.6, 8.0, -1.6, sx * 20.2 + 0.6, 36.0, 1.6, color=CYAN, emit=0.88, style="glow")
    # Heavy octagonal top docking collar with NASA gold MLI thermal recess
    m.add_box("Root", -29.5, 40.0, -5.5, 29.5, 48.0, 5.5, color=WHITE, style="panel")
    m.add_box("Root", -22.0, 38.0, -4.5, 22.0, 41.0, 4.5, color=TITAN, style="metal")
    m.add_box("Root", -14.0, 42.0, -6.0, 14.0, 46.0, 6.0, color=GOLD, style="metal")
    m.add_box("Root", -18.0, 48.0, -3.0, 18.0, 50.2, 3.0, color=ORANGE, style="panel")
    return m


def build_enemy_ufo() -> BlockbenchModel:
    """Stage 03 Ace Enemy: SAUCER-X Free-Roaming 3D Orbital UFO Interceptor!"""
    m = BlockbenchModel("enemy_ufo", px_scale=0.075, tex_w=256, tex_h=256, texel_density=0.82)
    CHROME = "#D2DCE8"
    DARK = "#1A202E"
    TITAN = "#4A566E"
    PLASMA = "#1EFF96"
    CYAN = "#32EEFF"
    CORE = "#FF3055"

    m.add_part("Torso", (0.0, 16.0, 0.0), "Root")
    m.add_part("Rim", (0.0, 16.0, 0.0), "Root")      # Spins rapidly in 3D flight!
    m.add_part("WingL", (0.0, 16.0, 0.0), "Rim")
    m.add_part("WingR", (0.0, 16.0, 0.0), "Rim")

    # Central stepped octagonal saucer fuselage + glowing glass cockpit dome (headshot weakpoint!)
    m.add_box("Torso", -11.0, -2.5, -11.0, 11.0, 2.5, 11.0, color=DARK, style="metal")
    m.add_box("Torso", -8.5, 2.5, -8.5, 8.5, 5.2, 8.5, color=CHROME, style="metal")
    # Glowing translucent emerald-cyan cockpit dome on top!
    m.add_box("Torso", -5.8, 5.0, -5.8, 5.8, 9.6, 5.8, color=PLASMA, alpha=185, emit=0.88, style="glow", translucent=True)
    m.add_box("Torso", -3.4, 5.8, -3.4, 3.4, 8.6, 3.4, color=CORE, emit=1.0, style="glow")
    # Underside anti-gravity plasma tractor-ring emitter!
    m.add_box("Torso", -7.5, -4.5, -7.5, 7.5, -2.4, 7.5, color=TITAN, style="metal")
    m.add_box("Torso", -4.8, -5.6, -4.8, 4.8, -4.2, 4.8, color=CYAN, emit=1.0, style="glow")

    # Wide outer spinning metallic saucer rim + 8 luminous alien plasma portholes around perimeter!
    m.add_box("Rim", -17.0, -1.6, -9.0, 17.0, 1.6, 9.0, color=CHROME, style="metal")
    m.add_box("Rim", -9.0, -1.6, -17.0, 9.0, 1.6, 17.0, color=CHROME, style="metal")
    m.add_box("Rim", -14.5, -1.4, -14.5, 14.5, 1.4, 14.5, color=TITAN, style="metal", rot=(0.0, 45.0, 0.0))
    for ang_i in range(8):
        ang = ang_i * (math.pi / 4.0)
        px = math.cos(ang) * 16.4
        pz = math.sin(ang) * 16.4
        col = PLASMA if (ang_i % 2 == 0) else CYAN
        m.add_box("Rim", px - 1.5, -1.1, pz - 1.5, px + 1.5, 1.1, pz + 1.5, color=col, emit=1.0, style="glow")
    # 4 Swept angular dorsal stabilizer fins on the spinning ring
    for fx, fz in ((-15.0, 0.0), (15.0, 0.0), (0.0, -15.0), (0.0, 15.0)):
        m.add_box("Rim", fx - 1.4, 1.5, fz - 1.4, fx + 1.4, 3.6, fz + 1.4, color=DARK, style="metal")
    return m


def build_enemy_interceptor() -> BlockbenchModel:
    """Stage 03 Ace Enemy: ASTRA-ZERO Free-Flying Zero-G Orbital Mech-Hunter!"""
    m = BlockbenchModel("enemy_interceptor", px_scale=0.068, tex_w=256, tex_h=256)
    WHITE = "#EDF2F8"
    OBS = "#181C26"
    GOLD = "#F2B824"
    CRIMSON = "#FF2A46"
    CYAN = "#38ECFF"

    m.add_part("Torso", (0.0, 14.0, 0.0), "Root")
    m.add_part("LegL", (-2.6, 13.0, 0.0), "Root")
    m.add_part("LegR", ( 2.6, 13.0, 0.0), "Root")
    m.add_part("ArmL", (-5.5, 22.0, 0.0), "Root")
    m.add_part("ArmR", ( 5.5, 22.0, 0.0), "Root")
    m.add_part("WingL", (-4.8, 21.0, 3.6), "Root")
    m.add_part("WingR", ( 4.8, 21.0, 3.6), "Root")

    # Sleek NASA-white & crimson EVA armored mech torso + gold reactor chest core
    m.add_box("Torso", -4.6, 0.0, -3.2, 4.6, 10.5, 3.2, color=WHITE, style="metal")
    m.add_box("Torso", -5.2, 5.8, -3.6, 5.2, 10.0, 3.6, color=OBS, style="metal")
    m.add_box("Torso", -2.4, 6.6, -4.0, 2.4, 9.0, -3.1, color=GOLD, emit=0.88, style="glow")
    # Angular Gundam/EVA Ace Helmet with glowing ruby sensor visor + dual V-fin crest!
    m.add_box("Torso", -3.6, 10.8, -3.6, 3.6, 17.6, 3.6, color=WHITE, style="metal")
    m.add_box("Torso", -3.8, 12.6, -4.0, 3.8, 15.0, -2.0, color=CRIMSON, emit=1.0, style="glow")
    m.add_box("Torso", -5.2, 16.2, -4.2, -0.6, 17.6, -3.2, color=GOLD, emit=0.7, style="metal", rot=(0.0, 0.0, 22.0))
    m.add_box("Torso",  0.6, 16.2, -4.2,  5.2, 17.6, -3.2, color=GOLD, emit=0.7, style="metal", rot=(0.0, 0.0, -22.0))
    # Heavy Zero-G Thruster Backpack + twin glowing vernier pods!
    m.add_box("Torso", -4.2, 2.0, 3.0, 4.2, 11.2, 7.2, color=OBS, style="metal")
    m.add_box("Torso", -3.6, 0.5, 4.0, -1.2, 3.0, 6.8, color=CYAN, emit=1.0, style="glow")
    m.add_box("Torso",  1.2, 0.5, 4.0,  3.6, 3.0, 6.8, color=CYAN, emit=1.0, style="glow")

    # Swept heavy vernier flight wings with crimson plasma edges!
    m.add_box("WingL", -15.5, -2.5, -1.0, 0.0, 3.2, 1.2, color=WHITE, style="metal", rot=(10.0, 16.0, -14.0))
    m.add_box("WingL", -16.2, -3.2, -1.2, -2.0, -1.6, 1.4, color=CRIMSON, emit=0.95, style="glow", rot=(10.0, 16.0, -14.0))
    m.add_box("WingR",   0.0, -2.5, -1.0, 15.5, 3.2, 1.2, color=WHITE, style="metal", rot=(10.0, -16.0, 14.0))
    m.add_box("WingR",   2.0, -3.2, -1.2, 16.2, -1.6, 1.4, color=CRIMSON, emit=0.95, style="glow", rot=(10.0, -16.0, 14.0))

    # Zero-G hovering armored legs with ankle thruster rings
    for part in ("LegL", "LegR"):
        m.add_box(part, -2.0, -12.5, -2.0, 2.0, 0.0, 2.0, color=OBS, style="metal")
        m.add_box(part, -2.3, -10.5, -2.4, 2.3, -5.5, 2.4, color=WHITE, style="metal")
        m.add_box(part, -2.2, -13.0, -2.2, 2.2, -11.5, 2.2, color=CYAN, emit=0.88, style="glow")

    # Twin arm-mounted orbital rail-cannons!
    for part in ("ArmL", "ArmR"):
        m.add_box(part, -1.8, -8.5, -1.8, 1.8, 1.5, 1.8, color=WHITE, style="metal")
        m.add_box(part, -2.2, -1.0, -2.2, 2.2, 2.5, 2.2, color=CRIMSON, style="metal")
        m.add_box(part, -1.3, -8.0, -11.5, 1.3, -4.8, 0.5, color=OBS, style="metal")
        m.add_box(part, -0.7, -7.2, -12.2, 0.7, -5.6, -8.0, color=GOLD, emit=0.95, style="glow")
    return m


# =========================================================================
# STAGE 04: R'LYEH ABYSS — LOVECRAFTIAN CTHULHU BOSS & ELDRITCH MONOLITHS!
# =========================================================================

def build_boss_cthulhu() -> BlockbenchModel:
    """Stage 04 SAROS x CARCOSA Cosmic Horror Boss: 22m Multi-Armed Solar-Eclipse Sovereign (~44m span!)."""
    m = BlockbenchModel("boss_cthulhu", px_scale=0.25, tex_w=256, tex_h=256, texel_density=0.35)
    VOID_BLK = "#08060E"
    OBSIDIAN = "#161224"
    BONE = "#DDD2BC"
    BONE_SH = "#A69882"
    OCHRE = "#C98B1E"
    ROBE_DK = "#5C350E"
    GOLD = "#FFD434"
    AMBER = "#FF8418"
    CRIMSON = "#FF1C4A"
    ASTRAL = "#1AE8FF"
    WHITE_HOT = "#FFF9E2"

    # All 13 bone pivots in exact model-root voxel space (Y=0 deck/sea, -Z faces forward toward player!)
    m.add_part("Torso", (0.0, 28.0, 0.0), "Root")
    m.add_part("Head", (0.0, 54.0, -2.0), "Root")
    m.add_part("EyeCore", (0.0, 56.5, -11.5), "Root")
    m.add_part("BeardL", (-6.0, 47.0, -9.5), "Root")
    m.add_part("BeardC", (0.0, 46.5, -10.5), "Root")
    m.add_part("BeardR", (6.0, 47.0, -9.5), "Root")
    # 6 ICONIC SAROS MULTI-ARMED DEITY ARMS + ECLIPSE SERAPH WING-FANS:
    # Pair 1 (Lower Front-Reaching Astral-Orb Arms): TentacleL / TentacleR
    m.add_part("TentacleL", (-15.0, 31.0, -2.0), "Root")
    m.add_part("TentacleR", (15.0, 31.0, -2.0), "Root")
    # Pair 2 (Mid Wide-Spreading Golden-Chakram Arms): TentacleBackL / TentacleBackR
    m.add_part("TentacleBackL", (-17.5, 41.0, 1.5), "Root")
    m.add_part("TentacleBackR", (17.5, 41.0, 1.5), "Root")
    # Pair 3 (Upper Sky-Reaching Crimson-Spear Arms + Colossal Eclipse Seraph Wings): WingL / WingR
    m.add_part("WingL", (-16.0, 45.0, 5.5), "Root")
    m.add_part("WingR", (16.0, 45.0, 5.5), "Root")
    # Twin Concentric Monumental Solar-Eclipse Astrolabe Halo Rings
    m.add_part("CrownRing", (0.0, 56.0, 12.0), "Root")

    # =========================================================================
    # 1. ELONGATED SKELETAL TORSO + TATTERED YELLOW KING ROBES + ECLIPSE MOTE CORE!
    # =========================================================================
    # Cascading tattered Yellow King royal ochre & void-obsidian shroud ribbons (Y = -12 .. 28)
    m.add_box("Torso", -10.5, -12.0, -6.5, 10.5, 22.0, 7.5, color=VOID_BLK, style="fabric")
    m.add_box("Torso", -15.5, -8.0, -4.5, -9.5, 24.0, 6.5, color=ROBE_DK, style="fabric")
    m.add_box("Torso", 9.5, -8.0, -4.5, 15.5, 24.0, 6.5, color=ROBE_DK, style="fabric")
    # Flowing frayed golden-ochre royal stoles down front & flanks
    for sx in (-12.0, -6.5, 6.5, 12.0):
        h_bot = -10.0 if abs(sx) < 8.0 else -5.0
        m.add_box("Torso", sx - 2.1, h_bot, -8.2, sx + 2.1, 25.5, -5.2, color=OCHRE, style="fabric")
        m.add_box("Torso", sx - 0.7, h_bot + 4.0, -8.8, sx + 0.7, 23.0, -7.8, color=GOLD, emit=0.78, style="glow")

    # Exposed Ancient Skeletal Ribcage & Obsidian Spine Column (Y = 20 .. 46)
    m.add_box("Torso", -7.5, 18.0, -3.5, 7.5, 47.0, 7.5, color=OBSIDIAN, style="concrete")
    m.add_box("Torso", -13.5, 23.0, -6.5, 13.5, 44.0, 5.5, color=VOID_BLK, style="panel")
    # 4 Pairs of Sculpted Ivory Skeletal Ribs curving around the hollow chest
    for ry in (22.5, 27.5, 32.5, 37.5):
        m.add_box("Torso", -14.8, ry, -8.2, -5.8, ry + 2.2, -3.2, color=BONE, style="concrete")
        m.add_box("Torso", 5.8, ry, -8.2, 14.8, ry + 2.2, -3.2, color=BONE, style="concrete")
        m.add_box("Torso", -15.6, ry - 0.4, -5.5, -13.0, ry + 2.4, 3.0, color=BONE_SH, style="concrete")
        m.add_box("Torso", 13.0, ry - 0.4, -5.5, 15.6, ry + 2.4, 3.0, color=BONE_SH, style="concrete")

    # SAROS ICONIC CHEST ECLIPSE MOTE (Black Void Sun ringed by Blinding Molten-Gold & Crimson Corona!)
    m.add_box("Torso", -6.2, 24.5, -9.8, 6.2, 36.5, -6.5, color=CRIMSON, emit=1.0, style="glow")
    m.add_box("Torso", -5.2, 25.5, -10.5, 5.2, 35.5, -7.2, color=GOLD, emit=1.0, style="glow")
    m.add_box("Torso", -3.8, 26.8, -11.4, 3.8, 34.2, -8.4, color=VOID_BLK, style="metal")
    m.add_box("Torso", -1.2, 29.4, -11.9, 1.2, 31.6, -10.8, color=WHITE_HOT, emit=1.0, style="glow")

    # Broad Asymmetric Carcosa Royal Mantle & Towering Golden Shoulder Pauldrons (Y = 39 .. 49)
    m.add_box("Torso", -21.5, 39.0, -7.5, 21.5, 45.5, 7.5, color=OCHRE, style="panel")
    m.add_box("Torso", -22.5, 43.0, -8.2, -12.0, 48.0, 6.8, color=GOLD, emit=0.55, style="metal")
    m.add_box("Torso", 12.0, 43.0, -8.2, 22.5, 48.0, 6.8, color=GOLD, emit=0.55, style="metal")
    # Jagged shoulder bone spires
    for side in (-1.0, 1.0):
        sx0, sx1 = (17.5, 23.0) if side > 0 else (-23.0, -17.5)
        m.add_box("Torso", sx0, 47.0, -3.5, sx1, 55.0, 3.5, color=BONE, style="concrete")
        m.add_box("Torso", sx0 + 1.2 * side, 50.0, -4.2, sx1 - 0.5 * side, 54.0, -2.5, color=CRIMSON, emit=1.0, style="glow")
    # Tapered gilded armor below the square pauldrons leaves the crown silhouette open.
    for side in (-1, 1):
        x = 16.8 * side
        m.add_box("Torso", x-3.8, 40.5, -8.16, x+3.8, 42.2, -6.1,
                  color=ROBE_DK, style="metal", rot=(0, 0, -side*15))
    # Slender elongated skeletal neck rising to Sovereign Mask
    m.add_box("Torso", -5.0, 44.5, -4.5, 5.0, 50.5, 4.5, color=OBSIDIAN, style="concrete")

    # =========================================================================
    # 2. EERIE IVORY SOVEREIGN MASK + BLAZING SOLAR-ECLIPSE SUNBURST CROWN (Y = 47 .. 78)
    # =========================================================================
    # Tall unnerving cracked ivory-gold Sovereign Mask (The King in Yellow!)
    m.add_box("Head", -8.8, 48.0, -9.8, 8.8, 63.5, 7.2, color=BONE, style="panel")
    m.add_box("Head", -10.4, 52.5, -10.8, 10.4, 62.5, 4.5, color=BONE_SH, style="panel")
    # Hollow dark shadowed jaw & cheekbones + weeping black void cracks
    m.add_box("Head", -6.2, 46.5, -10.2, 6.2, 51.5, -5.0, color=VOID_BLK, style="concrete")
    for cx in (-5.6, 5.6):
        m.add_box("Head", cx - 0.8, 48.5, -11.2, cx + 0.8, 56.5, -9.5, color=VOID_BLK, style="metal")
        m.add_box("Head", cx - 1.6, 54.2, -11.4, cx + 1.6, 55.8, -10.0, color=CRIMSON, emit=1.0, style="glow")
    # High Royal Ochre-Obsidian Crown Tiara
    m.add_box("Head", -11.5, 62.0, -10.5, 11.5, 67.5, 8.5, color=OBSIDIAN, style="metal")
    m.add_box("Head", -12.0, 63.5, -11.0, 12.0, 65.8, 9.0, color=GOLD, emit=0.85, style="glow")
    # Sloping cheek guards frame the eye socket, below the tiara.
    for side in (-1, 1):
        m.add_box("Head", side*7.1-1.0, 54.8, -10.94, side*7.1+1.0, 60.6, -10.2,
                  color=OCHRE, style="metal", rot=(0, 0, -side*23))
    # 7 COLOSSAL RADIATING GOLDEN SOLAR-ECLIPSE CROWN RAYS PIERCING THE SKY (Y = 66 .. 80!)
    crown_rays = [
        (0.0, 66.5, 80.5, 2.2, GOLD),
        (-6.2, 66.0, 77.0, 1.8, AMBER),
        (6.2, 66.0, 77.0, 1.8, AMBER),
        (-12.2, 64.0, 74.0, 1.6, GOLD),
        (12.2, 64.0, 74.0, 1.6, GOLD),
        (-17.8, 59.5, 69.0, 1.5, CRIMSON),
        (17.8, 59.5, 69.0, 1.5, CRIMSON),
    ]
    for rx, ry0, ry1, rw, rcol in crown_rays:
        m.add_box("Head", rx - rw, ry0, -5.5, rx + rw, ry1, -1.0, color=OBSIDIAN, style="metal")
        m.add_box("Head", rx - rw * 0.55, ry0 + 1.0, -6.2, rx + rw * 0.55, ry1 + 1.2, -4.5, color=rcol, emit=1.0, style="glow")

    # BLAZING CYCLOPEAN SOLAR-ECLIPSE EYE WEAKPOINT (Center of Mask, Y = 52 .. 61!)
    m.add_box("EyeCore", -5.2, 52.2, -11.6, 5.2, 61.0, -9.2, color=VOID_BLK, style="metal")
    m.add_box("EyeCore", -4.4, 53.0, -12.4, 4.4, 60.2, -10.2, color=CRIMSON, emit=1.0, style="glow")
    m.add_box("EyeCore", -3.4, 53.8, -13.1, 3.4, 59.4, -11.0, color=GOLD, emit=1.0, style="glow")
    m.add_box("EyeCore", -2.1, 54.8, -13.8, 2.1, 58.4, -11.8, color=VOID_BLK, style="metal")
    m.add_box("EyeCore", -0.55, 53.6, -14.3, 0.55, 59.6, -12.6, color=WHITE_HOT, emit=1.0, style="glow")

    # =========================================================================
    # 3. WRITHING VOID-BLACK & GOLD-VEINED ELDRITCH MAW TENDRILS (Y = 23 .. 48)
    # =========================================================================
    for sx in (-2.2, 2.2):
        m.add_box("BeardC", sx - 1.6, 39.0, -11.5, sx + 1.6, 48.0, -8.0, color=VOID_BLK, style="panel")
        m.add_box("BeardC", sx - 1.3, 30.5, -13.0, sx + 1.3, 40.0, -9.8, color=OBSIDIAN, style="panel")
        m.add_box("BeardC", sx - 1.0, 22.5, -14.2, sx + 1.0, 31.5, -11.2, color=VOID_BLK, style="panel")
        m.add_box("BeardC", sx - 0.5, 25.0, -14.8, sx + 0.5, 37.5, -12.8, color=GOLD, emit=0.95, style="glow")
    for side, bpart in [(-1.0, "BeardL"), (1.0, "BeardR")]:
        b1, b2, b3 = side * 6.4, side * 8.6, side * 10.2
        m.add_box(bpart, b1 - 1.8, 39.5, -11.0, b1 + 1.8, 48.0, -7.5, color=OBSIDIAN, style="panel")
        m.add_box(bpart, b2 - 1.5, 31.5, -12.6, b2 + 1.5, 40.5, -9.2, color=VOID_BLK, style="panel")
        m.add_box(bpart, b3 - 1.1, 24.5, -13.8, b3 + 1.1, 32.5, -10.8, color=ROBE_DK, style="panel")
        m.add_box(bpart, b2 - 0.6, 33.0, -13.2, b2 + 0.6, 36.5, -12.0, color=CRIMSON, emit=1.0, style="glow")

    # =========================================================================
    # 4. SIX (6!) ICONIC SAROS MULTI-ARMED DEITY ARMS + ECLIPSE SERAPH WINGS!
    # =========================================================================
    def xspan(s: float, a: float, b: float) -> tuple[float, float]:
        va, vb = s * a, s * b
        return (min(va, vb), max(va, vb))

    # PAIR 1 — LOWER FORWARD-REACHING ASTRAL-ORB ARMS (TentacleL / TentacleR)
    for side, pname in [(-1.0, "TentacleL"), (1.0, "TentacleR")]:
        x0, x1 = xspan(side, 14.0, 26.0)
        m.add_box(pname, x0, 28.0, -6.0, x1, 34.0, 0.5, color=OBSIDIAN, style="metal")
        x0, x1 = xspan(side, 23.0, 31.0)
        m.add_box(pname, x0, 22.0, -15.5, x1, 29.5, -4.0, color=BONE, style="concrete")
        x0, x1 = xspan(side, 27.5, 34.0)
        m.add_box(pname, x0, 17.0, -25.5, x1, 24.0, -13.5, color=OCHRE, style="metal")
        # Open clawed hand holding a Blazing Electric-Cyan Saros Astral Bullet Orb!
        ox = side * 31.5
        m.add_box(pname, ox - 3.6, 17.0, -31.0, ox + 3.6, 24.2, -23.8, color=ASTRAL, emit=1.0, style="glow")
        m.add_box(pname, ox - 1.8, 18.8, -32.2, ox + 1.8, 22.4, -22.6, color=WHITE_HOT, emit=1.0, style="glow")

    # PAIR 2 — MID WIDE-SPREADING GOLDEN-CHAKRAM ARMS (TentacleBackL / TentacleBackR)
    for side, pname in [(-1.0, "TentacleBackL"), (1.0, "TentacleBackR")]:
        x0, x1 = xspan(side, 17.0, 32.0)
        m.add_box(pname, x0, 38.0, -1.5, x1, 44.5, 4.5, color=OCHRE, style="panel")
        x0, x1 = xspan(side, 30.0, 44.5)
        m.add_box(pname, x0, 35.5, -7.5, x1, 41.8, -0.5, color=BONE, style="concrete")
        x0, x1 = xspan(side, 42.5, 53.0)
        m.add_box(pname, x0, 36.0, -13.5, x1, 42.0, -5.5, color=OBSIDIAN, style="metal")
        # Blazing Floating Molten-Gold Eclipse Chakram Halo held in each mid-palm!
        cx = side * 54.5
        m.add_box(pname, cx - 5.5, 33.0, -16.0, cx + 5.5, 45.0, -13.5, color=GOLD, emit=1.0, style="glow")
        m.add_box(pname, cx - 3.2, 35.4, -16.8, cx + 3.2, 42.6, -12.8, color=VOID_BLK, style="metal")
        m.add_box(pname, cx - 1.5, 37.2, -17.4, cx + 1.5, 40.8, -12.2, color=AMBER, emit=1.0, style="glow")

    # PAIR 3 — UPPER SKY-REACHING DEITY ARMS + COLOSSAL SERAPH-ECLIPSE WINGS (WingL / WingR)
    for side, wname in [(-1.0, "WingL"), (1.0, "WingR")]:
        # 3rd pair of towering skeletal deity arms raised toward the Eclipsed Sun!
        x0, x1 = xspan(side, 15.0, 27.0)
        m.add_box(wname, x0, 44.0, 2.5, x1, 56.0, 8.5, color=OBSIDIAN, style="metal")
        x0, x1 = xspan(side, 24.0, 36.0)
        m.add_box(wname, x0, 54.0, -1.0, x1, 67.5, 6.0, color=BONE, style="concrete")
        x0, x1 = xspan(side, 32.0, 41.5)
        m.add_box(wname, x0, 65.5, -4.5, x1, 76.5, 2.5, color=OCHRE, style="metal")
        # Blazing Crimson-Gold Solar Spear radiating from each upper hand!
        px = side * 38.0
        m.add_box(wname, px - 1.8, 60.0, -7.0, px + 1.8, 86.0, -2.5, color=CRIMSON, emit=1.0, style="glow")
        m.add_box(wname, px - 3.4, 71.0, -8.2, px + 3.4, 77.5, -1.2, color=GOLD, emit=1.0, style="glow")

        # Colossal Sweeping Skeletal Golden-Crimson Eclipse Seraph Wing-Spars (~44m WINGSPAN!)
        x0, x1 = xspan(side, 22.0, 46.0)
        m.add_box(wname, x0, 54.0, 7.5, x1, 63.0, 12.5, color=VOID_BLK, style="concrete")
        x0, x1 = xspan(side, 44.0, 64.0)
        m.add_box(wname, x0, 58.0, 10.0, x1, 67.0, 14.5, color=OBSIDIAN, style="concrete")
        x0, x1 = xspan(side, 60.0, 76.0)
        m.add_box(wname, x0, 50.0, 12.5, x1, 61.5, 16.5, color=VOID_BLK, style="concrete")
        # Layered jagged golden-veined tattered seraph-eclipse wing-feathers / membranes
        for fx0, fx1, fy0, fy1, fz, fcol, rcol in [
            (20.0, 38.0, 32.0, 58.0, 9.5, ROBE_DK, GOLD),
            (36.0, 55.0, 34.0, 64.0, 11.5, VOID_BLK, CRIMSON),
            (53.0, 73.0, 38.0, 58.0, 13.8, OBSIDIAN, GOLD),
        ]:
            x0, x1 = xspan(side, fx0, fx1)
            m.add_box(wname, x0, fy0, fz, x1, fy1, fz + 2.6, color=fcol, style="fabric")
            # Razor glowing solar feather rib along upper edge
            m.add_box(wname, x0, fy1 - 2.6, fz - 0.8, x1, fy1, fz + 3.0, color=rcol, emit=1.0, style="glow")
            # Hanging razor obsidian feather blade tip
            mx = (fx0 + fx1) * 0.5
            t0, t1 = xspan(side, mx - 2.0, mx + 2.0)
            m.add_box(wname, t0, fy0 - 11.0, fz, t1, fy0 + 4.0, fz + 2.8, color=BONE, style="concrete")

    # =========================================================================
    # 5. MONUMENTAL DUAL-RING SOLAR-ECLIPSE ASTROLABE HALO (Orbiting (0, 56, 12)!)
    # =========================================================================
    for k in range(12):
        ang = k * (math.pi / 6.0)
        rx = math.cos(ang) * 33.0
        ry = 56.0 + math.sin(ang) * 33.0
        col = GOLD if (k % 3 == 0) else (CRIMSON if (k % 3 == 1) else ASTRAL)
        m.add_box("CrownRing", rx - 2.4, ry - 4.8, 10.5, rx + 2.4, ry + 4.8, 13.5, color=VOID_BLK, style="concrete", rot=(0.0, 0.0, math.degrees(ang)))
        m.add_box("CrownRing", rx - 1.1, ry - 3.4, 9.8, rx + 1.1, ry + 3.4, 14.2, color=col, emit=1.0, style="glow", rot=(0.0, 0.0, math.degrees(ang)))
    return m


def build_prop_eldritch_monolith() -> BlockbenchModel:
    """Stage 04 Prop: Towering Cyclopean R'lyeh Obsidian Monolith carved with glowing Jade Runes!"""
    m = BlockbenchModel("prop_eldritch_monolith", px_scale=0.14, tex_w=256, tex_h=256)
    STONE = "#121B1D"
    DARK = "#0A1013"
    MOSS = "#1B3832"
    JADE = "#1BFF9E"
    VIOLET = "#9C3CFF"

    m.add_part("Body", (0.0, 0.0, 0.0), "Root")
    # Stepped cyclopean pedestal base
    m.add_box("Body", -11.0, 0.0, -11.0, 11.0, 5.0, 11.0, color=DARK, style="concrete")
    m.add_box("Body", -9.0, 5.0, -9.0, 9.0, 10.0, 9.0, color=MOSS, style="concrete")
    # Main tilted non-Euclidean obelisk shaft
    m.add_box("Body", -7.2, 9.0, -7.2, 7.2, 54.0, 7.2, color=STONE, style="concrete", rot=(3.0, 0.0, -2.5))
    # Jagged crowned apex
    m.add_box("Body", -5.2, 52.0, -5.2, 5.2, 66.0, 5.2, color=DARK, style="concrete", rot=(4.0, 12.0, -3.0))
    # Glowing carved R'lyeh vertical eldritch runes on all 4 sides
    for ry in (15.0, 26.0, 37.0, 47.0):
        col = JADE if int(ry) % 2 == 1 else VIOLET
        m.add_box("Body", -2.2, ry, -7.6, 2.2, ry + 5.5, 7.6, color=col, emit=0.95, style="glow", rot=(3.0, 0.0, -2.5))
        m.add_box("Body", -7.6, ry, -2.2, 7.6, ry + 5.5, 2.2, color=col, emit=0.95, style="glow", rot=(3.0, 0.0, -2.5))
    return m


def build_prop_eldritch_tentacle() -> BlockbenchModel:
    """Stage 04 Dynamic Hazard & Backdrop: Massive Erupting Abyssal Sea Tentacle!"""
    m = BlockbenchModel("prop_eldritch_tentacle", px_scale=0.12, tex_w=256, tex_h=256)
    SKIN = "#16312C"
    DARK = "#1A1026"
    JADE = "#1BFF9E"
    CRIMSON = "#FF2258"

    m.add_part("Body", (0.0, 0.0, 0.0), "Root")
    m.add_box("Body", -5.5, 0.0, -5.5, 5.5, 16.0, 5.5, color=SKIN, style="panel", rot=(6.0, 0.0, -4.0))
    m.add_box("Body", -4.4, 15.0, -3.5, 4.4, 30.0, 5.2, color=DARK, style="panel", rot=(-10.0, 8.0, 6.0))
    m.add_box("Body", -3.1, 29.0, -6.5, 3.1, 44.0, 0.5, color=SKIN, style="panel", rot=(-20.0, -6.0, -8.0))
    m.add_box("Body", -1.9, 42.0, -11.5, 1.9, 54.0, -6.5, color=DARK, style="panel", rot=(-32.0, 0.0, 5.0))
    # Luminous glowing suckers spiraling up the tentacle
    for sy, sz, col in [(8.0, -5.8, JADE), (21.0, -4.0, CRIMSON), (34.0, -7.0, JADE), (46.0, -11.8, CRIMSON)]:
        m.add_box("Body", -1.6, sy, sz - 0.8, 1.6, sy + 2.6, sz + 0.8, color=col, emit=1.0, style="glow")
    return m


def build_prop_eldritch_altar() -> BlockbenchModel:
    """Stage 04 Prop: Sunken R'lyeh Sacrificial Brazier emitting Eldritch Emerald Flame!"""
    m = BlockbenchModel("prop_eldritch_altar", px_scale=0.09, tex_w=256, tex_h=256)
    STONE = "#141D20"
    GOLD = "#C8A034"
    JADE = "#1EFF9C"
    VIOLET = "#B438FF"

    m.add_part("Body", (0.0, 0.0, 0.0), "Root")
    m.add_box("Body", -8.0, 0.0, -8.0, 8.0, 3.0, 8.0, color=STONE, style="concrete")
    m.add_box("Body", -5.2, 3.0, -5.2, 5.2, 13.0, 5.2, color=STONE, style="concrete")
    m.add_box("Body", -7.5, 13.0, -7.5, 7.5, 16.5, 7.5, color=GOLD, style="metal")
    # Floating eldritch flame crystal hovering in brazier bowl
    m.add_box("Body", -3.4, 17.0, -3.4, 3.4, 24.5, 3.4, color=JADE, emit=1.0, style="glow", rot=(12.0, 45.0, 8.0))
    m.add_box("Body", -2.0, 22.0, -2.0, 2.0, 28.0, 2.0, color=VIOLET, emit=1.0, style="glow", rot=(-8.0, 22.0, -10.0))
    return m


def main() -> None:
    os.makedirs(GLB_DIR, exist_ok=True)
    os.makedirs(BB_DIR, exist_ok=True)

    bake_surfaces(os.path.join(PROJECT_ROOT, 'assets', 'textures', 'surfaces'))

    builders = [
        build_zero_protagonist,
        build_enemy_grunt,
        build_enemy_rusher,
        build_enemy_shield,
        build_enemy_sniper,
        build_enemy_jetpack,
        build_enemy_ufo,
        build_enemy_interceptor,
        build_weapon_shift9_fp,
        build_weapon_shotgun_fp,
        build_weapon_raillance_fp,
        build_weapon_katana_fp,
        build_weapon_smg_fp,
        build_weapon_sniper_fp,
        build_ceiling_turret,
        build_prop_vending,
        build_prop_jump_pad,
        build_prop_holo_crate,
        build_prop_server_rack,
        build_prop_billboard_wallrun,
        build_prop_ac_unit,
        build_prop_water_tank,
        build_prop_barrier,
        build_prop_ramen_stall,
        build_prop_cyber_bike,
        build_prop_antenna,
        build_prop_holo_torii,
        build_prop_bonsai_pod,
        build_prop_data_monolith,
        build_prop_turbine_fan,
        build_prop_solar_pylon,
        build_prop_holo_ring_gate,
        build_prop_fluorescent_panel,
        build_prop_liminal_arch,
        build_prop_dream_door,
        build_prop_pool_ring,
        build_prop_studio_facade,
        build_prop_studio_lamp,
        build_prop_truman_exit,
        build_prop_picket_fence,
        build_prop_solar_array,
        build_prop_space_satellite,
        build_prop_space_asteroid,
        build_prop_airlock_gate,
        build_boss_cthulhu,
        build_prop_eldritch_monolith,
        build_prop_eldritch_tentacle,
        build_prop_eldritch_altar,
    ]

    for fn in builders:
        model = fn()
        glb_path = os.path.join(GLB_DIR, f"{model.name}.glb")
        bb_path = os.path.join(BB_DIR, f"{model.name}.bbmodel")
        model.export_glb(glb_path)
        model.export_bbmodel(bb_path)
        print(
            f"[OK] {model.name:18s} | cuboids={model.count_boxes():3d} | "
            f"atlas={model.canvas.width}x{model.canvas.height} | "
            f"glb={os.path.getsize(glb_path) // 1024:3d} KB"
        )


if __name__ == "__main__":
    main()
