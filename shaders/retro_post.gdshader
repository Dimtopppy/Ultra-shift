shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear;
uniform float time_sec = 0.0;
uniform float chromatic_strength : hint_range(0.0, 0.03) = 0.00030;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float scanline_strength : hint_range(0.0, 0.4) = 0.042;
uniform float slowmo_amount : hint_range(0.0, 1.0) = 0.0;
uniform float rewind_amount : hint_range(0.0, 1.0) = 0.0;
uniform float shift_flash : hint_range(0.0, 1.0) = 0.0;
uniform float td_ortho_blend : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color = vec3(1.0, 0.12, 0.56);
uniform float post_theme : hint_range(0.0, 3.0) = 0.0; // 0=Cyber Night, 1=Dreamcore, 2=Orbital Space, 3=R'lyeh Abyss

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);

	// VHS Rewind horizontal tracking jitter & wave distortion
	if (rewind_amount > 0.001) {
		float band = sin(uv.y * 42.0 - time_sec * 28.0) * 0.5 + 0.5;
		float track_line = smoothstep(0.92, 1.0, sin(uv.y * 7.5 + time_sec * 11.0));
		float jitter = (hash12(vec2(floor(uv.y * 180.0), floor(time_sec * 45.0))) - 0.5);
		uv.x += (jitter * 0.018 + track_line * 0.025 * sin(uv.y * 90.0)) * rewind_amount;
		uv.y += sin(time_sec * 35.0 + uv.x * 12.0) * 0.002 * band * rewind_amount;
	}

	// Chromatic aberration (subtle normally, amplified on SHIFT, Slow-Mo, and Rewind)
	float ca = chromatic_strength + shift_flash * 0.012 + slowmo_amount * 0.0028 + rewind_amount * 0.011;
	vec2 ca_dir = centered * smoothstep(0.10, 0.70, dist) * ca * 1.6;
	if (rewind_amount > 0.01) {
		ca_dir += vec2(0.007 * rewind_amount, 0.0);
	}

	vec2 uv_r = clamp(uv + ca_dir, vec2(0.001), vec2(0.999));
	vec2 uv_g = clamp(uv, vec2(0.001), vec2(0.999));
	vec2 uv_b = clamp(uv - ca_dir, vec2(0.001), vec2(0.999));

	float r = texture(SCREEN_TEXTURE, uv_r).r;
	float g = texture(SCREEN_TEXTURE, uv_g).g;
	float b = texture(SCREEN_TEXTURE, uv_b).b;
	vec3 col = vec3(r, g, b);

	// Graphic Comic Ink Edge-Outline Filter (active in both FP and boosted in 2D Ortho!):
	{
		vec2 px = SCREEN_PIXEL_SIZE * 1.15;
		float l_c = dot(col, vec3(0.299, 0.587, 0.114));
		float l_r = dot(texture(SCREEN_TEXTURE, clamp(uv + vec2(px.x, 0.0), vec2(0.001), vec2(0.999))).rgb, vec3(0.299, 0.587, 0.114));
		float l_l = dot(texture(SCREEN_TEXTURE, clamp(uv - vec2(px.x, 0.0), vec2(0.001), vec2(0.999))).rgb, vec3(0.299, 0.587, 0.114));
		float l_u = dot(texture(SCREEN_TEXTURE, clamp(uv + vec2(0.0, px.y), vec2(0.001), vec2(0.999))).rgb, vec3(0.299, 0.587, 0.114));
		float l_d = dot(texture(SCREEN_TEXTURE, clamp(uv - vec2(0.0, px.y), vec2(0.001), vec2(0.999))).rgb, vec3(0.299, 0.587, 0.114));
		float edge_d = abs(l_r - l_l) + abs(l_u - l_d);
		float ink_k = smoothstep(0.14, 0.36, edge_d);
		// Crisp dark comic ink line on silhouettes & high-contrast edges in FP; glowing blueprint line in TD!
		vec3 fp_ink = vec3(0.02, 0.01, 0.05);
		vec3 td_ink = (post_theme > 0.5 && post_theme < 1.5) ? vec3(0.10, 0.68, 0.78) : vec3(0.12, 0.94, 1.0);
		col = mix(col, mix(fp_ink, td_ink, td_ortho_blend * 0.72), ink_k * mix(0.48, 0.62, td_ortho_blend));
		if (td_ortho_blend > 0.01) {
			col *= mix(1.0, mix(0.86, 1.04, smoothstep(0.12, 0.62, l_c)), td_ortho_blend);
		}
	}

	// Focus Slow-Mo cyber-cyan contrast grade
	if (slowmo_amount > 0.001) {
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 cool = mix(vec3(luma) * vec3(0.75, 0.96, 1.15), col, 0.68);
		col = mix(col, cool, slowmo_amount * 0.72);
	}

	// VHS Rewind tape tint + white static tracking lines
	if (rewind_amount > 0.001) {
		float noise = hash12(uv * vec2(420.0, 240.0) + vec2(time_sec * 60.0));
		float tracking_bar = smoothstep(0.965, 1.0, sin(uv.y * 14.0 + time_sec * 16.0));
		float tracking_bar2 = smoothstep(0.985, 1.0, sin(uv.y * 6.0 - time_sec * 9.0));
		vec3 vhs_tint = col * vec3(0.92, 0.88, 1.18) + vec3(0.04, 0.0, 0.08);
		col = mix(col, vhs_tint, rewind_amount * 0.75);
		col += vec3(0.75, 0.9, 1.0) * (tracking_bar * 0.22 + tracking_bar2 * 0.35) * (0.4 + 0.6 * noise) * rewind_amount;
		col += (noise - 0.5) * 0.10 * rewind_amount;
	}

	// Crisp CRT scanlines (subtle in gameplay, boosted in VHS rewind)
	float scan = sin(FRAGCOORD.y * 2.0944) * 0.5 + 0.5;
	float scan_amt = scanline_strength + rewind_amount * 0.16;
	col *= 1.0 - scan_amt * (1.0 - scan);

	// Perspective SHIFT neon edge pulse
	if (shift_flash > 0.001) {
		float edge = smoothstep(0.18, 0.78, dist);
		col = mix(col, col + flash_color * 0.65, shift_flash * (0.28 + edge * 0.72));
	}

	// Soft theme-matched vignette & color grade
	float vig = smoothstep(0.12, 0.52, dot(centered, centered));
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	if (post_theme > 0.5 && post_theme < 1.5) {
		// Stage 02: Dreamcore / Backrooms nostalgic soft VHS warmth (zero dark cyberpunk purple!)
		col *= 1.0 - vig * (0.16 + slowmo_amount * 0.12);
		vec3 d_shadow = vec3(0.95, 0.98, 1.02);
		vec3 d_high = vec3(1.04, 1.01, 0.96);
		col *= mix(d_shadow, d_high, smoothstep(0.10, 0.78, lum));
	} else if (post_theme >= 1.5 && post_theme < 2.5) {
		// Stage 03: Hard-Sci-Fi Orbital Space cinema contrast (deep space navy blacks, crisp sunlit whites & gold!)
		col *= 1.0 - vig * (0.22 + slowmo_amount * 0.12);
		vec3 s_shadow = vec3(0.90, 0.96, 1.08);
		vec3 s_high = vec3(1.06, 1.02, 0.95);
		col *= mix(s_shadow, s_high, smoothstep(0.08, 0.76, lum));
	} else if (post_theme >= 2.5) {
		// Stage 04: SAROS Carcosa Solar-Eclipse cinema grade (deep cosmic-violet shadows, molten gold & crimson highlights!)
		col *= 1.0 - vig * (0.28 + slowmo_amount * 0.14);
		vec3 e_shadow = vec3(0.96, 0.88, 1.06);
		vec3 e_high = vec3(1.08, 1.01, 0.92);
		col *= mix(e_shadow, e_high, smoothstep(0.08, 0.72, lum));
		col += vec3(0.018, 0.006, 0.014) * (1.0 - smoothstep(0.0, 0.26, lum));
	} else {
		// Stage 01: Cyberpunk City-Pop split toning
		col *= 1.0 - vig * (vignette_strength + slowmo_amount * 0.14);
		vec3 shadow_tint = vec3(0.86, 0.94, 1.12);
		vec3 high_tint = vec3(1.08, 0.97, 1.02);
		col *= mix(shadow_tint, high_tint, smoothstep(0.08, 0.7, lum));
		col += vec3(0.012, 0.004, 0.03) * (1.0 - smoothstep(0.0, 0.25, lum));
	}

	// Fine animated film grain
	float grain = hash12(uv * vec2(1280.0, 720.0) + vec2(fract(time_sec * 23.0) * 97.0, fract(time_sec * 17.0) * 61.0)) - 0.5;
	// The 3D environment already applies ACES. Keep its shoulder and ease the toe.
	col += vec3(0.012) * (1.0 - smoothstep(0.02, 0.24, lum));
	col += grain * 0.009;

	COLOR = vec4(col, 1.0);
}
