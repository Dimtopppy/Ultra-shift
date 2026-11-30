shader_type spatial;
// Phased-out Monument Valley holographic wireframe ghost (non-solid alternate perspective route!)
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 phase_color : source_color = vec4(1.0, 0.12, 0.56, 1.0);
uniform float is_wallrun : hint_range(0.0, 1.0) = 0.0;
uniform float warn_overlap : hint_range(0.0, 1.0) = 0.0;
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
	float frame = 1.0 - smoothstep(0.03, 0.095, edge_d);

	// Face-local traces stay attached as the camera shifts. Fade subpixel lines.
	vec2 cell = face_uv * 0.68;
	vec2 d = 0.5 - abs(fract(cell) - 0.5);
	float aa = max(max(fwidth(cell.x), fwidth(cell.y)), 0.004);
	float grid_line = (1.0 - smoothstep(0.0, 0.016 + aa, min(d.x, d.y))) / (1.0 + 17.0 * aa);
	float trace_d = abs(abs(fract(cell.x) - 0.5) + d.y - 0.34);
	float trace = (1.0 - smoothstep(0.008, 0.023 + aa, trace_d)) / (1.0 + 24.0 * aa);
	float rim = 1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	rim *= rim;

	float chev = 0.0;
	if (is_wallrun > 0.5 && side_face > 0.5) {
		float run_axis = face_uv.x;
		vec2 cuv = fract(vec2(run_axis * 0.34 + TIME * 0.5, (v_local.y + half_sz.y) / max(box_size.y, 0.5)));
		float vy = abs(cuv.y - 0.5) * 2.0;
		float shape = abs(fract(cuv.x + vy * 0.45) - 0.5);
		chev = (1.0 - smoothstep(0.09, 0.16, shape)) * step(vy, 0.68);
	}

	vec3 col = mix(phase_color.rgb, vec3(1.0, 0.72, 0.1), warn_overlap * 0.85);
	ALBEDO = col * (1.25 + frame * 0.85) * (0.91 + 0.09 * sin(v_local.y * 12.0 - TIME * 3.0));
	ALPHA = clamp(frame * 0.46 + grid_line * 0.11 + trace * 0.045 + rim * 0.08 + chev * 0.22 + 0.04 + warn_overlap * 0.18, 0.04, 0.62);
}
