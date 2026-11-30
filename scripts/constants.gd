class_name ShiftConst
extends RefCounted

# Per-Stage Signature [SHIFT] Perspective Modes
enum ShiftMode {
	DIM_ORTHO = 1,    # Stage 01: 8.5° Pseudo-Ortho Top-Down <-> 3D First-Person (Monument Valley x Echochrome)
	HOST_POSSESS = 2, # Stage 02: Slitterhead-style Consciousness Hop / Enemy Possession
	MECH_MORPH = 3,   # Stage 03: Zero-G Pilot FP <-> IRON-SHIFT Exo-Mech Cockpit
	BOSS_HIJACK = 4,  # Stage 04: Hunter FP <-> SAROS Boss Sovereign POV Hijack
}

# Physics Collision Layers (bitmasks)
const COL_WALL: int = 1        # Layer 1: Walls, floor, closed gates, glass
const COL_PLAYER: int = 2      # Layer 2: Player body
const COL_ENEMY: int = 4       # Layer 3: Enemy torso body
const COL_WEAKPOINT: int = 8   # Layer 4: Enemy heads, ceiling turrets, high relays, data shards
const COL_SHIELD: int = 16     # Layer 5: Enemy front ballistic shield
const COL_LOW_COVER: int = 32  # Layer 6: Low tables/consoles (blocks walk, bullets fly over)
const COL_OCCLUSION: int = 64  # Layer 7: Echochrome overhead occlusion beams (blocks TD camera sight, not walking)

# Visual Render Layers (Camera3D.cull_mask & VisualInstance3D.layers)
const VIS_WORLD: int = 1       # Layer 1: Shared 3D world, walls, enemies, beams
const VIS_CEILING: int = 2     # Layer 2: Ceiling, ceiling turrets, FP-only vertical signs/clues
const VIS_PLAYER_3P: int = 4   # Layer 3: Player 3rd-person mesh
const VIS_PLAYER_FP: int = 8   # Layer 4: First-person gun viewmodel
const VIS_TACTICAL: int = 16   # Layer 5: Top-down vision cones, laser floor reticle
const VIS_ACTORS: int = 32     # Layer 6: Enemy bodies (excluded from wall graffiti decals)

const CULL_TOPDOWN: int = VIS_WORLD | VIS_PLAYER_3P | VIS_TACTICAL | VIS_ACTORS
const CULL_FIRSTPERSON: int = VIS_WORLD | VIS_CEILING | VIS_PLAYER_FP | VIS_ACTORS
const CULL_REMOTE_POV: int = VIS_WORLD | VIS_CEILING | VIS_PLAYER_3P | VIS_ACTORS

# Synthwave / Hotline Miami Neon Palette
const COL_MAGENTA := Color(1.0, 0.12, 0.56)
const COL_CYAN := Color(0.0, 0.96, 1.0)
const COL_RED := Color(1.0, 0.14, 0.24)
const COL_AMBER := Color(1.0, 0.78, 0.08)
const COL_GREEN := Color(0.15, 1.0, 0.55)
const COL_VIOLET := Color(0.55, 0.2, 1.0)
const COL_FLOOR_DARK := Color(0.06, 0.04, 0.12)
const COL_WALL_DARK := Color(0.09, 0.07, 0.17)

const GUN_HEIGHT_TD: float = 1.22
const EYE_HEIGHT_FP: float = 1.66
const CEILING_HEIGHT: float = 4.4

static var _cached_ui_font: Font = null
static var _cached_display_font: Font = null
static var _cached_mono_font: Font = null
static var _cached_cjk_fallback: Font = null

static func invalidate_font_cache() -> void:
	_cached_ui_font = null
	_cached_display_font = null
	_cached_mono_font = null

static func _get_cjk_fallback() -> Font:
	if _cached_cjk_fallback == null:
		if ResourceLoader.exists("res://assets/fonts/NotoSansCJK-Subset.ttf"):
			_cached_cjk_fallback = load("res://assets/fonts/NotoSansCJK-Subset.ttf") as Font
	return _cached_cjk_fallback

static var _cached_mono_fallback: Font = null

static func _get_mono_fallback() -> Font:
	if _cached_mono_fallback == null:
		if ResourceLoader.exists("res://assets/fonts/JetBrainsMono-Bold.ttf"):
			_cached_mono_fallback = load("res://assets/fonts/JetBrainsMono-Bold.ttf") as Font
	return _cached_mono_fallback

static func _make_bundled_font(primary_path: String, fallback_names: Array[String], weight: int) -> Font:
	# Works identically on Web (HTML5/WASM — where OS SystemFonts are unavailable!) and Desktop!
	var cjk: Font = _get_cjk_fallback()
	var mono_fb: Font = _get_mono_fallback()
	if ResourceLoader.exists(primary_path):
		var f: FontFile = load(primary_path) as FontFile
		if f != null:
			var fv := FontVariation.new()
			fv.base_font = f
			var fbs: Array[Font] = []
			if cjk != null:
				fbs.append(cjk)
			if mono_fb != null and primary_path != "res://assets/fonts/JetBrainsMono-Bold.ttf":
				fbs.append(mono_fb)
			if not OS.has_feature("web"):
				var sf := SystemFont.new()
				sf.font_names = _font_order_for_lang(fallback_names)
				sf.font_weight = weight
				fbs.append(sf)
			fv.fallbacks = fbs
			return fv
	if cjk != null:
		return cjk
	var sf_only := SystemFont.new()
	sf_only.font_names = _font_order_for_lang(fallback_names)
	sf_only.font_weight = weight
	sf_only.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return sf_only

static func _font_order_for_lang(primary_latin: Array[String]) -> PackedStringArray:
	var arr: PackedStringArray = PackedStringArray()
	var code: String = ShiftLoc.lang
	if code == "ja":
		for f in ["Noto Sans JP", "Yu Gothic UI", "Meiryo UI"]:
			arr.append(f)
		for f in primary_latin:
			arr.append(f)
		arr.append("Microsoft YaHei UI")
	elif code == "zh":
		for f in ["Microsoft YaHei UI", "Noto Sans SC", "Microsoft YaHei"]:
			arr.append(f)
		for f in primary_latin:
			arr.append(f)
		arr.append("Noto Sans JP")
	else:
		for f in primary_latin:
			arr.append(f)
		for f in ["Noto Sans JP", "Microsoft YaHei UI", "Yu Gothic UI"]:
			arr.append(f)
	return arr

static func get_ui_font() -> Font:
	if _cached_ui_font == null:
		if ShiftLoc.lang == "ja" or ShiftLoc.lang == "zh":
			_cached_ui_font = _make_bundled_font("res://assets/fonts/NotoSansCJK-Subset.ttf", ["Segoe UI", "Bahnschrift", "Arial"], 600)
		else:
			_cached_ui_font = _make_bundled_font("res://assets/fonts/ChakraPetch-Bold.ttf", ["Segoe UI", "Bahnschrift", "Arial"], 600)
	return _cached_ui_font

static func get_display_font() -> Font:
	if _cached_display_font == null:
		if ShiftLoc.lang == "ja" or ShiftLoc.lang == "zh":
			_cached_display_font = _make_bundled_font("res://assets/fonts/NotoSansCJK-Subset.ttf", ["Bahnschrift", "Segoe UI", "Arial"], 700)
		else:
			_cached_display_font = _make_bundled_font("res://assets/fonts/ChakraPetch-Bold.ttf", ["Bahnschrift", "Segoe UI", "Arial"], 700)
	return _cached_display_font

static func get_mono_font() -> Font:
	if _cached_mono_font == null:
		_cached_mono_font = _make_bundled_font("res://assets/fonts/JetBrainsMono-Bold.ttf", ["Consolas", "Bahnschrift", "Segoe UI"], 700)
	return _cached_mono_font

