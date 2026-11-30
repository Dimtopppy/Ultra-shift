shader_type spatial;
// Single-pass Graphic Ink-Pop Cel & Spider-Verse Ben-Day Halftone Architectural Shader.
// render_mode unshaded bypasses ALL multi-pass forward point-light overhead on WebGL2!
render_mode unshaded, cull_back;

uniform sampler2D color_map : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 lit_color : source_color = vec4(0.16, 0.12, 0.34, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.06, 0.04, 0.16, 1.0);
uniform vec4 ink_color : source_color = vec4(0.02, 0.01, 0.05, 1.0);
uniform vec4 accent_color : source_color = vec4(0.08, 0.94, 1.0, 1.0);

uniform float repeats_per_meter = 0.30;
uniform float tex_influence : hint_range(0.0, 0.6) = 0.16;
uniform float ink_px : hint_range(0.5, 5.0) = 2.5;
uniform float accent_strength : hint_range(0.0, 2.0) = 0.85;
uniform float grid_strength : hint_range(0.0, 1.0) = 0.32;
uniform float halftone_strength : hint_range(0.0, 1.0) = 0.65;
uniform float blackout_mul : hint_range(0.05, 1.2) = 1.0;
uniform vec3 sun_dir = vec3(-0.46, 0.76, 0.46);

varying vec2 v_face_uv;
varying vec3 v_world_nrm;
varying vec3 v_world_pos;

void vertex() {
	vec3 n = NORMAL;
	// Exact 0..1 per-face UV extraction for Godot 4 BoxMesh (verified across all 24 vertices!)
	if (n.z > 0.5) {
		v_face_uv = vec2(UV.x * 3.0, UV.y * 2.0);
	} else if (n.z < -0.5) {
		v_face_uv = vec2(UV.x * 3.0 - 2.0, UV.y * 2.0);
	} else if (n.x > 0.5) {
		v_face_uv = vec2(UV.x * 3.0 - 1.0, UV.y * 2.0);
	} else if (n.x < -0.5) {
		v_face_uv = vec2(UV.x * 3.0, UV.y * 2.0 - 1.0);
	} else if (n.y > 0.5) {
		v_face_uv = vec2(UV.x * 3.0 - 1.0, UV.y * 2.0 - 1.0);
	} else {
		v_face_uv = vec2(UV.x * 3.0 - 2.0, UV.y * 2.0 - 1.0);
	}

	vec3 u;
	vec3 down;
	if (abs(n.y) > 0.5) {
		u = vec3(1.0, 0.0, 0.0);
		down = vec3(0.0, 0.0, sign(n.y));
	} else {
		u = abs(n.x) > 0.5 ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0);
		down = vec3(0.0, -1.0, 0.0);
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 meters = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	UV = vec2(dot(meters, u), dot(meters, down)) * repeats_per_meter;
}

void fragment() {
	vec4 paint = texture(color_map, UV);

	// 1. Analytic Two-Tone Graphic Cel-Shading + Rotated Ben-Day Halftone Dot Band
	float ndotl = dot(normalize(v_world_nrm), normalize(sun_dir));
	float is_wall = 1.0 - step(0.5, abs(v_world_nrm.y));

	// 45-degree rotated metric Ben-Day comic halftone dot grid (Nyquist anti-aliased to prevent shimmer!)
	vec2 h_uv = UV * 7.5;
	vec2 h_rot = vec2(h_uv.x * 0.7071 - h_uv.y * 0.7071, h_uv.x * 0.7071 + h_uv.y * 0.7071);
	float h_aa = max(fwidth(h_rot.x), fwidth(h_rot.y));
	float dot_wave = (sin(h_rot.x * 6.28318) * cos(h_rot.y * 6.28318)) * 0.5 + 0.5;
	float dot_fade = 1.0 - smoothstep(0.16, 0.42, h_aa);

	// Crisp cel light factor + comic halftone gradient at wall bases & deck margins
	float base_light = smoothstep(-0.12, 0.22, ndotl);
	float wall_grad = is_wall * smoothstep(0.48, 0.98, v_face_uv.y);
	float deck_margin = (1.0 - is_wall) * (1.0 - smoothstep(0.02, 0.22, min(min(v_face_uv.x, 1.0 - v_face_uv.x), min(v_face_uv.y, 1.0 - v_face_uv.y))));
	float tone_drive = clamp(base_light - wall_grad * 0.62 - deck_margin * 0.34, 0.0, 1.0);

	float cel_thresh = 0.42 + (dot_wave - 0.5) * 0.40 * halftone_strength * dot_fade;
	float cel_aa = clamp(h_aa * 0.28 + 0.018, 0.018, 0.14);
	float cel_step = smoothstep(cel_thresh - cel_aa, cel_thresh + cel_aa, tone_drive);
	vec3 col = mix(shadow_color.rgb, lit_color.rgb, cel_step);

	// Subtle stylized motif modulation from tile map (smoothly stepped so mip transitions never pop!)
	float motif_luma = dot(paint.rgb, vec3(0.3333));
	float motif_step = smoothstep(0.32, 0.44, motif_luma) * 0.08 - (1.0 - smoothstep(0.14, 0.24, motif_luma)) * 0.08;
	col *= (1.0 + motif_step * (tex_influence * 4.0));

	// 2. Anti-Aliased Vector Drafting Grid Lines (crisp nearby, auto-faded at grazing distance!)
	vec2 g_cell = UV * 1.5;
	vec2 g_dist = 0.5 - abs(fract(g_cell) - 0.5);
	float g_aa = max(max(fwidth(g_cell.x), fwidth(g_cell.y)), 0.003);
	float grid_line = (1.0 - smoothstep(0.0, 0.018 + g_aa, min(g_dist.x, g_dist.y))) / (1.0 + 16.0 * g_aa);
	col = mix(col, mix(ink_color.rgb, accent_color.rgb, 0.38), grid_line * grid_strength);

	// Preserve glowing fixture pixels baked in color_map alpha
	col += paint.rgb * (1.0 - paint.a) * 1.35;
	col *= blackout_mul;

	// 3. Screen-Space Pixel-Crisp 3D Box Ink Outline + Inset Graphic Accent Pin-Stripe!
	vec2 fw = max(fwidth(v_face_uv), vec2(0.00035));
	vec2 edge_px = min(v_face_uv, vec2(1.0) - v_face_uv) / fw;
	float d_px = min(edge_px.x, edge_px.y);
	float face_px = 0.5 / max(fw.x, fw.y);
	float outline_vis = smoothstep(4.5, 11.0, face_px);

	// Inner vibrant graphic pin-stripe (4.2..5.7 px from 3D edge on medium/large panels)
	float pin_vis = smoothstep(14.0, 26.0, face_px);
	float inner_pin = (1.0 - smoothstep(4.9, 6.0, d_px)) * smoothstep(3.3, 4.3, d_px) * pin_vis;
	col = mix(col, accent_color.rgb * (0.85 + 0.35 * accent_strength), inner_pin * clamp(accent_strength, 0.0, 1.0));

	// Outer comic book ink contour (razor-sharp on every 3D slab, wall, pillar & tower!)
	float outer_ink = (1.0 - smoothstep(ink_px - 0.65, ink_px + 0.65, d_px)) * outline_vis;
	col = mix(col, ink_color.rgb, outer_ink);

	ALBEDO = col;
}
