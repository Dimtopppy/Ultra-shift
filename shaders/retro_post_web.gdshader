shader_type canvas_item;
// Ultra-fast 0-Copy Graphic Comic-Pop & Manga Action Post-Process Overlay (WebGL2!).
// ZERO hint_screen_texture -> zero framebuffer copy cost!
// Adds crisp Comic Panel Ink Frame, Spider-Verse Ben-Day Halftone Corner Dots,
// Dynamic Manga Speed-Lines on SHIFT / Slow-Mo / Rewind, and VHS Rewind bars!

uniform float time_sec = 0.0;
uniform float chromatic_strength : hint_range(0.0, 0.03) = 0.00055;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.28;
uniform float scanline_strength : hint_range(0.0, 0.4) = 0.035;
uniform float slowmo_amount : hint_range(0.0, 1.0) = 0.0;
uniform float rewind_amount : hint_range(0.0, 1.0) = 0.0;
uniform float shift_flash : hint_range(0.0, 1.0) = 0.0;
uniform float td_ortho_blend : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color = vec3(1.0, 0.12, 0.56);
uniform float post_theme : hint_range(0.0, 3.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered);

	vec3 ink_col = vec3(0.02, 0.01, 0.05);
	vec3 accent_col = vec3(0.08, 0.92, 1.0);
	if (post_theme > 0.5 && post_theme < 1.5) {
		ink_col = vec3(0.09, 0.06, 0.04);
		accent_col = vec3(0.16, 0.82, 0.86);
	} else if (post_theme >= 1.5 && post_theme < 2.5) {
		ink_col = vec3(0.02, 0.04, 0.10);
		accent_col = vec3(1.0, 0.66, 0.16);
	} else if (post_theme >= 2.5) {
		ink_col = vec3(0.03, 0.01, 0.04);
		accent_col = vec3(1.0, 0.70, 0.16);
	}

	vec3 col = ink_col;
	float alpha = 0.0;

	// 1. Spider-Verse Ben-Day Halftone Corner Shading (crisp graphic dots, zero center mud!)
	float vig = smoothstep(0.20, 0.56, dot(centered, centered));
	vec2 p_rot = vec2(FRAGCOORD.x * 0.7071 - FRAGCOORD.y * 0.7071, FRAGCOORD.x * 0.7071 + FRAGCOORD.y * 0.7071) * 0.52;
	float h_dot = sin(p_rot.x) * cos(p_rot.y) * 0.5 + 0.5;
	float dot_mask = step(1.0 - vig * 0.85, h_dot) * smoothstep(0.12, 0.45, vig);
	alpha = vig * (vignette_strength * 0.55) + dot_mask * 0.22;

	// 2. 2D Orthographic Tactical Blueprint Frame
	if (td_ortho_blend > 0.01) {
		float border = smoothstep(0.42, 0.50, max(abs(centered.x), abs(centered.y)));
		col = mix(col, accent_col, border * 0.65 * td_ortho_blend);
		alpha = clamp(alpha + border * 0.22 * td_ortho_blend, 0.0, 0.90);
	}

	// 3. Dynamic Manga Action Speed-Lines around screen periphery on SHIFT / Slow-Mo / Rewind!
	float action_drive = clamp(shift_flash * 1.15 + slowmo_amount * 0.65 + rewind_amount * 0.75, 0.0, 1.0);
	if (action_drive > 0.01 && dist > 0.26) {
		float ang = atan(centered.y, centered.x);
		float snap_t = floor(time_sec * 20.0);
		float spikes = sin(ang * 46.0 + snap_t * 1.7) * 0.5 + 0.5;
		float spikes2 = sin(ang * 78.0 - snap_t * 2.9) * 0.5 + 0.5;
		float reach = 0.54 - action_drive * 0.16 - pow(spikes * spikes2, 2.0) * 0.18;
		float speed_line = step(reach, dist) * step(0.76, spikes);
		vec3 line_col = (shift_flash > 0.05) ? flash_color : ((slowmo_amount > 0.05) ? vec3(0.12, 0.92, 1.0) : vec3(0.92, 0.98, 1.0));
		col = mix(col, line_col, speed_line * 0.92);
		alpha = max(alpha, speed_line * action_drive * 0.78);
	}

	// 4. Focus Slow-Mo cyber-cyan rim
	if (slowmo_amount > 0.005) {
		float rim = smoothstep(0.26, 0.78, dist);
		float s_a = slowmo_amount * rim * 0.24;
		col = mix(col, vec3(0.08, 0.88, 1.0), clamp(s_a * 2.2, 0.0, 1.0));
		alpha = clamp(alpha + s_a, 0.0, 0.88);
	}

	// 5. VHS Rewind graphic tracking bars
	if (rewind_amount > 0.005) {
		float bar1 = step(0.94, sin(uv.y * 14.0 + time_sec * 16.0));
		float bar2 = step(0.97, sin(uv.y * 6.0 - time_sec * 9.0));
		float bars = clamp(bar1 * 0.45 + bar2 * 0.65, 0.0, 1.0) * rewind_amount;
		col = mix(col, vec3(0.32, 0.08, 0.52), rewind_amount * 0.42);
		col = mix(col, vec3(0.86, 0.98, 1.0), bars);
		alpha = clamp(alpha + rewind_amount * 0.16 + bars * 0.55, 0.0, 0.90);
	}

	// 6. Perspective SHIFT graphic flash
	if (shift_flash > 0.005) {
		float edge = smoothstep(0.20, 0.74, dist);
		float f_a = shift_flash * (0.14 + edge * 0.40);
		col = mix(col, flash_color, clamp(f_a * 2.2, 0.0, 1.0));
		alpha = clamp(alpha + f_a, 0.0, 0.90);
	}

	// 7. Crisp Graphic Comic Panel Outer Ink Border (3.5px outer ink + 1.2px accent rule)
	vec2 px_edge = min(uv, vec2(1.0) - uv) / max(fwidth(uv), vec2(0.0005));
	float min_scr_px = min(px_edge.x, px_edge.y);
	if (min_scr_px < 5.0) {
		float inner_rule = step(3.2, min_scr_px);
		col = mix(ink_col, accent_col * 0.85, inner_rule);
		alpha = mix(0.94, 0.52, inner_rule);
	}

	COLOR = vec4(col, alpha);
}
