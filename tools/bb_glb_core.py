"""
Pure-Python Blockbench (.bbmodel) & glTF 2.0 (.glb) High-Density Pixel-Art Cuboid Exporter.
Zero external dependencies — uses only Python standard library (zlib, struct, json, math, base64).
Generates crisp NEAREST-filtered pixel-art Albedo + Emissive atlases, hierarchical articulated
node pivots for Godot 4, and optional translucent primitives for energy shields & visors.
"""

import base64
import json
import math
import os
import struct
import zlib
from typing import Dict, List, Optional, Tuple

RGBA = Tuple[int, int, int, int]
RGB = Tuple[int, int, int]


def clamp8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def hex_rgba(h: str, a: int = 255) -> RGBA:
    h = h.lstrip("#")
    if len(h) == 8:
        return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), int(h[6:8], 16))
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def shade_color(c: RGBA, factor: float) -> RGBA:
    return (clamp8(c[0] * factor), clamp8(c[1] * factor), clamp8(c[2] * factor), c[3])


def mix_color(a: RGBA, b: RGBA, t: float) -> RGBA:
    return (
        clamp8(a[0] + (b[0] - a[0]) * t),
        clamp8(a[1] + (b[1] - a[1]) * t),
        clamp8(a[2] + (b[2] - a[2]) * t),
        clamp8(a[3] + (b[3] - a[3]) * t),
    )


def encode_png_rgba(width: int, height: int, pixels: bytearray) -> bytes:
    """Lossless RGBA PNG encoder using Python stdlib zlib."""
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)  # filter type 0 (None)
        start = y * stride
        raw.extend(pixels[start : start + stride])

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=6)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")


class PixelCanvas:
    """Dual Albedo + Emissive pixel-art texture atlas with automatic shelf bin-packing."""

    def __init__(self, width: int = 512, height: int = 512):
        self.width = width
        self.height = height
        self.albedo = bytearray(width * height * 4)
        self.emissive = bytearray(width * height * 4)
        # Initialize emissive alpha to 255, RGB to 0
        for i in range(0, len(self.emissive), 4):
            self.emissive[i + 3] = 255
        self._cx = 1
        self._cy = 1
        self._row_h = 0
        self._tile_cache: Dict[str, Tuple[int, int, int, int]] = {}

    def alloc(self, w: int, h: int) -> Tuple[int, int]:
        w = max(1, w)
        h = max(1, h)
        if self._cx + w + 1 >= self.width:
            self._cx = 1
            self._cy += self._row_h + 2
            self._row_h = 0
        if self._cy + h + 1 >= self.height:
            self._grow_height(self.height * 2)
        ox, oy = self._cx, self._cy
        self._cx += w + 2
        self._row_h = max(self._row_h, h)
        return ox, oy

    def _grow_height(self, new_h: int) -> None:
        extra = (new_h - self.height) * self.width * 4
        self.albedo.extend(bytearray(extra))
        em_extra = bytearray(extra)
        for i in range(0, len(em_extra), 4):
            em_extra[i + 3] = 255
        self.emissive.extend(em_extra)
        self.height = new_h

    def set_px(self, x: int, y: int, col: RGBA, emit: Optional[RGB] = None) -> None:
        if x < 0 or y < 0 or x >= self.width or y >= self.height:
            return
        idx = (y * self.width + x) * 4
        self.albedo[idx] = col[0]
        self.albedo[idx + 1] = col[1]
        self.albedo[idx + 2] = col[2]
        self.albedo[idx + 3] = col[3]
        if emit is not None:
            self.emissive[idx] = emit[0]
            self.emissive[idx + 1] = emit[1]
            self.emissive[idx + 2] = emit[2]
            self.emissive[idx + 3] = 255

    def paint_shaded_tile(
        self,
        w: int,
        h: int,
        base: RGBA,
        emissive_strength: float = 0.0,
        style: str = "panel",
        accent: Optional[RGBA] = None,
    ) -> Tuple[int, int, int, int]:
        """Paint a rich stylized Blockbench pixel-art tile (bevel, vertical gradient, seams, noise)."""
        key = f"{w}x{h}_{base}_{emissive_strength:.2f}_{style}_{accent}"
        if key in self._tile_cache:
            return self._tile_cache[key]

        ox, oy = self.alloc(w, h)
        for py in range(h):
            fy = py / max(1, h - 1) if h > 1 else 0.5
            # Soft stylized top-lit gradient (classic Blockbench YSM AO look)
            grad = 1.09 - fy * 0.18
            for px in range(w):
                c = shade_color(base, grad)
                edge_x = (px == 0 or px == w - 1) and w >= 3
                edge_y = (py == 0 or py == h - 1) and h >= 3

                if style == "panel":
                    if py == 0 and h >= 3:
                        c = shade_color(base, 1.16)
                    elif py == h - 1 and h >= 3:
                        c = shade_color(base, 0.78)
                    elif edge_x:
                        c = shade_color(base, 0.87)
                    else:
                        # Subtle hand-painted pixel dither
                        n = ((px * 19 + py * 37) % 7) - 3
                        c = shade_color(c, 1.0 + n * 0.014)
                elif style == "hair":
                    # Crisp vertical hair strands!
                    strand = ((px * 29 + 7) % 5)
                    sf = 0.90 + strand * 0.048
                    c = shade_color(base, grad * sf)
                    if py == h - 1 and h >= 4:
                        c = shade_color(c, 0.80)
                    elif py == 1 and h >= 5 and (px % 3 == 1):
                        c = shade_color(c, 1.18)
                elif style == "fabric":
                    # Soft woven folds & stitching
                    fold = 0.95 + 0.085 * math.sin(px * 0.63 + py * 0.13)
                    fold += 0.03 * (((px + py // 2) % 2) * 2 - 1)
                    if w >= 8 and h >= 6 and px == 1 and py % 3:
                        fold *= 1.13
                    c = shade_color(base, grad * fold)
                    if edge_y and py == h - 1:
                        c = shade_color(c, 0.82)
                elif style == "metal":
                    if py == 0 and h >= 3:
                        c = shade_color(base, 1.24)
                    elif py == h - 1 and h >= 3:
                        c = shade_color(base, 0.72)
                    elif edge_x:
                        c = shade_color(base, 0.82)
                    elif w >= 6 and h >= 6 and px in (1, w - 2) and py in (1, h - 2):
                        c = shade_color(base, 0.65)  # corner rivets!
                    else:
                        brush = ((py * 11 + px // 7) % 9 - 4) * 0.012
                        c = shade_color(c, 1.0 + brush)
                        if w >= 10 and h >= 6:
                            if py == h-3 and 2 < px < w-3:
                                c = shade_color(c, 0.74)
                            if py == 1 and 1 < px < w//2:
                                c = mix_color(c, (186, 201, 211, base[3]), 0.19)
                elif style == "concrete":
                    grit = ((px*17 + py*31 + (px*py)%13) % 11 - 5) * 0.021
                    c = shade_color(c, 1.0 + grit - 0.18 * (edge_x or edge_y))
                elif style == "hazard":
                    # Yellow/black diagonal caution stripes!
                    stripe = ((px + py) // 2) % 2 == 0
                    c = hex_rgba("#F5B818") if stripe else hex_rgba("#1C1D24")
                    if edge_x or edge_y:
                        c = shade_color(c, 0.82)
                elif style == "hex_shield":
                    # Translucent amber hexagonal energy barrier!
                    hx = px % 4
                    hy = py % 4
                    is_border = px == 0 or py == 0 or px == w - 1 or py == h - 1
                    is_hex = (hx == 0 and hy in (1, 2)) or (hy == 0 and hx in (1, 2)) or (hx == 3 and hy == 3)
                    if is_border:
                        c = (255, 224, 110, 245)
                    elif is_hex:
                        c = (255, 195, 64, 215)
                    else:
                        c = (255, 138, 28, 128)
                elif style == "stripe" and accent is not None:
                    if w >= 4 and (px == w // 2 or px == (w // 2) - 1):
                        c = accent
                elif style == "glow":
                    # Bright emissive neon with white-hot core pixel
                    core = (not edge_x and not edge_y) and w >= 3 and h >= 3
                    c = mix_color(base, (255, 255, 255, base[3]), 0.35 if core else 0.0)

                emit_rgb: Optional[RGB] = None
                if emissive_strength > 0.0:
                    emit_rgb = (
                        clamp8(c[0] * emissive_strength),
                        clamp8(c[1] * emissive_strength),
                        clamp8(c[2] * emissive_strength),
                    )
                elif style == "hex_shield":
                    f = 0.95 if (px == 0 or py == 0 or px == w - 1 or py == h - 1) else 0.65
                    emit_rgb = (clamp8(c[0] * f), clamp8(c[1] * f), clamp8(c[2] * f))
                self.set_px(ox + px, oy + py, c, emit_rgb)

        self.pad_tile(ox, oy, w, h)
        rect = (ox, oy, w, h)
        self._tile_cache[key] = rect
        return rect

    def paint_grid(
        self,
        rows: List[str],
        palette: Dict[str, Tuple[RGBA, float]],
    ) -> Tuple[int, int, int, int]:
        """Paint an explicit 2D pixel-art sprite from ASCII rows & (RGBA, emissive_mult) palette."""
        h = len(rows)
        w = max(len(r) for r in rows)
        ox, oy = self.alloc(w, h)
        for py, row in enumerate(rows):
            for px, ch in enumerate(row):
                col, em = palette.get(ch, ((255, 0, 255, 255), 0.0))
                emit_rgb = (clamp8(col[0] * em), clamp8(col[1] * em), clamp8(col[2] * em)) if em > 0.0 else None
                self.set_px(ox + px, oy + py, col, emit_rgb)
        self.pad_tile(ox, oy, w, h)
        return (ox, oy, w, h)

    def pad_tile(self, x: int, y: int, w: int, h: int) -> None:
        # The shelf allocator reserves a one-texel gutter on all four sides.
        for pixels in (self.albedo, self.emissive):
            for row in range(y, y+h):
                a = (row*self.width+x)*4
                b = a+w*4
                pixels[a-4:a] = pixels[a:a+4]
                pixels[b:b+4] = pixels[b-4:b]
            span = (w+2)*4
            for dst_y, src_y in ((y-1, y), (y+h, y+h-1)):
                dst = (dst_y*self.width+x-1)*4
                src = (src_y*self.width+x-1)*4
                pixels[dst:dst+span] = pixels[src:src+span]

    def to_pngs(self) -> Tuple[bytes, bytes]:
        return encode_png_rgba(self.width, self.height, self.albedo), encode_png_rgba(self.width, self.height, self.emissive)


def _rot_vec(v: Tuple[float, float, float], rot_deg: Tuple[float, float, float]) -> Tuple[float, float, float]:
    """Rotate vector by Euler XYZ degrees."""
    x, y, z = v
    rx, ry, rz = (math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2]))
    if rx != 0.0:
        cx, sx = math.cos(rx), math.sin(rx)
        y, z = y * cx - z * sx, y * sx + z * cx
    if ry != 0.0:
        cy, sy = math.cos(ry), math.sin(ry)
        x, z = x * cy + z * sy, -x * sy + z * cy
    if rz != 0.0:
        cz, sz = math.cos(rz), math.sin(rz)
        x, y = x * cz - y * sz, x * sz + y * cz
    return (x, y, z)


class CuboidBox:
    def __init__(
        self,
        name: str,
        pos_from: Tuple[float, float, float],
        pos_to: Tuple[float, float, float],
        face_rects: Dict[str, Tuple[int, int, int, int]],
        rot_deg: Tuple[float, float, float] = (0.0, 0.0, 0.0),
        origin: Optional[Tuple[float, float, float]] = None,
        translucent: bool = False,
    ):
        self.name = name
        self.pos_from = pos_from
        self.pos_to = pos_to
        self.face_rects = face_rects  # keys: front(-Z), back(+Z), right(+X), left(-X), top(+Y), bottom(-Y)
        self.rot_deg = rot_deg
        self.origin = origin if origin is not None else (
            (pos_from[0] + pos_to[0]) * 0.5,
            (pos_from[1] + pos_to[1]) * 0.5,
            (pos_from[2] + pos_to[2]) * 0.5,
        )
        self.translucent = translucent


class PartNode:
    def __init__(self, name: str, pivot: Tuple[float, float, float] = (0.0, 0.0, 0.0), parent: Optional["PartNode"] = None):
        self.name = name
        self.pivot = pivot  # in pixel units relative to model root (absolute pivot position!)
        self.parent = parent
        self.children: List["PartNode"] = []
        self.boxes: List[CuboidBox] = []
        if parent is not None:
            parent.children.append(self)


class BlockbenchModel:
    """High-density hierarchical Blockbench cuboid model builder exporting both .glb and .bbmodel."""

    def __init__(self, name: str, px_scale: float = 0.058, tex_w: int = 256, tex_h: int = 256, texel_density: float = 1.0):
        self.name = name
        self.px_scale = px_scale
        self.texel_density = texel_density
        self.canvas = PixelCanvas(tex_w, tex_h)
        self.root = PartNode("Root", (0.0, 0.0, 0.0), None)
        self.parts: Dict[str, PartNode] = {"Root": self.root}
        self._box_counter = 0

    def add_part(self, name: str, pivot: Tuple[float, float, float], parent_name: str = "Root") -> PartNode:
        parent = self.parts[parent_name]
        p = PartNode(name, pivot, parent)
        self.parts[name] = p
        return p

    def add_box(
        self,
        part_name: str,
        x0: float,
        y0: float,
        z0: float,
        x1: float,
        y1: float,
        z1: float,
        color: str = "#FFFFFF",
        alpha: int = 255,
        emit: float = 0.0,
        style: str = "panel",
        rot: Tuple[float, float, float] = (0.0, 0.0, 0.0),
        origin: Optional[Tuple[float, float, float]] = None,
        face_overrides: Optional[Dict[str, Tuple[int, int, int, int]]] = None,
        face_colors: Optional[Dict[str, Tuple[str, float, str]]] = None,
        translucent: bool = False,
        label: str = "",
        uv_scale: float = 2.0,
    ) -> CuboidBox:
        """Add a cuboid in model pixel coordinates [x0..x1, y0..y1, z0..z1]."""
        if x0 > x1:
            x0, x1 = x1, x0
        if y0 > y1:
            y0, y1 = y1, y0
        if z0 > z1:
            z0, z1 = z1, z0

        dx, dy, dz = max(0.2, x1 - x0), max(0.2, y1 - y0), max(0.2, z1 - z0)
        rgba = hex_rgba(color, alpha)

        def dim_px(val: float) -> int:
            return max(2, min(48, int(round(val * uv_scale * self.texel_density))))

        face_dims = {
            "front": (dim_px(dx), dim_px(dy)),
            "back": (dim_px(dx), dim_px(dy)),
            "right": (dim_px(dz), dim_px(dy)),
            "left": (dim_px(dz), dim_px(dy)),
            "top": (dim_px(dx), dim_px(dz)),
            "bottom": (dim_px(dx), dim_px(dz)),
        }

        face_rects: Dict[str, Tuple[int, int, int, int]] = {}
        # Subtle directional lighting baked into faces (classic crisp voxel look!)
        dir_shade = {"top": 1.07, "front": 1.02, "right": 0.96, "left": 0.94, "back": 0.92, "bottom": 0.78}

        for fname, (fw, fh) in face_dims.items():
            if face_overrides and fname in face_overrides:
                face_rects[fname] = face_overrides[fname]
            elif face_colors and fname in face_colors:
                fc_hex, fc_emit, fc_style = face_colors[fname]
                face_rects[fname] = self.canvas.paint_shaded_tile(fw, fh, hex_rgba(fc_hex, alpha), fc_emit, fc_style)
            else:
                baked = shade_color(rgba, dir_shade[fname]) if emit <= 0.0 else rgba
                face_rects[fname] = self.canvas.paint_shaded_tile(fw, fh, baked, emit, style)

        self._box_counter += 1
        bname = label if label else f"{part_name}_b{self._box_counter}"
        box = CuboidBox(bname, (x0, y0, z0), (x1, y1, z1), face_rects, rot, origin, translucent)
        self.parts[part_name].boxes.append(box)
        return box

    def count_boxes(self) -> int:
        return self._box_counter

    # ---------------------------------------------------------------------
    # GLTF 2.0 (.GLB) BINARY EXPORTER
    # ---------------------------------------------------------------------
    def export_glb(self, out_path: str) -> None:
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        albedo_png, emissive_png = self.canvas.to_pngs()
        tw, th = float(self.canvas.width), float(self.canvas.height)
        sc = self.px_scale

        bin_data = bytearray()
        buffer_views: List[dict] = []
        accessors: List[dict] = []
        meshes: List[dict] = []
        nodes: List[dict] = []

        def pad4(buf: bytearray) -> None:
            while len(buf) % 4 != 0:
                buf.append(0)

        def add_view(raw: bytes, target: Optional[int] = None) -> int:
            pad4(bin_data)
            offset = len(bin_data)
            bin_data.extend(raw)
            bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw)}
            if target is not None:
                bv["target"] = target
            idx = len(buffer_views)
            buffer_views.append(bv)
            return idx

        def add_accessor(bv_idx: int, comp_type: int, count: int, acc_type: str, mn=None, mx=None) -> int:
            acc = {
                "bufferView": bv_idx,
                "componentType": comp_type,
                "count": count,
                "type": acc_type,
            }
            if mn is not None:
                acc["min"] = mn
            if mx is not None:
                acc["max"] = mx
            idx = len(accessors)
            accessors.append(acc)
            return idx

        # Embed PNG images directly in GLB binary chunk!
        alb_bv = add_view(albedo_png)
        emi_bv = add_view(emissive_png)

        def build_primitive(boxes: List[CuboidBox], pivot: Tuple[float, float, float], mat_idx: int) -> Optional[dict]:
            if not boxes:
                return None
            positions: List[float] = []
            normals: List[float] = []
            uvs: List[float] = []
            indices: List[int] = []
            v_count = 0

            px0, py0, pz0 = pivot
            min_p = [1e9, 1e9, 1e9]
            max_p = [-1e9, -1e9, -1e9]

            for b in boxes:
                x0, y0, z0 = b.pos_from
                x1, y1, z1 = b.pos_to
                ox, oy, oz = b.origin
                rot = b.rot_deg

                # Verified outward CCW quads for all 6 faces
                faces = [
                    ("front",  (0.0, 0.0, -1.0), [(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)]),
                    ("back",   (0.0, 0.0,  1.0), [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]),
                    ("right",  (1.0, 0.0,  0.0), [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)]),
                    ("left",   (-1.0, 0.0, 0.0), [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)]),
                    ("top",    (0.0, 1.0,  0.0), [(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)]),
                    ("bottom", (0.0, -1.0, 0.0), [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]),
                ]

                for fname, nrm, verts in faces:
                    rx, ry, rw, rh = b.face_rects[fname]
                    # Inset UV slightly by 0.08 px to eliminate atlas bleeding even at glancing angles
                    u0 = (rx + 0.08) / tw
                    u1 = (rx + rw - 0.08) / tw
                    v0 = (ry + 0.08) / th
                    v1 = (ry + rh - 0.08) / th
                    face_uvs = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]

                    rn = _rot_vec(nrm, rot)
                    nlen = math.sqrt(rn[0] * rn[0] + rn[1] * rn[1] + rn[2] * rn[2]) or 1.0
                    rn = (rn[0] / nlen, rn[1] / nlen, rn[2] / nlen)

                    for vi in range(4):
                        vx, vy, vz = verts[vi]
                        rv = _rot_vec((vx - ox, vy - oy, vz - oz), rot)
                        lx = (rv[0] + ox - px0) * sc
                        ly = (rv[1] + oy - py0) * sc
                        lz = (rv[2] + oz - pz0) * sc
                        positions.extend((lx, ly, lz))
                        normals.extend(rn)
                        uvs.extend(face_uvs[vi])
                        if lx < min_p[0]: min_p[0] = lx
                        if ly < min_p[1]: min_p[1] = ly
                        if lz < min_p[2]: min_p[2] = lz
                        if lx > max_p[0]: max_p[0] = lx
                        if ly > max_p[1]: max_p[1] = ly
                        if lz > max_p[2]: max_p[2] = lz

                    indices.extend((v_count, v_count + 1, v_count + 2, v_count, v_count + 2, v_count + 3))
                    v_count += 4

            pos_bv = add_view(struct.pack(f"<{len(positions)}f", *positions), 34962)
            nrm_bv = add_view(struct.pack(f"<{len(normals)}f", *normals), 34962)
            uv_bv = add_view(struct.pack(f"<{len(uvs)}f", *uvs), 34962)
            idx_bv = add_view(struct.pack(f"<{len(indices)}I", *indices), 34963)

            pos_acc = add_accessor(pos_bv, 5126, v_count, "VEC3", min_p, max_p)
            nrm_acc = add_accessor(nrm_bv, 5126, v_count, "VEC3")
            uv_acc = add_accessor(uv_bv, 5126, v_count, "VEC2")
            idx_acc = add_accessor(idx_bv, 5125, len(indices), "SCALAR")

            return {
                "attributes": {"POSITION": pos_acc, "NORMAL": nrm_acc, "TEXCOORD_0": uv_acc},
                "indices": idx_acc,
                "material": mat_idx,
            }

        def build_node_recursive(part: PartNode) -> int:
            node_idx = len(nodes)
            par_piv = part.parent.pivot if part.parent is not None else (0.0, 0.0, 0.0)
            rel_t = [
                (part.pivot[0] - par_piv[0]) * sc,
                (part.pivot[1] - par_piv[1]) * sc,
                (part.pivot[2] - par_piv[2]) * sc,
            ]
            node_dict: dict = {"name": part.name}
            if abs(rel_t[0]) > 1e-6 or abs(rel_t[1]) > 1e-6 or abs(rel_t[2]) > 1e-6:
                node_dict["translation"] = rel_t

            opaque_boxes = [b for b in part.boxes if not b.translucent]
            trans_boxes = [b for b in part.boxes if b.translucent]
            prims: List[dict] = []
            p_op = build_primitive(opaque_boxes, part.pivot, 0)
            if p_op is not None:
                prims.append(p_op)
            p_tr = build_primitive(trans_boxes, part.pivot, 1)
            if p_tr is not None:
                prims.append(p_tr)
            if prims:
                mesh_idx = len(meshes)
                meshes.append({"name": f"{part.name}_Mesh", "primitives": prims})
                node_dict["mesh"] = mesh_idx

            nodes.append(node_dict)
            if part.children:
                child_indices = [build_node_recursive(ch) for ch in part.children]
                nodes[node_idx]["children"] = child_indices
            return node_idx

        root_idx = build_node_recursive(self.root)
        pad4(bin_data)

        gltf = {
            "asset": {"version": "2.0", "generator": "ULTRA-SHIFT Blockbench-glTF Builder"},
            "extensionsUsed": ["KHR_materials_emissive_strength"],
            "scene": 0,
            "scenes": [{"name": self.name, "nodes": [root_idx]}],
            "nodes": nodes,
            "meshes": meshes,
            "buffers": [{"byteLength": len(bin_data)}],
            "bufferViews": buffer_views,
            "accessors": accessors,
            "samplers": [{"magFilter": 9728, "minFilter": 9986, "wrapS": 33071, "wrapT": 33071}],
            "images": [
                {"bufferView": alb_bv, "mimeType": "image/png", "name": f"{self.name}_albedo"},
                {"bufferView": emi_bv, "mimeType": "image/png", "name": f"{self.name}_emissive"},
            ],
            "textures": [
                {"sampler": 0, "source": 0},
                {"sampler": 0, "source": 1},
            ],
            "materials": [
                {
                    "name": f"{self.name}_OpaquePixel",
                    "pbrMetallicRoughness": {
                        "baseColorTexture": {"index": 0},
                        "metallicFactor": 0.10,
                        "roughnessFactor": 0.78,
                    },
                    "emissiveTexture": {"index": 1},
                    "emissiveFactor": [1.0, 1.0, 1.0],
                    "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.6}},
                    "alphaMode": "OPAQUE",
                },
                {
                    "name": f"{self.name}_TranslucentPixel",
                    "pbrMetallicRoughness": {
                        "baseColorTexture": {"index": 0},
                        "metallicFactor": 0.05,
                        "roughnessFactor": 0.18,
                    },
                    "emissiveTexture": {"index": 1},
                    "emissiveFactor": [1.0, 1.0, 1.0],
                    "extensions": {"KHR_materials_emissive_strength": {"emissiveStrength": 2.8}},
                    "alphaMode": "BLEND",
                    "doubleSided": True,
                },
            ],
        }

        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        while len(json_bytes) % 4 != 0:
            json_bytes += b" "

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
        header = struct.pack("<III", 0x46546C67, 2, total_len)
        json_chunk = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
        bin_chunk = struct.pack("<II", len(bin_data), 0x004E4942) + bytes(bin_data)

        with open(out_path, "wb") as f:
            f.write(header + json_chunk + bin_chunk)

    # ---------------------------------------------------------------------
    # BLOCKBENCH (.BBMODEL) EXPORTER (so user can open & tweak in Blockbench!)
    # ---------------------------------------------------------------------
    def export_bbmodel(self, out_path: str) -> None:
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        albedo_png, _ = self.canvas.to_pngs()
        b64 = base64.b64encode(albedo_png).decode("ascii")

        elements: List[dict] = []
        uuid_seq = [1000]

        def next_uuid() -> str:
            uuid_seq[0] += 1
            return f"00000000-0000-4000-8000-{uuid_seq[0]:012d}"

        face_map = {
            "front": "north",
            "back": "south",
            "right": "east",
            "left": "west",
            "top": "up",
            "bottom": "down",
        }

        def build_outliner(part: PartNode) -> dict:
            group_uuid = next_uuid()
            children_entries: List = []
            for b in part.boxes:
                el_uuid = next_uuid()
                bb_faces = {}
                for fname, bb_dir in face_map.items():
                    rx, ry, rw, rh = b.face_rects[fname]
                    bb_faces[bb_dir] = {"uv": [rx, ry, rx + rw, ry + rh], "texture": 0}
                elements.append({
                    "name": b.name,
                    "box_uv": False,
                    "rescale": False,
                    "from": [round(b.pos_from[0], 3), round(b.pos_from[1], 3), round(b.pos_from[2], 3)],
                    "to": [round(b.pos_to[0], 3), round(b.pos_to[1], 3), round(b.pos_to[2], 3)],
                    "origin": [round(b.origin[0], 3), round(b.origin[1], 3), round(b.origin[2], 3)],
                    "rotation": [round(b.rot_deg[0], 2), round(b.rot_deg[1], 2), round(b.rot_deg[2], 2)],
                    "faces": bb_faces,
                    "uuid": el_uuid,
                })
                children_entries.append(el_uuid)
            for ch in part.children:
                children_entries.append(build_outliner(ch))
            return {
                "name": part.name,
                "origin": [round(part.pivot[0], 3), round(part.pivot[1], 3), round(part.pivot[2], 3)],
                "rotation": [0, 0, 0],
                "uuid": group_uuid,
                "export": True,
                "visibility": True,
                "children": children_entries,
            }

        outliner = [build_outliner(self.root)]
        bb = {
            "meta": {"format_version": "4.10", "model_format": "free", "box_uv": False},
            "name": self.name,
            "model_identifier": self.name,
            "visible_box": [1, 1, 0],
            "resolution": {"width": self.canvas.width, "height": self.canvas.height},
            "elements": elements,
            "outliner": outliner,
            "textures": [
                {
                    "path": f"{self.name}.png",
                    "name": f"{self.name}.png",
                    "id": "0",
                    "width": self.canvas.width,
                    "height": self.canvas.height,
                    "uv_width": self.canvas.width,
                    "uv_height": self.canvas.height,
                    "mode": "bitmap",
                    "saved": True,
                    "source": f"data:image/png;base64,{b64}",
                }
            ],
        }
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(bb, f, indent=2)
