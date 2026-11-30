extends SceneTree
## Offline texture preprocessor (run headless):
##   godot --headless --path <project> --script res://tools/preprocess_textures.gd
## Chroma-keys pure-green (#00FF00) backgrounds into clean RGBA PNG decals with green despill.

const JOBS := [
	["res://tools/raw/graffiti_shift_mural.jpg", "res://assets/textures/decal_graffiti_shift.png"],
]

func _init() -> void:
	for job in JOBS:
		_key_green(String(job[0]), String(job[1]))
	quit()

func _key_green(src_path: String, dst_path: String) -> void:
	var img := Image.load_from_file(ProjectSettings.globalize_path(src_path))
	if img == null or img.is_empty():
		push_error("Failed to load " + src_path)
		return
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			var max_rb: float = maxf(c.r, c.b)
			var greenness: float = c.g - max_rb
			var a: float = 1.0 - smoothstep(0.18, 0.42, greenness)
			if a < 1.0:
				# Despill: clamp green channel so edges don't glow lime
				c.g = minf(c.g, max_rb + 0.04)
			c.a = a
			img.set_pixel(x, y, c)
	# Trim to a power-friendly size & save
	var err := img.save_png(ProjectSettings.globalize_path(dst_path))
	print("[KEYED] ", dst_path, " ", w, "x", h, " err=", err)
