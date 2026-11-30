shader_type spatial;
// Animated holographic billboard: additive glow, scanlines, rolling refresh bar,
// RGB split, random glitch slices and boot flicker. Feed any ad texture.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D ad_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensity = 1.9;
uniform float scan_density = 180.0;
uniform float glitch_amount = 1.0;
uniform float seed = 0.0;
uniform float edge_glow = 1.6;
uniform vec4 edge_color : source_color = vec4(0.12, 0.94, 1.0, 1.0);

float h11(float n) { return fract(sin(n * 12.9898 + seed * 7.13) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	float t = TIME + seed * 17.3;

	// Random glitch bursts (horizontal slice displacement)
	float burst = step(0.955, h11(floor(t * 5.0)));
	float slice = floor(uv.y * 28.0);
	float shift = (h11(slice + floor(t * 24.0)) - 0.5) * 0.09 * burst * glitch_amount;
	uv.x += shift;

	float ca = 0.0025 + burst * 0.012;
	vec3 col;
	col.r = texture(ad_tex, clamp(uv + vec2(ca, 0.0), 0.0, 1.0)).r;
	col.g = texture(ad_tex, clamp(uv, 0.0, 1.0)).g;
	col.b = texture(ad_tex, clamp(uv - vec2(ca, 0.0), 0.0, 1.0)).b;

	// Scanlines + slow rolling refresh band + subtle flicker
	float scan = 0.72 + 0.28 * sin(uv.y * scan_density * 6.28318 + t * 3.0);
	float band = 1.0 + 0.35 * smoothstep(0.06, 0.0, abs(fract(uv.y + t * 0.11) - 0.5));
	float flick = 0.92 + 0.08 * sin(t * 41.0) * sin(t * 7.3);
	float dropout = 1.0 - 0.55 * step(0.992, h11(floor(t * 13.0) + 3.0));

	// Holo frame edges
	vec2 e = min(UV, 1.0 - UV);
	float edge = 1.0 - smoothstep(0.0, 0.01, min(e.x, e.y));
	float corner = step(min(e.x, e.y), 0.02) * step(max(e.x, e.y) , 0.08);

	vec3 outc = col * tint.rgb * scan * band * flick * dropout * intensity;
	outc += edge_color.rgb * (edge + corner) * edge_glow;
	ALBEDO = outc;
}
