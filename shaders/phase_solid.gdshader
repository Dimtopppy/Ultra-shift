shader_type spatial;
// Solid active Monument Valley / Graphic Ink-Pop Phase Architecture (single-pass unshaded!)
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec4 phase_color : source_color = vec4(0.0, 0.96, 1.0, 1.0);
uniform float is_wallrun : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float light_theme : hint_range(0.0, 1.0) = 0.0;
uniform vec3 box_size = vec3(4.0, 0.7, 4.0);

varying vec3 v_local;
varying vec2 face_uv;
varying float side_face;

void vertex() {
	v_local = VERTEX;
	side_face = 1.0 - abs(NORMAL.y);
	face_uv = abs(NORMAL.y) > 0.5 ? VERTEX.xz : (abs(NORMAL.x) > 0.5 ? VERTEX.zy : VERTEX.xy);
}

void fragment() {
	vec3 half_sz = max(box_size * 0.5, vec3(0.05));
	vec3 d_edge = half_sz - abs(v_local);
	float min_xy = min(d_edge.x, d_edge.y);
	float min_yz = min(d_edge.y, d_edge.z);
	float min_xz = min(d_edge.x, d_edge.z);
	float edge_d = min(max(d_edge.x, min_yz), min(max(d_edge.y, min_xz), max(d_edge.z, min_xy)));

	// Crisp outer comic black ink border + bright inner neon cel frame!
	float ink_border = 1.0 - smoothstep(0.035, 0.055, edge_d);
	float neon_frame = (1.0 - smoothstep(0.11, 0.14, edge_d)) * (1.0 - ink_border);

	vec2 cell = face_uv * 0.68;
	vec2 d = 0.5 - abs(fract(cell) - 0.5);
	float aa = max(max(fwidth(cell.x), fwidth(cell.y)), 0.004);
	float grid_line = (1.0 - smoothstep(0.0, 0.018 + aa, min(d.x, d.y))) / (1.0 + 16.0 * aa);

	// Rotated Ben-Day halftone dots inside phase block
	vec2 h_rot = vec2((face_uv.x - face_uv.y) * 5.0, (face_uv.x + face_uv.y) * 5.0);
	float h_dot = step(0.65, sin(h_rot.x * 6.283) * cos(h_rot.y * 6.283));

	// Directional animated Ghostrunner chevrons for Phase Wall-Run panels!
	float chev = 0.0;
	if (is_wallrun > 0.5 && side_face > 0.5) {
		float run_axis = face_uv.x;
		vec2 cuv = fract(vec2(run_axis * 0.34 + TIME * 0.7, (v_local.y + half_sz.y) / max(box_size.y, 0.5)));
		float vy = abs(cuv.y - 0.5) * 2.0;
		float shape = abs(fract(cuv.x + vy * 0.45) - 0.5);
		chev = (1.0 - smoothstep(0.08, 0.13, shape)) * step(vy, 0.70);
	}

	vec3 col = phase_color.rgb;
	vec3 body_dark = mix(vec3(0.06, 0.05, 0.16), col * 0.42, 0.55 + h_dot * 0.18);
	vec3 body_light = mix(vec3(0.82, 0.90, 0.94), col * 0.65 + vec3(0.22), 0.55 + h_dot * 0.15);
	vec3 base = mix(body_dark, body_light, light_theme);

	base = mix(base, col * 1.15, clamp(neon_frame + grid_line * 0.45 + chev * 1.25 + flash_amount, 0.0, 1.0));
	base = mix(base, vec3(0.02, 0.01, 0.05), ink_border);
	ALBEDO = base;
}
