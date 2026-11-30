shader_type spatial;
// Y2K holographic foil / iridescent chrome: thin-film hue shift driven by view angle.
render_mode specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.82, 0.86, 0.95, 1.0);
uniform float film_strength = 0.85;
uniform float hue_scale = 2.4;
uniform float roughness_v = 0.12;
uniform float metallic_v = 0.95;
uniform float emission_boost = 0.18;

vec3 hue_ramp(float h) {
	h = fract(h);
	vec3 k = vec3(1.0, 2.0 / 3.0, 1.0 / 3.0);
	vec3 p = abs(fract(vec3(h) + k) * 6.0 - 3.0);
	return clamp(p - 1.0, 0.0, 1.0);
}

void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 1.6);
	// Bias toward the hot-pink -> cyan -> violet band for the game palette
	vec3 film = hue_ramp(fres * hue_scale + 0.78 + (VERTEX.y * 0.05));
	vec3 col = mix(base_color.rgb, film, film_strength * (0.35 + 0.65 * fres));
	ALBEDO = col;
	METALLIC = metallic_v;
	ROUGHNESS = roughness_v;
	EMISSION = film * fres * emission_boost;
}
