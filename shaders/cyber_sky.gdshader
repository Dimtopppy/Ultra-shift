shader_type sky;
// Multi-Biome Procedural Sky Shader:
// sky_mode = 0.0 -> Stage 01: Synthwave Cyberpunk Night Sky
// sky_mode = 1.0 -> Stage 02: Liminal Dreamcore / Poolrooms Nostalgic Pastel Daylight Sky
// sky_mode = 2.0 -> Stage 03: The Truman Dome — Painted Soundstage Sky Dome + Geodesic Seams + Director's Moon!

uniform float sky_mode = 0.0;
uniform vec3 sky_zenith : source_color = vec3(0.015, 0.01, 0.05);
uniform vec3 sky_mid : source_color = vec3(0.08, 0.03, 0.19);
uniform vec3 sky_horizon : source_color = vec3(0.42, 0.07, 0.34);
uniform vec3 ground_abyss : source_color = vec3(0.015, 0.008, 0.04);
uniform vec3 sun_top : source_color = vec3(1.0, 0.86, 0.3);
uniform vec3 sun_bot : source_color = vec3(1.0, 0.12, 0.55);
uniform vec3 cloud_glow : source_color = vec3(0.95, 0.2, 0.62);
uniform vec3 city_glow : source_color = vec3(0.12, 0.85, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// A descending smoothstep is undefined in GLSL ES; make the falloff explicit.
float falloff(float outer, float inner, float value) {
	return 1.0 - smoothstep(inner, outer, value);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.66 + vnoise(p * 2.08) * 0.34;
}

float fbm2(vec2 p) {
	return vnoise(p) * 0.66 + vnoise(p * 2.13) * 0.34;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;
	float az = atan(dir.x, dir.z);

	if (sky_mode > 0.5 && sky_mode < 1.5) {
		// =================================================================
		// MODE 1: LIMINAL DREAMCORE / POOLROOMS DAYLIGHT SKY (STAGE 02)
		// =================================================================
		vec3 col = mix(vec3(0.95, 0.94, 0.89), vec3(0.56, 0.81, 0.97), smoothstep(-0.02, 0.24, y));
		col = mix(col, vec3(0.26, 0.58, 0.91), smoothstep(0.20, 0.82, y));

		if (y > 0.01) {
			vec2 puv = dir.xz / (y + 0.18) * 0.42;
			float c1 = fbm2(puv + vec2(1.4, -0.8));
			float c2 = vnoise(puv * 2.15 + vec2(-3.2, 2.7));
			// Graphic Makoto-Shinkai / Monument-Valley hard cel-stepped cloud bands!
			float raw_c = c1 * 0.72 + c2 * 0.28;
			float cloud = step(0.50, raw_c);
			float cel_mid = step(0.58, raw_c);
			float cel_rim = step(0.68, raw_c);
			float horizon_fade = smoothstep(0.01, 0.12, y);
			vec3 c_col = mix(vec3(0.56, 0.70, 0.88), vec3(0.86, 0.90, 0.94), cel_mid);
			c_col = mix(c_col, vec3(1.0, 0.97, 0.88), cel_rim);
			col = mix(col, c_col, cloud * horizon_fade * 0.92);
		}

		// Dreamy pale afternoon sun (north-west)
		vec3 sun_d = normalize(vec3(-0.28, 0.34, -0.90));
		float sd = length(dir - sun_d);
		col += vec3(1.0, 0.94, 0.82) * exp(-sd * 3.8) * 0.36;
		col = mix(col, vec3(1.0, 0.98, 0.92), falloff(0.075, 0.048, sd));

		if (y < 0.0) {
			float bt = falloff(0.0, -0.35, y);
			col = mix(vec3(0.88, 0.94, 0.92), vec3(0.36, 0.74, 0.80), bt);
		}
		col = mix(col, vec3(0.98, 0.95, 0.90), exp(-abs(y) * 14.0) * 0.42);
		COLOR = col;
	} else if (sky_mode >= 1.5 && sky_mode < 2.5) {
		// =================================================================
		// MODE 2: ORBITAL ZERO-G DEEP SPACE SKY (STAGE 03)
		// Crisp starfield + Milky Way nebula + colossal sunlit Earth-like planet
		// with glowing azure atmosphere + Saturn-like ringed giant + orbital sun!
		// =================================================================
		vec3 col = vec3(0.004, 0.007, 0.018);

		// Diagonal sweeping Milky Way cosmic dust & sapphire/gold nebula band
		vec3 gal_n = normalize(vec3(0.45, 0.72, 0.52));
		float gal_d = abs(dot(dir, gal_n));
		float gal_band = exp(-gal_d * 5.2);
		if (gal_band > 0.03) {
			vec2 nuv = vec2(az * 2.2, y * 4.5);
			float neb1 = fbm2(nuv + vec2(2.3, -1.7));
			float neb2 = vnoise(nuv * 2.4 - vec2(4.1, 3.2));
			vec3 neb_col = mix(vec3(0.05, 0.16, 0.34), vec3(0.28, 0.20, 0.12), smoothstep(0.45, 0.78, neb2));
			col += neb_col * gal_band * smoothstep(0.32, 0.82, neb1) * 0.75;
		}

		// Crisp multi-tier deep-space starfield (pinpoint + colored supergiants)
		vec2 st_uv1 = floor(vec2(az * 135.0, asin(clamp(y, -1.0, 1.0)) * 270.0));
		float s1 = hash21(st_uv1);
		if (s1 > 0.986) {
			float bright = (s1 - 0.986) / 0.014;
			vec3 scol = mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.90, 0.72), hash21(st_uv1 + vec2(7.1, 3.4)));
			col += scol * (0.45 + bright * 1.35);
		}
		vec2 st_uv2 = floor(vec2(az * 64.0, asin(clamp(y, -1.0, 1.0)) * 128.0));
		float s2 = hash21(st_uv2 + vec2(19.0, 11.0));
		if (s2 > 0.994) {
			col += vec3(0.85, 0.95, 1.0) * ((s2 - 0.994) / 0.006) * 1.45;
		}

		// Blazing white-gold Orbital Sun (upper west-north) with crisp optical flare cross
		vec3 sun_dir = normalize(vec3(-0.62, 0.44, -0.65));
		float sun_d = length(dir - sun_dir);
		col += vec3(1.0, 0.93, 0.78) * exp(-sun_d * 5.5) * 0.55;
		col += vec3(0.55, 0.80, 1.0) * exp(-sun_d * 2.2) * 0.14;
		if (sun_d < 0.052) {
			col = mix(col, vec3(1.5, 1.45, 1.32), falloff(0.052, 0.026, sun_d));
		}

		// Distant ringed gas giant in the upper-east cosmos!
		vec3 ring_dir = normalize(vec3(0.56, 0.34, -0.75));
		vec3 r_right = normalize(cross(vec3(0.0, 1.0, 0.0), ring_dir));
		vec3 r_up = normalize(cross(ring_dir, r_right));
		vec2 r_p = vec2(dot(dir - ring_dir, r_right), dot(dir - ring_dir, r_up));
		// Tilted ring ellipse behind/across planet
		vec2 rt = vec2(r_p.x * 0.92 + r_p.y * 0.39, -r_p.x * 0.39 + r_p.y * 0.92);
		float ring_el = length(vec2(rt.x * 0.42, rt.y * 2.2));
		float r_rad = length(r_p);
		if (dot(dir, ring_dir) > 0.0 && ring_el > 0.068 && ring_el < 0.125 && (r_rad > 0.064 || rt.y < 0.0)) {
			float band_r = 0.55 + 0.45 * sin(ring_el * 180.0);
			col = mix(col, vec3(0.88, 0.78, 0.62) * band_r, 0.68);
		}
		if (dot(dir, ring_dir) > 0.0 && r_rad < 0.064) {
			float rz = sqrt(max(0.0, 1.0 - (r_rad / 0.064) * (r_rad / 0.064)));
			vec3 rn = normalize(r_right * (r_p.x / 0.064) + r_up * (r_p.y / 0.064) - ring_dir * rz);
			float rlit = clamp(dot(rn, sun_dir) * 1.15 + 0.15, 0.06, 1.0);
			vec3 gcol = mix(vec3(0.76, 0.62, 0.44), vec3(0.94, 0.85, 0.68), sin(rt.y * 75.0) * 0.5 + 0.5);
			col = mix(col, gcol * rlit, falloff(0.064, 0.059, r_rad));
		}

		// COLOSSAL SUNLIT EARTH-LIKE BLUE PLANET looming across the North-Lower horizon!
		vec3 p_dir = normalize(vec3(0.18, -0.22, -0.96));
		vec3 p_right = normalize(cross(vec3(0.0, 1.0, 0.0), p_dir));
		vec3 p_up = normalize(cross(p_dir, p_right));
		vec2 p_off = vec2(dot(dir - p_dir, p_right), dot(dir - p_dir, p_up));
		float p_rad = 0.58;
		float p_dist = dot(dir, p_dir) > 0.0 ? length(p_off) : 2.0;
		// Luminous azure atmospheric halo outside the planet limb
		if (p_dist >= p_rad * 0.94 && p_dist < p_rad * 1.24) {
			float atmo_out = exp(-(p_dist - p_rad) * 13.0) * falloff(p_rad * 1.24, p_rad, p_dist);
			float limb_lit = clamp(dot(normalize(p_right * p_off.x + p_up * p_off.y - p_dir * 0.35), sun_dir) + 0.45, 0.15, 1.0);
			col += mix(vec3(0.14,0.38,0.86), vec3(0.44,0.83,1.0), atmo_out) * atmo_out * limb_lit * 0.86;
		}
		if (p_dist < p_rad) {
			vec2 sn2 = p_off / p_rad;
			float pz = sqrt(max(0.0, 1.0 - dot(sn2, sn2)));
			vec3 pn = normalize(p_right * sn2.x + p_up * sn2.y - p_dir * pz);
			float ndotl = dot(pn, sun_dir);
			float day_fac = smoothstep(-0.14, 0.28, ndotl);
			// Continents + deep cobalt oceans + swirling white cloud cyclones
			vec2 map_uv = sn2 * 3.1 + vec2(1.4, -0.8);
			float cont = fbm(map_uv * 1.25);
			float clouds = fbm2(map_uv * 2.1 + vec2(-2.6, 1.9));
			vec3 ocean = mix(vec3(0.03, 0.16, 0.46), vec3(0.07, 0.32, 0.66), cont);
			vec3 land = mix(vec3(0.14, 0.40, 0.26), vec3(0.68, 0.58, 0.38), smoothstep(0.55, 0.78, cont));
			vec3 surf = mix(ocean, land, smoothstep(0.52, 0.59, cont));
			surf = mix(surf, vec3(0.95, 0.97, 1.0), smoothstep(0.51, 0.72, clouds) * 0.88);
			// Sunlit atmosphere Fresnel rim scattering
			float fres = pow(1.0 - pz, 2.8);
			vec3 day_col = surf * (0.25 + 0.95 * max(ndotl, 0.0)) + vec3(0.24, 0.72, 1.0) * fres * 0.92;
			// Faint warm golden city lights on the night hemisphere
			float city = (day_fac < 0.92) ? (smoothstep(0.54, 0.60, cont) * smoothstep(0.70, 0.86, vnoise(map_uv * 12.0))) : 0.0;
			vec3 night_col = vec3(0.012, 0.024, 0.06) + vec3(1.0, 0.74, 0.32) * city * 0.65 + vec3(0.08, 0.28, 0.58) * fres * 0.35;
			vec3 p_col = mix(night_col, day_col, day_fac);
			col = mix(col, p_col, falloff(p_rad, p_rad - 0.008, p_dist));
		}

		COLOR = col;
	} else if (sky_mode >= 2.5) {
		// =================================================================
		// MODE 3: SAROS // CARCOSA SOLAR ECLIPSE APOCALYPSE SKY (STAGE 04)
		// Colossal Pitch-Black Solar Eclipse with Molten Saffron-Gold & Blood-Crimson
		// Corona, Twin Celestial Astrolabe Rings, Swirling Amber-Indigo Storm Clouds,
		// and Distant Jagged Carcosa Monolith Spires!
		// =================================================================
		vec3 col = mix(vec3(0.14, 0.055, 0.025), vec3(0.055, 0.024, 0.072), smoothstep(0.0, 0.32, y));
		col = mix(col, vec3(0.014, 0.008, 0.028), smoothstep(0.28, 0.85, y));

		// Seamless swirling Carcosa solar-eclipse storm clouds (zero azimuth seam!)
		if (y > -0.02) {
			vec2 p_sky = dir.xz / (max(y, 0.0) + 0.36);
			float r_sky = length(p_sky);
			float sw = 1.85 / (r_sky + 0.42);
			float cs = cos(sw);
			float sn = sin(sw);
			vec2 suv = vec2(p_sky.x * cs - p_sky.y * sn, p_sky.x * sn + p_sky.y * cs) * 1.18;
			float n1 = fbm(suv + vec2(1.7, -2.3));
			float n2 = vnoise(suv * 2.2 - vec2(3.4, 1.8));
			float storm = smoothstep(0.34, 0.78, n1 * 0.65 + n2 * 0.35);
			vec3 cloud_tint = mix(vec3(0.34, 0.14, 0.04), vec3(0.30, 0.04, 0.18), smoothstep(0.42, 0.78, n2));
			col = mix(col, cloud_tint, storm * smoothstep(-0.02, 0.16, y) * 0.82);
			// Burning golden solar-ash veins tearing across the upper storm sky
			float vein = smoothstep(0.66, 0.85, n1) * smoothstep(0.18, 0.85, y);
			col += vec3(1.0, 0.68, 0.16) * vein * 0.42;
		}

		// COLOSSAL SAROS BLACK-SUN SOLAR ECLIPSE looming directly behind the Multi-Armed Sovereign!
		vec3 sun_dir = normalize(vec3(0.0, 0.36, -0.93));
		float sd = length(dir - sun_dir);
		float s_rad = 0.215;
		// Blinding fiery molten-gold & crimson solar corona bloom
		col += vec3(1.0, 0.62, 0.12) * exp(-sd * 4.4) * 0.88;
		col += vec3(0.95, 0.14, 0.28) * exp(-sd * 2.4) * 0.38;
		// Intense thin golden-white diamond-ring rim right around the black eclipse disc!
		float corona_rim = falloff(0.042, 0.002, abs(sd - s_rad));
		col += vec3(1.0, 0.86, 0.42) * corona_rim * 1.65;
		// A broken photospheric fringe sits outside the occulting disk.
		if (sd > s_rad && sd < s_rad + 0.10) {
			float angle = atan(dir.y - sun_dir.y, dir.x);
			float rays = 0.5 + 0.5*cos(9.0*angle + 1.8*sin(3.0*angle));
			float flare = falloff(0.018 + 0.08*rays*rays, 0.0, sd-s_rad);
			col += vec3(0.96,0.32,0.075)*flare*0.70;
		}
		// Pitch-black solar eclipse void core
		if (sd < s_rad) {
			vec3 void_core = mix(vec3(0.01, 0.005, 0.015), vec3(0.95, 0.42, 0.08), smoothstep(s_rad * 0.82, s_rad, sd));
			col = mix(col, void_core, falloff(s_rad, s_rad - 0.009, sd));
		}
		// Twin Non-Euclidean Glowing Golden & Crimson Celestial Eclipse Rings!
		vec3 m_up = normalize(vec3(0.24, 0.91, 0.32));
		vec3 m_right = normalize(cross(sun_dir, m_up));
		vec3 m_rel = dir - sun_dir;
		float rx1 = dot(m_rel, m_right);
		float ry1 = dot(m_rel, m_up) * 2.3;
		float ring_glow = falloff(0.017, 0.002, abs(length(vec2(rx1, ry1)) - 0.35));
		col += vec3(1.0, 0.78, 0.22) * ring_glow * step(0.0, dot(dir,sun_dir)) * 0.95;
		float ring_glow2 = falloff(0.014, 0.002, abs(length(vec2(dot(m_rel, m_up), dot(m_rel, m_right) * 2.0)) - 0.41));
		col += vec3(1.0, 0.16, 0.36) * ring_glow2 * step(0.0, dot(dir,sun_dir)) * 0.78;

		// Distant Jagged Black Carcosa Monolith Spires along the burning horizon
		float sx = floor(az * 42.0);
		float sh = 0.015 + pow(hash21(vec2(sx, 13.0)), 2.8) * 0.17;
		float slope = abs(fract(az * 42.0) - 0.5) * 0.14;
		float spire_h = max(sh - slope, 0.0);
		if (y > -0.04 && y < spire_h) {
			vec3 sp_col = vec3(0.020, 0.012, 0.026);
			if (abs(fract(az * 42.0) - 0.5) < 0.06 && hash21(vec2(sx, 29.0)) > 0.62 && y > spire_h * 0.35) {
				sp_col += vec3(1.0, 0.72, 0.16) * 0.52;
			}
			col = sp_col;
		}

		// Boiling Obsidian-Gold Carcosa Eclipse Sea below horizon
		if (y < -0.02) {
			float dt = falloff(-0.02, -0.35, y);
			col = mix(vec3(0.14, 0.055, 0.028), vec3(0.014, 0.008, 0.022), dt);
			vec2 wuv = dir.xz / (abs(y) + 0.18) * 2.2;
			float wave = smoothstep(0.60, 0.85, fbm2(wuv));
			col += vec3(1.0, 0.54, 0.14) * wave * (1.0 - dt * 0.8) * 0.28;
		}

		col += vec3(1.0, 0.52, 0.14) * exp(-abs(y) * 14.0) * 0.40;
		COLOR = col;
	} else {
		// =================================================================
		// MODE 0: SYNTHWAVE CYBERPUNK NIGHT SKY (STAGE 01)
		// =================================================================
		vec3 col = mix(sky_horizon, sky_mid, smoothstep(0.0, 0.24, y));
		col = mix(col, sky_zenith, smoothstep(0.2, 0.75, y));

		if (y > 0.1) {
			vec2 suv = floor(vec2(az * 60.0, y * 140.0));
			float st = hash21(suv);
			if (st > 0.988) {
				col += vec3(0.8, 0.92, 1.0) * ((st - 0.988) / 0.012) * smoothstep(0.1, 0.5, y);
			}
		}

		if (y > -0.02 && y < 0.55) {
			vec2 cuv = dir.xz * 3.3 + vec2(y * 2.0, y * 11.0);
			float c = fbm2(cuv * vec2(1.0, 2.2) + vec2(0.0, 3.0));
			// Stepped anime synthwave cel-clouds!
			float band = step(0.56, c) * falloff(0.55, 0.12, y) * smoothstep(-0.02, 0.06, y);
			float lit_rim = step(0.68, c);
			vec3 ccol = mix(vec3(0.24, 0.08, 0.52), cloud_glow, lit_rim);
			col = mix(col, ccol, band * 0.82);
		}

		vec3 sun_dir = normalize(vec3(0.0, 0.13, -1.0));
		float sd = length(dir - sun_dir);
		float sr = 0.24;
		col += mix(sun_bot, sun_top, 0.35) * exp(-sd * 4.5) * 0.36;
		if (sd < sr && y > 0.0) {
			float sv = clamp((dir.y - (sun_dir.y - sr)) / (sr * 2.0), 0.0, 1.0);
			float slice = sin(sv * 56.0);
			float keep = (sv > 0.5) ? 1.0 : step(-0.2 + (0.5 - sv) * 1.7, slice);
			if (keep > 0.5) {
				vec3 scol = mix(sun_bot, sun_top, pow(sv, 0.85)) * 1.45;
				col = mix(col, scol, falloff(sr, sr - 0.01, sd));
			}
		}

		float bx = floor(az * 70.0);
		float bh = 0.015 + pow(hash21(vec2(bx, 7.0)), 3.0) * 0.11;
		float bx2 = floor(az * 31.0);
		bh = max(bh, 0.01 + pow(hash21(vec2(bx2, 3.0)), 4.0) * 0.16);
		if (y > -0.02 && y < bh) {
			vec3 bcol = vec3(0.02, 0.012, 0.05);
			vec2 wuv = floor(vec2(az * 520.0, y * 260.0));
			float w = hash21(wuv);
			if (w > 0.89) {
				bcol += mix(city_glow, cloud_glow, step(0.945, w)) * 0.42;
			}
			if (y > bh - 0.004 && hash21(vec2(bx, 11.0)) > 0.72) {
				bcol += vec3(1.0, 0.12, 0.22) * 0.85;
			}
			col = bcol;
		}

		if (y < -0.02) {
			float at = falloff(-0.02, -0.32, y);
			col = mix(sky_horizon * 0.30, ground_abyss, at);
			vec2 g = dir.xz / (abs(y) + 0.15) * 1.6;
			vec2 gf = abs(fract(g) - 0.5);
			float line = smoothstep(0.465, 0.496, max(gf.x, gf.y));
			col += mix(city_glow, cloud_glow, step(0.5, hash21(floor(g)))) * line * (1.0 - at * 0.85) * 0.22;
		}

		col += vec3(0.52, 0.08, 0.42) * exp(-abs(y) * 18.0) * 0.24;
		COLOR = col;
	}
}
