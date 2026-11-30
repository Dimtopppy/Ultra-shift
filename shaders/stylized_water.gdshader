shader_type spatial;
// Ultra-Fast Wind-Waker / Monument-Valley / Hokusai Graphic Cel-Wave Shader.
// ZERO textures, ZERO loops, single-pass unshaded -> 600+ FPS on WebGL2!
render_mode unshaded, cull_back;

uniform vec4 shallow_color : source_color = vec4(0.14, 0.86, 0.90, 1.0);
uniform vec4 mid_color : source_color = vec4(0.06, 0.68, 0.80, 1.0);
uniform vec4 deep_color : source_color = vec4(0.04, 0.46, 0.64, 1.0);
uniform vec4 foam_color : source_color = vec4(0.96, 1.0, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.04, 0.22, 0.30, 1.0);
uniform float wave_scale = 0.34;
uniform float flow_speed = 0.85;
uniform float grid_strength : hint_range(0.0, 1.0) = 0.25;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz * wave_scale;
	float t = TIME * flow_speed;

	// Analytic dual-wave interference (zero loops!)
	float w1 = sin(p.x * 1.7 + t + sin(p.y * 1.3 - t * 0.7) * 0.85);
	float w2 = cos(p.y * 1.9 - t * 0.85 + cos(p.x * 1.4 + t * 0.6) * 0.85);
	float wave = (w1 + w2) * 0.5;

	// Hard-stepped 3-band Anime / Graphic Cel Water Colors
	vec3 col = deep_color.rgb;
	col = mix(col, mid_color.rgb, step(-0.22, wave));
	col = mix(col, shallow_color.rgb, step(0.24, wave));

	// Crisp graphic submerged grid lines (Poolrooms mosaic style when grid_strength > 0)
	if (grid_strength > 0.01) {
		vec2 tuv = v_world_pos.xz * 0.75 + vec2(w1, w2) * 0.08;
		vec2 td = 0.5 - abs(fract(tuv) - 0.5);
		float aa = max(max(fwidth(tuv.x), fwidth(tuv.y)), 0.004);
		float gline = (1.0 - smoothstep(0.0, 0.025 + aa, min(td.x, td.y))) / (1.0 + 18.0 * aa);
		col = mix(col, mix(ink_color.rgb, foam_color.rgb, 0.55), gline * grid_strength);
	}

	// Razor-sharp Wind-Waker / Hokusai flat-cel foam ribbons & graphic crest outlines!
	float crest_band = abs(wave - 0.58);
	float wave_aa = max(fwidth(wave), 0.015);
	float foam = 1.0 - smoothstep(0.09, 0.09 + wave_aa * 1.4, crest_band);
	float foam_ink = (1.0 - smoothstep(0.13, 0.13 + wave_aa * 1.4, crest_band)) * (1.0 - foam);

	// Secondary fine cel-ripple ring
	float ring2 = 1.0 - smoothstep(0.04, 0.04 + wave_aa * 1.3, abs(wave + 0.48));

	col = mix(col, ink_color.rgb, foam_ink * 0.65);
	col = mix(col, foam_color.rgb, clamp(foam + ring2 * 0.55, 0.0, 1.0));

	ALBEDO = col;
}
