class_name ShiftHUD
extends CanvasLayer

signal start_game_requested
signal resume_requested
signal restart_requested
signal next_stage_requested
signal stage_selected(stage_idx: int)
signal language_changed(lang_code: String)
signal quality_changed(level: int)
signal bgm_toggled(muted: bool)
signal sensitivity_changed(mult: float)

# =========================================================================
# 1. FULL-SCREEN VECTOR RETICLE, SCOPE, CHARGE & BULLET-TIME THREAT SCANNER
# =========================================================================

class ReticleDrawer:
	extends Control
	var is_fp: bool = false
	var show_reticle: bool = true
	var hitmarker_timer: float = 0.0
	var hitmarker_crit: bool = false
	var slowmo_alpha: float = 0.0
	var rewind_alpha: float = 0.0
	var scope_alpha: float = 0.0
	var charge_ratio: float = 0.0
	var charge_is_katana: bool = false
	var boss_active: bool = false
	var threat_markers: Array = []
	var guided_info: Dictionary = {}
	var mech_info: Dictionary = {}
	var shift_info: Dictionary = {}
	var td_ortho_alpha: float = 0.0
	var is_td_occluded: bool = false
	var _mech_fp_boot: float = 0.0
	var _mech_was_fp_active: bool = false
	var _mech_prev_yaw: float = 0.0
	var _mech_prev_pitch: float = 0.0
	var _mech_sway: Vector2 = Vector2.ZERO
	var _t: float = 0.0
	var _last_usec: int = 0

	func _ready() -> void:
		_last_usec = Time.get_ticks_usec()

	func _process(_delta: float) -> void:
		var now_u: int = Time.get_ticks_usec()
		var rdt: float = (1.0 / 60.0) if OS.has_feature("movie") else clampf(float(now_u - _last_usec) / 1000000.0, 0.0001, 0.05)
		_last_usec = now_u
		_t += rdt
		if hitmarker_timer > 0.0:
			hitmarker_timer = maxf(hitmarker_timer - rdt, 0.0)

		var fp_mech_now: bool = is_fp and bool(mech_info.get("active", false)) and rewind_alpha < 0.15
		if fp_mech_now:
			var cyaw: float = float(mech_info.get("yaw", 0.0))
			var cpitch: float = float(mech_info.get("pitch", 0.0))
			if not _mech_was_fp_active:
				_mech_fp_boot = 0.0
				_mech_prev_yaw = cyaw
				_mech_prev_pitch = cpitch
				_mech_sway = Vector2.ZERO
			else:
				var dyaw: float = wrapf(cyaw - _mech_prev_yaw, -PI, PI)
				var dpitch: float = cpitch - _mech_prev_pitch
				_mech_prev_yaw = cyaw
				_mech_prev_pitch = cpitch
				var g_rec: float = float(mech_info.get("gatling_recoil", 0.0))
				var c_rec: float = float(mech_info.get("cannon_recoil", 0.0))
				var kick_y: float = (g_rec * 1.6 + c_rec * 5.2)
				var kick_x: float = (c_rec * -2.8 + g_rec * sin(_t * 70.0) * 1.4)
				_mech_sway.x = clampf(_mech_sway.x + dyaw * 95.0 + kick_x * rdt * 12.0, -14.0, 14.0)
				_mech_sway.y = clampf(_mech_sway.y + dpitch * 85.0 + kick_y * rdt * 14.0, -12.0, 12.0)
				_mech_sway = _mech_sway.lerp(Vector2.ZERO, clampf(rdt * 10.5, 0.0, 1.0))
			_mech_fp_boot = minf(_mech_fp_boot + rdt / 0.42, 1.0)
		else:
			_mech_fp_boot = 0.0
			_mech_sway = Vector2.ZERO
		_mech_was_fp_active = fp_mech_now
		queue_redraw()

	func _draw() -> void:
		var vp: Vector2 = get_viewport_rect().size
		if vp.x < 10.0 or vp.y < 10.0:
			return

		# -----------------------------------------------------------------
		# 2D ORTHOGRAPHIC PROJECTION BLUEPRINT FRAME & ECHOCHROME OCCLUSION RIM
		# -----------------------------------------------------------------
		if td_ortho_alpha > 0.08 and rewind_alpha < 0.15:
			var oa: float = clampf(td_ortho_alpha, 0.0, 1.0)
			var m_o: float = 12.0
			var arm_o: float = 28.0
			var oc_col: Color = Color(0.24, 0.98, 1.0, oa * (0.68 + sin(_t * 8.0) * 0.18)) if is_td_occluded else Color(0.08, 0.86, 1.0, oa * 0.34)
			var ow: float = 2.6 if is_td_occluded else 1.5
			draw_line(Vector2(m_o, m_o), Vector2(m_o + arm_o, m_o), oc_col, ow)
			draw_line(Vector2(m_o, m_o), Vector2(m_o, m_o + arm_o), oc_col, ow)
			draw_line(Vector2(vp.x - m_o, m_o), Vector2(vp.x - m_o - arm_o, m_o), oc_col, ow)
			draw_line(Vector2(vp.x - m_o, m_o), Vector2(vp.x - m_o, m_o + arm_o), oc_col, ow)
			draw_line(Vector2(m_o, vp.y - m_o), Vector2(m_o + arm_o, vp.y - m_o), oc_col, ow)
			draw_line(Vector2(m_o, vp.y - m_o), Vector2(m_o, vp.y - m_o - arm_o), oc_col, ow)
			draw_line(Vector2(vp.x - m_o, vp.y - m_o), Vector2(vp.x - m_o - arm_o, vp.y - m_o), oc_col, ow)
			draw_line(Vector2(vp.x - m_o, vp.y - m_o), Vector2(vp.x - m_o, vp.y - m_o - arm_o), oc_col, ow)
			if is_td_occluded:
				draw_rect(Rect2(m_o, m_o, vp.x - m_o * 2.0, vp.y - m_o * 2.0), Color(0.14, 0.96, 1.0, oa * 0.24), false, 2.0)

		# -----------------------------------------------------------------
		# BULLET-TIME NEURAL THREAT SCANNER OVERLAY (THROUGH-WALL TARGETING!)
		# -----------------------------------------------------------------
		if slowmo_alpha > 0.03 and rewind_alpha < 0.15:
			_draw_bullet_time_scanner(vp, clampf(slowmo_alpha, 0.0, 1.0))

		# -----------------------------------------------------------------
		# VHS REWIND VIEWFINDER BRACKETS
		# -----------------------------------------------------------------
		if rewind_alpha > 0.02:
			var a_r: float = clampf(rewind_alpha, 0.0, 1.0)
			var rc := Color(1.0, 0.16, 0.64, a_r * 0.80)
			var m: float = 22.0
			var arm_len: float = 44.0
			draw_line(Vector2(m, m), Vector2(m + arm_len, m), rc, 2.5)
			draw_line(Vector2(m, m), Vector2(m, m + arm_len), rc, 2.5)
			draw_line(Vector2(vp.x - m, m), Vector2(vp.x - m - arm_len, m), rc, 2.5)
			draw_line(Vector2(vp.x - m, m), Vector2(vp.x - m, m + arm_len), rc, 2.5)
			draw_line(Vector2(m, vp.y - m), Vector2(m + arm_len, vp.y - m), rc, 2.5)
			draw_line(Vector2(m, vp.y - m), Vector2(m, vp.y - m - arm_len), rc, 2.5)
			draw_line(Vector2(vp.x - m, vp.y - m), Vector2(vp.x - m - arm_len, vp.y - m), rc, 2.5)
			draw_line(Vector2(vp.x - m, vp.y - m), Vector2(vp.x - m, vp.y - m - arm_len), rc, 2.5)

		# -----------------------------------------------------------------
		# TOP-DOWN SNIPER [4] RMB GUIDED RAIL BULLET OVERLAY & BODY WARNING
		# -----------------------------------------------------------------
		var is_guiding: bool = bool(guided_info.get("active", false)) and (not is_fp) and rewind_alpha < 0.15
		if is_guiding:
			_draw_guided_rail_overlay(vp)

		var is_mech: bool = bool(mech_info.get("active", false)) and rewind_alpha < 0.15
		if is_mech:
			_draw_mech_cockpit_overlay(vp)

		# STAGE 02 POSSESSION OVERLAY & STAGE 04 SOVEREIGN BOSS POV OVERLAY!
		if rewind_alpha < 0.15:
			var s_stage: int = int(shift_info.get("stage", 1))
			if s_stage == 2:
				_draw_possession_overlay(vp)
			elif s_stage == 4 and bool(shift_info.get("hijacking_boss", false)):
				_draw_boss_hijack_overlay(vp)

		if not show_reticle or rewind_alpha > 0.25:
			return

		var center: Vector2 = vp * 0.5 if is_fp else get_viewport().get_mouse_position()

		# VALKYRIE-50 4X FIRST-PERSON TACTICAL SNIPER OPTIC
		if is_fp and scope_alpha > 0.06:
			_draw_sniper_scope(vp, center, clampf(scope_alpha, 0.0, 1.0))

		# PRECISION CYBER RETICLE (readable over dark space AND bright poolrooms!)
		if is_fp and scope_alpha < 0.42:
			var col: Color = ShiftConst.COL_AMBER if (slowmo_alpha > 0.12 or is_mech) else ShiftConst.COL_CYAN
			var shd := Color(0.02, 0.03, 0.06, 0.72)
			var gap: float = 8.0 if is_mech else 6.5
			var arm: float = 13.0 if is_mech else 11.0
			# Subtle dark backing for readability over bright tiles
			draw_line(center + Vector2(-gap - arm - 1.0, 0), center + Vector2(-gap + 1.0, 0), shd, 4.0)
			draw_line(center + Vector2(gap - 1.0, 0), center + Vector2(gap + arm + 1.0, 0), shd, 4.0)
			draw_line(center + Vector2(0, -gap - arm - 1.0), center + Vector2(0, -gap + 1.0), shd, 4.0)
			draw_line(center + Vector2(0, gap - 1.0), center + Vector2(0, gap + arm + 1.0), shd, 4.0)
			# Crisp foreground strokes
			draw_line(center + Vector2(-gap - arm, 0), center + Vector2(-gap, 0), col, 2.2 if is_mech else 2.0)
			draw_line(center + Vector2(gap, 0), center + Vector2(gap + arm, 0), col, 2.2 if is_mech else 2.0)
			draw_line(center + Vector2(0, -gap - arm), center + Vector2(0, -gap), col, 2.2 if is_mech else 2.0)
			draw_line(center + Vector2(0, gap), center + Vector2(0, gap + arm), col, 2.2 if is_mech else 2.0)
			draw_circle(center, 2.4 if is_mech else 2.2, Color.WHITE)
			draw_arc(center, 20.0, -0.45, 0.45, 12, Color(col.r, col.g, col.b, 0.42), 1.4)
			draw_arc(center, 20.0, PI - 0.45, PI + 0.45, 12, Color(col.r, col.g, col.b, 0.42), 1.4)
		elif not is_fp:
			var col: Color = ShiftConst.COL_AMBER if (is_guiding or is_mech) else ShiftConst.COL_CYAN
			var accent: Color = Color(1.0, 0.34, 0.14) if is_guiding else (ShiftConst.COL_CYAN if is_mech else ShiftConst.COL_MAGENTA)
			var r: float = 18.0 if (is_guiding or is_mech) else 14.0
			draw_arc(center, r, 0.0, TAU, 28, Color(0.02, 0.03, 0.06, 0.65), 3.6)
			draw_arc(center, r, 0.0, TAU, 28, col, 2.2 if (is_guiding or is_mech) else 1.8)
			var spin_spd: float = 5.5 if is_guiding else (3.6 if is_mech else 2.0)
			for k in range(4):
				var ang: float = _t * spin_spd + float(k) * (PI * 0.5)
				var d := Vector2(cos(ang), sin(ang))
				draw_line(center + d * (r - 3.5), center + d * (r + 7.5 if (is_guiding or is_mech) else r + 6.5), accent, 2.4 if (is_guiding or is_mech) else 2.2)
			draw_circle(center, 2.8 if (is_guiding or is_mech) else 2.4, Color.WHITE)

		# MECH DUAL-ARM CROSSHAIR ARCS & ROTATING TARGETING RING (Left: Gatling · Right: AOE Plasma Cannon!)
		if is_mech:
			var font_m: Font = ShiftConst.get_mono_font()
			var g_spin: float = clampf(float(mech_info.get("gatling_spin", 0.0)), 0.0, 1.0)
			var c_chg: float = clampf(float(mech_info.get("cannon_charge", 0.0)), 0.0, 1.0)
			var c_ready: bool = c_chg >= 0.80
			var rad_m: float = 31.0
			# Outer rotating segmented holographic target-acquisition ring (FP Cockpit!)
			if is_fp:
				var rot_base: float = _t * (0.65 + g_spin * 2.4 + c_chg * 1.8)
				var ring_col: Color = ShiftConst.COL_AMBER if c_ready else Color(0.14, 0.94, 1.0, 0.48)
				for seg_i in range(4):
					var a0: float = rot_base + float(seg_i) * (PI * 0.5) - 0.24
					var a1: float = a0 + 0.48
					draw_arc(center, 44.0, a0, a1, 10, ring_col, 1.6)
					var am: float = (a0 + a1) * 0.5
					var dv := Vector2(cos(am), sin(am))
					draw_line(center + dv * 44.0, center + dv * 49.0, ring_col, 1.5)
				# Micro weapon-arm status tags flanking the sight
				draw_string(font_m, center + Vector2(-72.0, 4.0), "GAT", HORIZONTAL_ALIGNMENT_RIGHT, 32.0, 9, Color(1.0, 0.78, 0.22, 0.78))
				draw_string(font_m, center + Vector2(40.0, 4.0), "AOE", HORIZONTAL_ALIGNMENT_LEFT, 32.0, 9, Color(1.0, 0.94, 0.65, 0.95) if c_ready else Color(0.24, 0.96, 1.0, 0.78))
			# Left arc backing & Gatling heat/spin fill
			draw_arc(center, rad_m, PI * 0.62, PI * 1.38, 18, Color(0.02, 0.03, 0.06, 0.65), 5.0)
			draw_arc(center, rad_m, PI * 0.62, PI * 1.38, 18, Color(1.0, 0.68, 0.14, 0.26), 2.2)
			if g_spin > 0.02:
				draw_arc(center, rad_m, PI * 1.38 - (PI * 0.76) * g_spin, PI * 1.38, 18, ShiftConst.COL_AMBER, 3.8)
			# Right arc backing & Charged AOE Plasma Cannon fill
			draw_arc(center, rad_m, -PI * 0.38, PI * 0.38, 18, Color(0.02, 0.03, 0.06, 0.65), 5.0)
			draw_arc(center, rad_m, -PI * 0.38, PI * 0.38, 18, Color(0.12, 0.94, 1.0, 0.26), 2.2)
			if c_chg > 0.02:
				var cc: Color = Color(1.0, 0.96, 0.72) if c_ready else ShiftConst.COL_CYAN
				draw_arc(center, rad_m, PI * 0.38 - (PI * 0.76) * c_chg, PI * 0.38, 18, cc, 4.4 if c_ready else 3.4)
				if c_ready:
					var pr: float = rad_m + 7.0 + sin(_t * 24.0) * 2.5
					draw_arc(center, pr, -PI * 0.42, PI * 0.42, 20, Color(1.0, 0.78, 0.18, 0.85), 2.4)
					var d_sz: float = 11.0 + sin(_t * 24.0) * 1.8
					var dpts := PackedVector2Array([
						center + Vector2(0.0, -d_sz), center + Vector2(d_sz, 0.0),
						center + Vector2(0.0, d_sz), center + Vector2(-d_sz, 0.0), center + Vector2(0.0, -d_sz)
					])
					draw_polyline(dpts, Color(1.0, 0.92, 0.45, 0.85), 1.6, true)
		# RAIL PISTOL [2] EMP CHARGE RING / KATANA [1] DIMENSION SLASH RING (BOTH FP & TOP-DOWN!)
		elif charge_ratio > 0.02 and scope_alpha < 0.25:
			var cr: float = clampf(charge_ratio, 0.0, 1.0)
			var is_ready: bool = cr >= 0.72
			var rad: float = 29.0 if charge_is_katana else 27.0
			draw_arc(center, rad, 0.0, TAU, 40, Color(0.02, 0.04, 0.08, 0.65), 5.0)
			var base_tint: Color = Color(0.76, 0.30, 1.0, 0.92) if charge_is_katana else Color(0.10, 0.96, 1.0, 0.92)
			draw_arc(center, rad, 0.0, TAU, 40, Color(base_tint.r, base_tint.g, base_tint.b, 0.22), 2.0)
			var arc_col: Color = Color(0.94, 0.96, 1.0, 0.98) if is_ready else base_tint
			draw_arc(center, rad, -PI * 0.5, -PI * 0.5 + TAU * cr, 44, arc_col, 4.0 if is_ready else 3.0)
			if is_ready:
				var pulse_r: float = rad + 6.5 + sin(_t * 24.0) * 2.5
				var halo_c: Color = Color(0.72, 0.36, 1.0, 0.72) if charge_is_katana else Color(0.22, 1.0, 1.0, 0.62)
				draw_arc(center, pulse_r, 0.0, TAU, 36, halo_c, 2.0)

		# HITMARKER X
		if hitmarker_timer > 0.0:
			var hm_col: Color = ShiftConst.COL_AMBER if hitmarker_crit else Color.WHITE
			hm_col.a = clampf(hitmarker_timer / 0.18, 0.0, 1.0)
			var s1: float = 7.0
			var s2: float = 18.0 if hitmarker_crit else 14.0
			var w: float = 3.0 if hitmarker_crit else 2.2
			draw_line(center + Vector2(-s2, -s2), center + Vector2(-s1, -s1), hm_col, w)
			draw_line(center + Vector2(s1, -s1), center + Vector2(s2, -s2), hm_col, w)
			draw_line(center + Vector2(-s2, s2), center + Vector2(-s1, s1), hm_col, w)
			draw_line(center + Vector2(s1, s1), center + Vector2(s2, s2), hm_col, w)

	func _draw_sniper_scope(vp: Vector2, center: Vector2, a: float) -> void:
		var r: float = minf(vp.x, vp.y) * 0.435
		var black := Color(0.012, 0.016, 0.024, a * 0.985)
		var left_w: float = maxf(center.x - r, 0.0)
		var top_h: float = maxf(center.y - r, 0.0)
		draw_rect(Rect2(0.0, 0.0, left_w, vp.y), black)
		draw_rect(Rect2(center.x + r, 0.0, maxf(vp.x - (center.x + r), 0.0), vp.y), black)
		draw_rect(Rect2(left_w, 0.0, r * 2.0, top_h), black)
		draw_rect(Rect2(left_w, center.y + r, r * 2.0, maxf(vp.y - (center.y + r), 0.0)), black)
		var ring_pad: float = r * 0.52
		draw_arc(center, r + ring_pad * 0.46, 0.0, TAU, 96, black, ring_pad)

		draw_arc(center, r, 0.0, TAU, 96, Color(0.18, 0.88, 1.0, a * 0.55), 2.8)
		draw_arc(center, r - 6.0, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, a * 0.72), 4.0)

		var hair := Color(0.04, 0.06, 0.08, a * 0.92)
		var post := Color(0.02, 0.02, 0.04, a * 0.96)
		draw_line(Vector2(center.x - r, center.y), Vector2(center.x + r, center.y), hair, 1.4)
		draw_line(Vector2(center.x, center.y - r), Vector2(center.x, center.y + r), hair, 1.4)
		draw_line(Vector2(center.x - r, center.y), Vector2(center.x - r * 0.46, center.y), post, 5.0)
		draw_line(Vector2(center.x + r * 0.46, center.y), Vector2(center.x + r, center.y), post, 5.0)
		draw_line(Vector2(center.x, center.y + r * 0.46), Vector2(center.x, center.y + r), post, 5.0)

		for k in range(1, 6):
			var off: float = float(k) * (r * 0.085)
			var tick: float = 7.0 if (k % 2 == 0) else 4.0
			draw_line(center + Vector2(-off, -tick), center + Vector2(-off, tick), hair, 1.6)
			draw_line(center + Vector2(off, -tick), center + Vector2(off, tick), hair, 1.6)
			draw_line(center + Vector2(-tick, -off), center + Vector2(tick, -off), hair, 1.6)
			draw_line(center + Vector2(-tick, off), center + Vector2(tick, off), hair, 1.6)

		draw_arc(center, 22.0, -0.45, 0.45, 16, Color(1.0, 0.78, 0.16, a * 0.78), 1.8)
		draw_arc(center, 22.0, PI - 0.45, PI + 0.45, 16, Color(1.0, 0.78, 0.16, a * 0.78), 1.8)
		draw_circle(center, 3.0, Color(1.0, 0.16, 0.24, a))

	func _draw_bullet_time_scanner(vp: Vector2, a: float) -> void:
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()

		# Subtle Cyber-Optic Side Horizon Arcs & Scanning Sweep Line
		var frame_col := Color(0.08, 0.94, 1.0, a * 0.34)
		var cx: float = vp.x * 0.5
		var cy: float = vp.y * 0.5
		var side_r: float = minf(vp.x, vp.y) * 0.42
		draw_arc(Vector2(cx, cy), side_r, -0.34, 0.34, 24, frame_col, 1.6)
		draw_arc(Vector2(cx, cy), side_r, PI - 0.34, PI + 0.34, 24, frame_col, 1.6)
		# Horizontal animated optic sweep line
		var sweep_y: float = fmod(_t * 210.0, vp.y)
		draw_line(Vector2(0.0, sweep_y), Vector2(vp.x, sweep_y), Color(0.08, 0.96, 1.0, a * 0.10), 1.5)

		# Top-Center Compact Scanner Header Pill
		var n_targets: int = threat_markers.size()
		var scan_txt: String
		if n_targets == 0:
			scan_txt = ShiftLoc.t("scan_banner_zero")
		elif n_targets == 1:
			scan_txt = ShiftLoc.t("scan_banner_one")
		else:
			scan_txt = ShiftLoc.tf("scan_banner", [n_targets])
		var pill_w: float = 396.0
		var pill_h: float = 28.0
		var pill_y: float = 96.0 if boss_active else 22.0
		var pill_rect := Rect2(cx - pill_w * 0.5, pill_y, pill_w, pill_h)
		var pill_pts := PackedVector2Array([
			Vector2(pill_rect.position.x + 10.0, pill_rect.position.y),
			Vector2(pill_rect.end.x - 10.0, pill_rect.position.y),
			Vector2(pill_rect.end.x, pill_rect.position.y + pill_h * 0.5),
			Vector2(pill_rect.end.x - 10.0, pill_rect.end.y),
			Vector2(pill_rect.position.x + 10.0, pill_rect.end.y),
			Vector2(pill_rect.position.x, pill_rect.position.y + pill_h * 0.5),
		])
		draw_colored_polygon(pill_pts, Color(0.02, 0.07, 0.12, a * 0.80))
		var poly_outline := pill_pts.duplicate()
		poly_outline.append(pill_pts[0])
		draw_polyline(poly_outline, Color(0.10, 0.95, 1.0, a * 0.82), 1.5, true)
		var pulse_dot: float = 0.55 + 0.45 * sin(_t * 14.0)
		draw_circle(Vector2(pill_rect.position.x + 18.0, pill_rect.position.y + pill_h * 0.5), 3.6, Color(0.10, 1.0, 0.92, a * pulse_dot))
		draw_string(font_mono, Vector2(pill_rect.position.x + 28.0, pill_rect.position.y + 19.0), scan_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w - 40.0, 12, Color(0.84, 0.98, 1.0, a))

		# Draw Every Tracked Hostile & Ceiling Turret Marker (Works through walls + off-screen!)
		for item in threat_markers:
			var m: Dictionary = item as Dictionary
			var pos: Vector2 = m["pos"] as Vector2
			var on_scr: bool = bool(m["on_screen"])
			var dist: float = float(m["dist"])
			var tag: String = String(m["tag"])
			var col: Color = m["color"] as Color
			var stunned: bool = bool(m.get("stunned", false))
			var shielded: bool = bool(m.get("shielded", false))
			var hp_cur: int = int(m.get("hp", 1))
			var hp_max: int = int(m.get("max_hp", 1))
			if stunned:
				col = ShiftConst.COL_CYAN
			var c_hi := Color(col.r, col.g, col.b, a * 0.95)
			var c_lo := Color(col.r, col.g, col.b, a * 0.36)
			var dist_str: String = "%dm" % int(roundf(dist))

			if on_scr:
				# Smart AAA Scanner LOD:
				#  - Full brackets + nameplate when <= 6 targets remain (finding stragglers!),
				#    OR within active combat range (<= 26m), OR when aiming near the target!
				#  - Distant background targets (> 26m when > 6 remain) render as clean radar diamonds (zero text overlap!)
				var show_full: bool = (n_targets <= 6) or (dist <= 26.0) or (pos.distance_to(Vector2(cx, cy)) <= 88.0)
				if not show_full:
					var d_a: float = a * 0.56
					var dc := Color(col.r, col.g, col.b, d_a)
					var dp := PackedVector2Array([
						pos + Vector2(0.0, -5.0), pos + Vector2(5.0, 0.0),
						pos + Vector2(0.0, 5.0), pos + Vector2(-5.0, 0.0), pos + Vector2(0.0, -5.0)
					])
					draw_colored_polygon(PackedVector2Array([dp[0], dp[1], dp[2], dp[3]]), Color(col.r, col.g, col.b, a * 0.24))
					draw_polyline(dp, dc, 1.4, true)
					continue

				# Dynamic distance-scaled target lock box with animated acquisition pulse
				var base_hs: float = clampf(310.0 / maxf(dist, 5.5), 14.0, 32.0)
				var hs: float = base_hs + sin(_t * 9.0 + dist) * 1.6
				var bk: float = clampf(hs * 0.44, 6.0, 12.0)
				var c_tl := pos + Vector2(-hs, -hs)
				var c_tr := pos + Vector2(hs, -hs)
				var c_bl := pos + Vector2(-hs, hs)
				var c_br := pos + Vector2(hs, hs)

				# Faint tinted lock fill & thin diamond core
				draw_rect(Rect2(c_tl, Vector2(hs * 2.0, hs * 2.0)), Color(col.r, col.g, col.b, a * 0.07))
				var dpts := PackedVector2Array([
					pos + Vector2(0.0, -4.5), pos + Vector2(4.5, 0.0),
					pos + Vector2(0.0, 4.5), pos + Vector2(-4.5, 0.0), pos + Vector2(0.0, -4.5)
				])
				draw_polyline(dpts, c_hi, 1.6, true)

				# 4 Sharp Corner Brackets (┌ ┐ └ ┘)
				draw_line(c_tl, c_tl + Vector2(bk, 0.0), c_hi, 2.2)
				draw_line(c_tl, c_tl + Vector2(0.0, bk), c_hi, 2.2)
				draw_line(c_tr, c_tr + Vector2(-bk, 0.0), c_hi, 2.2)
				draw_line(c_tr, c_tr + Vector2(0.0, bk), c_hi, 2.2)
				draw_line(c_bl, c_bl + Vector2(bk, 0.0), c_hi, 2.2)
				draw_line(c_bl, c_bl + Vector2(0.0, -bk), c_hi, 2.2)
				draw_line(c_br, c_br + Vector2(-bk, 0.0), c_hi, 2.2)
				draw_line(c_br, c_br + Vector2(0.0, -bk), c_hi, 2.2)

				# Compact Cyber Label Pill Directly Above Top Bracket
				var full_tag: String = tag
				if stunned:
					full_tag = "⚡ " + ShiftLoc.t("scan_stunned")
				elif shielded:
					full_tag = "◆ " + tag
				var tag_w: float = maxf(float(full_tag.length()) * 7.8 + 44.0, 86.0)
				var tag_rect := Rect2(pos.x - tag_w * 0.5, c_tl.y - 21.0, tag_w, 17.0)
				draw_rect(tag_rect, Color(0.02, 0.03, 0.07, a * 0.80))
				draw_rect(Rect2(tag_rect.position, Vector2(2.5, tag_rect.size.y)), c_hi)
				draw_rect(tag_rect, c_lo, false, 1.0)
				draw_string(font_ui, Vector2(tag_rect.position.x + 6.0, tag_rect.position.y + 12.5), full_tag, HORIZONTAL_ALIGNMENT_LEFT, tag_w - 34.0, 10, Color(0.95, 0.98, 1.0, a))
				draw_string(font_mono, Vector2(tag_rect.end.x - 34.0, tag_rect.position.y + 12.5), dist_str, HORIZONTAL_ALIGNMENT_RIGHT, 30.0, 10, c_hi)

				# Segmented mini HP pips right under bottom bracket (when max_hp > 1)
				if hp_max > 1:
					var pip_w: float = 8.0
					var pip_gap: float = 2.5
					var tot_w: float = float(hp_max) * pip_w + float(hp_max - 1) * pip_gap
					var px0: float = pos.x - tot_w * 0.5
					var py0: float = c_bl.y + 4.0
					for k in range(hp_max):
						var pc: Color = c_hi if k < hp_cur else Color(0.25, 0.28, 0.36, a * 0.45)
						draw_rect(Rect2(px0 + float(k) * (pip_w + pip_gap), py0, pip_w, 3.5), pc)
			else:
				# OFF-SCREEN / BEHIND-PLAYER DIRECTIONAL EDGE CHEVRON!
				var ang: float = float(m["angle"])
				var fwd := Vector2(cos(ang), sin(ang))
				var side := Vector2(-fwd.y, fwd.x)
				var tip: Vector2 = pos + fwd * 12.0
				var wing_l: Vector2 = pos - fwd * 8.0 + side * 9.0
				var wing_r: Vector2 = pos - fwd * 8.0 - side * 9.0
				var notch: Vector2 = pos - fwd * 4.0
				var chev := PackedVector2Array([tip, wing_l, notch, wing_r])
				draw_colored_polygon(chev, Color(col.r, col.g, col.b, a * 0.88))
				var chev_o := PackedVector2Array([tip, wing_l, notch, wing_r, tip])
				draw_polyline(chev_o, Color(1.0, 1.0, 1.0, a * 0.85), 1.3, true)

				# Inward-offset distance + short tag badge so it never clips off the screen edge
				var lbl_pos: Vector2 = pos - fwd * 28.0
				lbl_pos.x = clampf(lbl_pos.x, 42.0, vp.x - 42.0)
				lbl_pos.y = clampf(lbl_pos.y, 42.0, vp.y - 42.0)
				var badge_r := Rect2(lbl_pos.x - 28.0, lbl_pos.y - 9.0, 56.0, 18.0)
				draw_rect(badge_r, Color(0.02, 0.03, 0.07, a * 0.78))
				draw_rect(badge_r, c_lo, false, 1.0)
				draw_string(font_mono, Vector2(badge_r.position.x, badge_r.position.y + 13.0), dist_str, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 11, c_hi)

	func _draw_guided_rail_overlay(vp: Vector2) -> void:
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		var fuel: float = clampf(float(guided_info.get("fuel", 0.0)), 0.0, 1.0)
		var g_kills: int = int(guided_info.get("kills", 0))
		var body_pos: Vector2 = guided_info.get("body_pos", vp * 0.5) as Vector2
		var body_on: bool = bool(guided_info.get("body_on_screen", true))
		var body_ang: float = float(guided_info.get("body_angle", 0.0))
		var body_dist: float = float(guided_info.get("body_dist", 0.0))
		var pulse: float = 0.55 + 0.45 * sin(_t * 14.0)

		# Amber remote-guidance viewfinder corners
		var gc := Color(1.0, 0.78, 0.16, 0.72)
		var m: float = 18.0
		var al: float = 34.0
		draw_line(Vector2(m, m), Vector2(m + al, m), gc, 2.2)
		draw_line(Vector2(m, m), Vector2(m, m + al), gc, 2.2)
		draw_line(Vector2(vp.x - m, m), Vector2(vp.x - m - al, m), gc, 2.2)
		draw_line(Vector2(vp.x - m, m), Vector2(vp.x - m, m + al), gc, 2.2)
		draw_line(Vector2(m, vp.y - m), Vector2(m + al, vp.y - m), gc, 2.2)
		draw_line(Vector2(m, vp.y - m), Vector2(m, vp.y - m - al), gc, 2.2)
		draw_line(Vector2(vp.x - m, vp.y - m), Vector2(vp.x - m - al, vp.y - m), gc, 2.2)
		draw_line(Vector2(vp.x - m, vp.y - m), Vector2(vp.x - m, vp.y - m - al), gc, 2.2)

		# Top-Center Guided Rail Control Bar + Exposed Body Warning
		var bw: float = 436.0
		var bh: float = 52.0
		var bx: float = (vp.x - bw) * 0.5
		var by: float = 84.0 if boss_active else 20.0
		var brect := Rect2(bx, by, bw, bh)
		draw_rect(brect, Color(0.05, 0.03, 0.02, 0.86))
		draw_rect(brect, Color(1.0, 0.78, 0.16, 0.84), false, 1.5)
		draw_rect(Rect2(bx, by, 4.0, bh), Color(1.0, 0.24, 0.20, 0.85 + 0.15 * pulse))
		draw_circle(Vector2(bx + 18.0, by + 14.0), 4.0, Color(1.0, 0.22, 0.22, pulse))

		var hdr_txt: String = ShiftLoc.t("guided_hud_banner")
		if g_kills > 0:
			hdr_txt += "   [x%d]" % g_kills
		draw_string(font_ui, Vector2(bx + 28.0, by + 18.0), hdr_txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 38.0, 12, Color(1.0, 0.90, 0.45))

		# Fuel bar
		var fx: float = bx + 16.0
		var fy: float = by + 26.0
		var fw: float = bw - 32.0
		draw_rect(Rect2(fx, fy, fw, 7.0), Color(0.14, 0.10, 0.04, 0.92))
		var fcol: Color = Color(1.0, 0.28, 0.16) if fuel < 0.25 else ShiftConst.COL_AMBER
		draw_rect(Rect2(fx, fy, fw * fuel, 7.0), fcol)

		var hint_key: String = "guided_hud_hint_zg" if bool(guided_info.get("zero_g", false)) else "guided_hud_hint"
		draw_string(font_mono, Vector2(bx + 12.0, by + 46.0), ShiftLoc.t(hint_key), HORIZONTAL_ALIGNMENT_CENTER, bw - 24.0, 10, Color(0.92, 0.94, 0.98, 0.88))

		# Exposed Player Body Tether Marker (always visible so player monitors body safety!)
		var warn_col := Color(1.0, 0.26, 0.22, 0.72 + 0.28 * pulse)
		var dist_s: String = "%dm" % int(roundf(body_dist))
		if body_on:
			var r_b: float = 15.0 + sin(_t * 10.0) * 2.5
			draw_arc(body_pos, r_b, 0.0, TAU, 24, warn_col, 2.0)
			var tag_s: String = ShiftLoc.t("guided_body_tag")
			var tw: float = maxf(float(tag_s.length()) * 8.2 + 24.0, 104.0)
			var tr := Rect2(body_pos.x - tw * 0.5, body_pos.y - r_b - 22.0, tw, 17.0)
			draw_rect(tr, Color(0.12, 0.02, 0.03, 0.86))
			draw_rect(tr, warn_col, false, 1.2)
			draw_string(font_ui, Vector2(tr.position.x + 4.0, tr.position.y + 12.5), tag_s, HORIZONTAL_ALIGNMENT_CENTER, tw - 8.0, 10, Color(1.0, 0.84, 0.78))
		else:
			var fwd := Vector2(cos(body_ang), sin(body_ang))
			var side := Vector2(-fwd.y, fwd.x)
			var tip: Vector2 = body_pos + fwd * 14.0
			var wl: Vector2 = body_pos - fwd * 9.0 + side * 10.0
			var wr: Vector2 = body_pos - fwd * 9.0 - side * 10.0
			var nt: Vector2 = body_pos - fwd * 4.5
			draw_colored_polygon(PackedVector2Array([tip, wl, nt, wr]), warn_col)
			draw_polyline(PackedVector2Array([tip, wl, nt, wr, tip]), Color.WHITE, 1.4, true)
			var lp: Vector2 = body_pos - fwd * 34.0
			lp.x = clampf(lp.x, 62.0, vp.x - 62.0)
			lp.y = clampf(lp.y, 44.0, vp.y - 44.0)
			var br := Rect2(lp.x - 52.0, lp.y - 10.0, 104.0, 20.0)
			draw_rect(br, Color(0.12, 0.02, 0.03, 0.86))
			draw_rect(br, warn_col, false, 1.2)
			draw_string(font_ui, Vector2(br.position.x + 4.0, br.position.y + 14.0), "%s %s" % [ShiftLoc.t("guided_body_tag"), dist_s], HORIZONTAL_ALIGNMENT_CENTER, 96.0, 10, Color(1.0, 0.84, 0.78))

	func _draw_hex(c: Vector2, r: float, col: Color, width: float = 1.1, fill_a: float = 0.0) -> void:
		var pts := PackedVector2Array()
		pts.resize(7)
		for k in range(6):
			var a: float = float(k) * (TAU / 6.0) + PI / 6.0
			pts[k] = c + Vector2(cos(a) * r, sin(a) * r)
		pts[6] = pts[0]
		if fill_a > 0.005:
			var fpts := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[5]])
			draw_colored_polygon(fpts, Color(col.r, col.g, col.b, fill_a))
		draw_polyline(pts, col, width, true)

	func _draw_mech_cockpit_overlay(vp: Vector2) -> void:
		var a_flash: float = clampf(float(mech_info.get("armor_flash", 0.0)), 0.0, 1.0)
		var armor: int = int(mech_info.get("armor", 10))
		var max_armor: int = maxi(int(mech_info.get("max_armor", 10)), 1)
		var timer: float = float(mech_info.get("timer", 10.0))
		var dur: float = maxf(float(mech_info.get("duration", 10.0)), 0.1)

		if not is_fp:
			# Clean compact corner brackets in Top-Down Mech mode
			var td_col: Color = Color(1.0, 0.26, 0.16, 0.65) if a_flash > 0.1 else Color(1.0, 0.74, 0.16, 0.42)
			var s_td: float = 28.0
			var p_td: float = 12.0
			draw_line(Vector2(p_td, p_td + s_td), Vector2(p_td + s_td * 0.55, p_td), td_col, 2.0)
			draw_line(Vector2(p_td + s_td * 0.55, p_td), Vector2(p_td + s_td * 1.9, p_td), td_col, 2.0)
			draw_line(Vector2(vp.x - p_td, p_td + s_td), Vector2(vp.x - p_td - s_td * 0.55, p_td), td_col, 2.0)
			draw_line(Vector2(vp.x - p_td - s_td * 0.55, p_td), Vector2(vp.x - p_td - s_td * 1.9, p_td), td_col, 2.0)
			if a_flash > 0.04:
				draw_rect(Rect2(0.0, 0.0, vp.x, vp.y), Color(1.0, 0.24, 0.12, a_flash * 0.20), false, 10.0)
			return

		# =========================================================================
		# HIGH-TECH TITANFALL × IRON-BEAR FIRST-PERSON NEURAL MECH COCKPIT HUD!
		# =========================================================================
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		var boot: float = clampf(_mech_fp_boot, 0.0, 1.0)
		var boot_e: float = boot * boot * (3.0 - 2.0 * boot)
		var sway: Vector2 = _mech_sway
		var yaw: float = float(mech_info.get("yaw", 0.0))
		var pitch: float = float(mech_info.get("pitch", 0.0))
		var roll: float = float(mech_info.get("roll", 0.0))
		var alt: float = float(mech_info.get("altitude", 0.0))
		var spd: float = float(mech_info.get("speed", 0.0))
		var zero_g: bool = bool(mech_info.get("zero_g", false))
		var g_spin: float = clampf(float(mech_info.get("gatling_spin", 0.0)), 0.0, 1.0)
		var c_chg: float = clampf(float(mech_info.get("cannon_charge", 0.0)), 0.0, 1.0)
		var low_armor: bool = (armor <= 3)
		var low_time: bool = (timer <= 2.5)
		var pulse_fast: float = 0.50 + 0.50 * sin(_t * 14.0)

		var c_cyan := Color(0.10, 0.94, 1.0, 0.78 * boot_e)
		var c_amber := Color(1.0, 0.76, 0.16, 0.84 * boot_e)
		var c_crit := Color(1.0, 0.24, 0.16, (0.72 + 0.28 * pulse_fast) * boot_e)
		var c_frame := c_crit if (a_flash > 0.12 or low_armor) else c_amber
		var hull_tint := Color(0.025, 0.032, 0.052, 0.36 * boot_e)

		# 1. PHYSICAL ARMORED COCKPIT CANOPY SILHOUETTE + DUAL-BEVEL NEON STRUTS
		var sp: Vector2 = sway * 0.55
		# Left & Right Upper Armored Canopy Pillars
		var top_l := PackedVector2Array([
			Vector2(0.0, 0.0), Vector2(vp.x * 0.19, 0.0),
			Vector2(vp.x * 0.15, 16.0) + sp * 0.4, Vector2(22.0, 44.0) + sp * 0.4,
			Vector2(10.0, vp.y * 0.36) + sp * 0.3, Vector2(0.0, vp.y * 0.40)
		])
		var top_r := PackedVector2Array([
			Vector2(vp.x, 0.0), Vector2(vp.x * 0.81, 0.0),
			Vector2(vp.x * 0.85, 16.0) + sp * 0.4, Vector2(vp.x - 22.0, 44.0) + sp * 0.4,
			Vector2(vp.x - 10.0, vp.y * 0.36) + sp * 0.3, Vector2(vp.x, vp.y * 0.40)
		])
		draw_colored_polygon(top_l, hull_tint)
		draw_colored_polygon(top_r, hull_tint)

		# Crisp illuminated inner cockpit bevel lines (Left & Right)
		var rib_l := PackedVector2Array([
			Vector2(vp.x * 0.19, 0.0), Vector2(vp.x * 0.15, 16.0) + sp * 0.4,
			Vector2(22.0, 44.0) + sp * 0.4, Vector2(10.0, vp.y * 0.36) + sp * 0.3
		])
		var rib_r := PackedVector2Array([
			Vector2(vp.x * 0.81, 0.0), Vector2(vp.x * 0.85, 16.0) + sp * 0.4,
			Vector2(vp.x - 22.0, 44.0) + sp * 0.4, Vector2(vp.x - 10.0, vp.y * 0.36) + sp * 0.3
		])
		draw_polyline(rib_l, Color(c_frame.r, c_frame.g, c_frame.b, 0.62 * boot_e), 2.2, true)
		draw_polyline(rib_r, Color(c_frame.r, c_frame.g, c_frame.b, 0.62 * boot_e), 2.2, true)
		# Lower angled armored side cheek rails
		draw_line(Vector2(10.0, vp.y * 0.64) + sp * 0.3, Vector2(18.0, vp.y - 26.0) + sp * 0.3, Color(c_cyan.r, c_cyan.g, c_cyan.b, 0.42 * boot_e), 2.0)
		draw_line(Vector2(vp.x - 10.0, vp.y * 0.64) + sp * 0.3, Vector2(vp.x - 18.0, vp.y - 26.0) + sp * 0.3, Color(c_cyan.r, c_cyan.g, c_cyan.b, 0.42 * boot_e), 2.0)

		# 2. CURVED HOLOGRAPHIC VISOR GLASS OUTER LENS RIMS (TITANFALL CURVATURE!)
		var lens_r: float = vp.y * 0.86
		var lens_col := Color(0.10, 0.94, 1.0, (0.20 + a_flash * 0.45) * boot_e)
		if a_flash > 0.08:
			lens_col = Color(1.0, 0.24, 0.16, a_flash * 0.72)
		draw_arc(Vector2(-lens_r + 48.0 + sp.x * 0.5, vp.y * 0.5 + sp.y * 0.5), lens_r, -0.46, 0.46, 28, lens_col, 2.0)
		draw_arc(Vector2(vp.x + lens_r - 48.0 + sp.x * 0.5, vp.y * 0.5 + sp.y * 0.5), lens_r, PI - 0.46, PI + 0.46, 28, lens_col, 2.0)

		# 3. HOLOGRAPHIC HEX-SHIELD MICRO-CELLS IN OUTER VISOR MARGINS (PULSES ON HIT!)
		var hex_base_a: float = (0.14 + a_flash * 0.58) * boot_e
		var hex_col: Color = Color(1.0, 0.28, 0.16, hex_base_a) if a_flash > 0.08 else Color(0.12, 0.92, 1.0, hex_base_a)
		var hex_fill: float = a_flash * 0.24
		var hr: float = 16.0
		var hex_pts: Array = [
			Vector2(28.0, vp.y * 0.45), Vector2(54.0, vp.y * 0.48), Vector2(28.0, vp.y * 0.52),
			Vector2(54.0, vp.y * 0.55), Vector2(28.0, vp.y * 0.59),
			Vector2(vp.x - 28.0, vp.y * 0.45), Vector2(vp.x - 54.0, vp.y * 0.48), Vector2(vp.x - 28.0, vp.y * 0.52),
			Vector2(vp.x - 54.0, vp.y * 0.55), Vector2(vp.x - 28.0, vp.y * 0.59),
		]
		for hp in hex_pts:
			_draw_hex((hp as Vector2) + sp * 0.5, hr, hex_col, 1.15, hex_fill)

		# 4. TOP-CENTER LIVE SCROLLING HOLOGRAPHIC AZIMUTH COMPASS (N / NE / E / SE / S / SW / W / NW)
		var comp_y: float = 20.0
		if boss_active and slowmo_alpha > 0.08:
			comp_y = 130.0
		elif boss_active:
			comp_y = 96.0
		elif slowmo_alpha > 0.08:
			comp_y = 56.0
		var comp_w: float = 312.0
		var comp_h: float = 26.0
		var comp_cx: float = vp.x * 0.5 + sway.x * 0.45
		var comp_x0: float = comp_cx - comp_w * 0.5
		var comp_rect := Rect2(comp_x0, comp_y, comp_w, comp_h)
		draw_rect(comp_rect, Color(0.02, 0.05, 0.09, 0.68 * boot_e))
		draw_line(Vector2(comp_x0, comp_y), Vector2(comp_x0 + comp_w, comp_y), Color(c_cyan.r, c_cyan.g, c_cyan.b, 0.45 * boot_e), 1.2)
		draw_line(Vector2(comp_x0, comp_y + comp_h), Vector2(comp_x0 + comp_w, comp_y + comp_h), Color(c_amber.r, c_amber.g, c_amber.b, 0.55 * boot_e), 1.2)
		# Compute compass heading in degrees [0..360) where facing -Z (yaw=0) is North (0°)
		var hdg_deg: float = fposmod(-rad_to_deg(yaw), 360.0)
		var px_per_deg: float = 2.6
		var start_tick: int = int(floor((hdg_deg - 58.0) / 15.0)) * 15
		var card_map: Dictionary = {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
		for step_k in range(10):
			var deg_val: int = start_tick + step_k * 15
			var diff_d: float = float(deg_val) - hdg_deg
			var tx: float = comp_cx + diff_d * px_per_deg
			if tx < comp_x0 + 10.0 or tx > comp_x0 + comp_w - 10.0:
				continue
			var norm_d: int = posmod(deg_val, 360)
			var edge_fade: float = clampf(1.0 - absf(tx - comp_cx) / (comp_w * 0.5), 0.0, 1.0)
			var is_card: bool = card_map.has(norm_d)
			var tick_h: float = 8.0 if is_card else 4.5
			var tcol: Color = Color(1.0, 0.82, 0.24, edge_fade * 0.92 * boot_e) if is_card else Color(0.24, 0.92, 1.0, edge_fade * 0.58 * boot_e)
			draw_line(Vector2(tx, comp_y + comp_h - tick_h), Vector2(tx, comp_y + comp_h), tcol, 1.6 if is_card else 1.1)
			if is_card:
				draw_string(font_mono, Vector2(tx - 12.0, comp_y + 13.0), String(card_map[norm_d]), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 11, tcol)
			elif norm_d % 30 == 0:
				draw_string(font_mono, Vector2(tx - 14.0, comp_y + 13.0), "%03d" % norm_d, HORIZONTAL_ALIGNMENT_CENTER, 28.0, 9, tcol)
		# Golden center heading caret + crisp digital readout pill
		var caret := PackedVector2Array([
			Vector2(comp_cx, comp_y + comp_h + 1.0),
			Vector2(comp_cx - 5.0, comp_y + comp_h + 7.0),
			Vector2(comp_cx + 5.0, comp_y + comp_h + 7.0),
		])
		draw_colored_polygon(caret, c_amber)
		draw_string(font_mono, Vector2(comp_cx - 32.0, comp_y + comp_h + 18.0), "HDG %03d°" % (int(roundf(hdg_deg)) % 360), HORIZONTAL_ALIGNMENT_CENTER, 64.0, 10, Color(1.0, 0.90, 0.54, 0.86 * boot_e))

		# 5. DYNAMIC CURVED PERIPHERAL HOLOGRAPHIC WING ARCS (ARMOR / GATLING / FUEL / PLASMA CAP!)
		var wc: Vector2 = vp * 0.5 + sway
		var r_wing: float = clampf(minf(vp.x, vp.y) * 0.345, 200.0, 315.0)
		var span_half: float = 0.52 # ~60° curved wing arc on each side

		# --- LEFT CURVED WING: 10-SEGMENT PERIPHERAL ARMOR ARC + GATLING RPM + FLIGHT TELEMETRY ---
		# Thin outer guide arc
		draw_arc(wc, r_wing + 12.0, PI - span_half, PI + span_half, 24, Color(0.10, 0.92, 1.0, 0.24 * boot_e), 1.2)
		# 10 individual curved Armor segments mirroring 10-bar Armor right in your visor!
		var seg_step: float = (span_half * 2.0) / float(max_armor)
		var seg_gap: float = 0.018
		for ai in range(max_armor):
			var sa1: float = (PI + span_half) - float(ai) * seg_step - seg_gap * 0.5
			var sa0: float = sa1 - seg_step + seg_gap
			var intact: bool = ai < armor
			var scol: Color
			if intact:
				scol = c_crit if (a_flash > 0.12 or low_armor) else Color(1.0, 0.78, 0.18, 0.88 * boot_e)
			else:
				scol = Color(0.28, 0.34, 0.42, 0.24 * boot_e)
			draw_arc(wc, r_wing + 2.0, sa0, sa1, 6, scol, 5.2 if intact else 2.2)

		# Inner Left Gatling Rotary RPM Curved Bar
		draw_arc(wc, r_wing - 10.0, PI - span_half * 0.82, PI + span_half * 0.82, 20, Color(0.18, 0.12, 0.06, 0.45 * boot_e), 3.6)
		if g_spin > 0.02:
			var g_a0: float = PI + span_half * 0.82 - (span_half * 1.64) * g_spin
			draw_arc(wc, r_wing - 10.0, g_a0, PI + span_half * 0.82, 18, Color(1.0, 0.54, 0.12, 0.92 * boot_e), 3.6)

		# Left Wing Crisp Digital Avionics Readout Stack
		var l_lbl_x: float = wc.x - r_wing - 106.0
		var l_lbl_y: float = wc.y - 34.0
		var rpm_val: int = int(roundf(lerpf(120.0, 1800.0, g_spin)))
		draw_string(font_mono, Vector2(l_lbl_x, l_lbl_y), "ARMOR %02d/%02d" % [armor, max_armor], HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 10, c_crit if low_armor else c_amber)
		draw_string(font_mono, Vector2(l_lbl_x, l_lbl_y + 16.0), "GAT %4d RPM" % rpm_val, HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 10, Color(1.0, 0.68, 0.20, 0.88 * boot_e) if g_spin > 0.1 else Color(0.68, 0.78, 0.88, 0.65 * boot_e))
		draw_string(font_mono, Vector2(l_lbl_x, l_lbl_y + 38.0), "ALT %+05.1fm" % alt, HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 10, Color(0.32, 0.94, 1.0, 0.72 * boot_e))
		draw_string(font_mono, Vector2(l_lbl_x, l_lbl_y + 54.0), "VEL %04.1fm/s" % spd, HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 10, Color(0.32, 0.94, 1.0, 0.72 * boot_e))

		# --- RIGHT CURVED WING: 10.0s REACTOR FUEL ARC + PLASMA CANNON CAPACITOR + SYS STATUS ---
		draw_arc(wc, r_wing + 12.0, -span_half, span_half, 24, Color(0.10, 0.92, 1.0, 0.24 * boot_e), 1.2)
		# Outer Reactor Duration Arc
		var fuel_r: float = clampf(timer / dur, 0.0, 1.0)
		draw_arc(wc, r_wing + 2.0, -span_half, span_half, 24, Color(0.14, 0.20, 0.28, 0.35 * boot_e), 4.6)
		if fuel_r > 0.005:
			var f_col: Color = c_crit if low_time else c_cyan
			var fa0: float = span_half - (span_half * 2.0) * fuel_r
			draw_arc(wc, r_wing + 2.0, fa0, span_half, 24, f_col, 4.8)

		# Inner Right Charged AOE Plasma Capacitor Arc
		draw_arc(wc, r_wing - 10.0, -span_half * 0.82, span_half * 0.82, 20, Color(0.06, 0.14, 0.20, 0.45 * boot_e), 3.6)
		if c_chg > 0.02:
			var ca0: float = span_half * 0.82 - (span_half * 1.64) * c_chg
			var c_col: Color = Color(1.0, 0.94, 0.56, 0.96 * boot_e) if c_chg >= 0.80 else c_cyan
			draw_arc(wc, r_wing - 10.0, ca0, span_half * 0.82, 18, c_col, 4.0)

		# Right Wing Crisp Digital Avionics Readout Stack
		var r_lbl_x: float = wc.x + r_wing + 18.0
		var r_lbl_y: float = wc.y - 34.0
		draw_string(font_mono, Vector2(r_lbl_x, r_lbl_y), "CORE %04.1fs" % timer, HORIZONTAL_ALIGNMENT_LEFT, 96.0, 10, c_crit if low_time else c_cyan)
		draw_string(font_mono, Vector2(r_lbl_x, r_lbl_y + 16.0), "CAP %3d%%" % int(roundf(c_chg * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, 96.0, 10, Color(1.0, 0.94, 0.54, 0.95 * boot_e) if c_chg >= 0.80 else Color(0.68, 0.88, 0.96, 0.72 * boot_e))
		draw_string(font_mono, Vector2(r_lbl_x, r_lbl_y + 38.0), "EVA 0.0G" if zero_g else "GRAV 1.0G", HORIZONTAL_ALIGNMENT_LEFT, 96.0, 10, c_amber if zero_g else Color(0.32, 0.94, 1.0, 0.72 * boot_e))
		var sys_txt: String = "SYS NOMINAL"
		var sys_col: Color = Color(0.24, 1.0, 0.72, 0.78 * boot_e)
		if a_flash > 0.10:
			sys_txt = ShiftLoc.t("hud_cockpit_impact")
			sys_col = c_crit
		elif low_armor:
			sys_txt = ShiftLoc.t("hud_cockpit_low_armor")
			sys_col = c_crit
		elif low_time:
			sys_txt = ShiftLoc.t("hud_cockpit_eject_soon")
			sys_col = c_crit
		draw_string(font_ui, Vector2(r_lbl_x, r_lbl_y + 54.0), sys_txt, HORIZONTAL_ALIGNMENT_LEFT, 122.0, 10, sys_col)

		# 6. DYNAMIC FIGHTER-JET ARTIFICIAL HORIZON & PITCH LADDER (FLANKING CENTER, 100% CLEAR CROSSHAIR!)
		var hc: Vector2 = vp * 0.5 + sway * 0.5
		var pitch_deg: float = rad_to_deg(pitch)
		var px_per_pdeg: float = 3.2
		var c_cos: float = cos(roll)
		var c_sin: float = sin(roll)
		var h_gap: float = 112.0
		for p_rung in [-45, -30, -15, 0, 15, 30, 45]:
			var dy: float = (pitch_deg - float(p_rung)) * px_per_pdeg
			if absf(dy) > 108.0:
				continue
			var fade_p: float = clampf(1.0 - absf(dy) / 112.0, 0.0, 1.0)
			var is_zero: bool = (p_rung == 0)
			var rung_w: float = 34.0 if is_zero else 20.0
			var cap_h: float = 6.0 if p_rung >= 0 else -6.0
			var pcol: Color = Color(0.14, 0.96, 1.0, fade_p * (0.48 if is_zero else 0.30) * boot_e)
			for side_s in [-1.0, 1.0]:
				var lx0 := Vector2(side_s * h_gap, dy)
				var lx1 := Vector2(side_s * (h_gap + rung_w), dy)
				var lx2 := Vector2(side_s * h_gap, dy + cap_h)
				var p0 := hc + Vector2(lx0.x * c_cos - lx0.y * c_sin, lx0.x * c_sin + lx0.y * c_cos)
				var p1 := hc + Vector2(lx1.x * c_cos - lx1.y * c_sin, lx1.x * c_sin + lx1.y * c_cos)
				var p2 := hc + Vector2(lx2.x * c_cos - lx2.y * c_sin, lx2.x * c_sin + lx2.y * c_cos)
				draw_line(p0, p1, pcol, 1.8 if is_zero else 1.2)
				if not is_zero:
					draw_line(p0, p2, pcol, 1.2)
			if not is_zero and absf(dy) < 92.0:
				var tag_p := Vector2(h_gap + rung_w + 6.0, dy)
				var rp := hc + Vector2(tag_p.x * c_cos - tag_p.y * c_sin, tag_p.x * c_sin + tag_p.y * c_cos)
				draw_string(font_mono, rp + Vector2(0.0, 3.5), "%+d" % p_rung, HORIZONTAL_ALIGNMENT_LEFT, 28.0, 9, pcol)

		# 7. NEURAL COCKPIT BOOT-UP SCANLINE SWEEP (FIRST 0.42s ON ENTRY!)
		if boot < 0.99:
			var scan_y: float = boot * vp.y
			var b_alpha: float = (1.0 - boot) * 0.92
			draw_rect(Rect2(0.0, maxf(scan_y - 36.0, 0.0), vp.x, 36.0), Color(0.08, 0.92, 1.0, b_alpha * 0.12))
			draw_line(Vector2(0.0, scan_y), Vector2(vp.x, scan_y), Color(0.24, 0.98, 1.0, b_alpha), 2.4)
			draw_line(Vector2(0.0, scan_y + 2.5), Vector2(vp.x, scan_y + 2.5), Color(1.0, 0.78, 0.18, b_alpha * 0.75), 1.4)
			draw_string(font_mono, Vector2(vp.x * 0.5 - 220.0, vp.y * 0.5 - 66.0), ShiftLoc.t("hud_cockpit_boot"), HORIZONTAL_ALIGNMENT_CENTER, 440.0, 12, Color(0.86, 0.98, 1.0, b_alpha))

		# 8. CRITICAL DAMAGE / IMPACT PERIMETER PULSE
		if a_flash > 0.04:
			draw_rect(Rect2(0.0, 0.0, vp.x, vp.y), Color(1.0, 0.22, 0.14, a_flash * 0.24), false, 14.0)
		elif low_armor or low_time:
			draw_rect(Rect2(4.0, 4.0, vp.x - 8.0, vp.y - 8.0), Color(1.0, 0.20, 0.14, 0.16 * pulse_fast), false, 4.0)

	func _draw_possession_overlay(vp: Vector2) -> void:
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		var poss: bool = bool(shift_info.get("possessing", false))
		var pulse: float = 0.65 + 0.35 * sin(_t * 8.5)

		# 1. [SHIFT] SOUL-LOCK TARGETING BRACKET OVER BEST VISIBLE ENTITY (Works through Containment Glass!)
		if shift_info.has("lock_pos"):
			var lp: Vector2 = shift_info["lock_pos"] as Vector2
			var lname: String = String(shift_info.get("lock_name", "ENTITY"))
			var ldist: int = int(roundf(float(shift_info.get("lock_dist", 10.0))))
			var lcol: Color = Color(1.0, 0.78, 0.18, 0.92 * pulse) if not poss else Color(1.0, 0.28, 0.42, 0.88 * pulse)
			var r: float = 22.0 + sin(_t * 7.0) * 2.5
			var dpts := PackedVector2Array([
				lp + Vector2(0.0, -r), lp + Vector2(r, 0.0),
				lp + Vector2(0.0, r), lp + Vector2(-r, 0.0), lp + Vector2(0.0, -r)
			])
			draw_polyline(dpts, Color(0.02, 0.02, 0.04, 0.72), 4.2, true)
			draw_polyline(dpts, lcol, 2.2, true)
			var ltxt: String = ShiftLoc.tf("hud_possess_hop" if poss else "hud_possess_lock", [lname, ldist])
			var pill_w: float = maxf(font_ui.get_string_size(ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 18.0, 148.0)
			var pr := Rect2(lp.x - pill_w * 0.5, lp.y - r - 24.0, pill_w, 19.0)
			draw_rect(pr, Color(0.05, 0.03, 0.04, 0.84))
			draw_rect(pr, lcol, false, 1.3)
			draw_string(font_ui, Vector2(pr.position.x, pr.position.y + 13.5), ltxt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 11, Color.WHITE)

		# 2. POSSESSED VESSEL RIM + 1-HIT LETHAL NEURAL SYNC WARNING & [RMB/E] SKILL BAR
		if poss:
			var m_p: float = 14.0
			var arm_p: float = 34.0
			var pcol := Color(1.0, 0.24, 0.34, 0.68)
			draw_line(Vector2(m_p, m_p), Vector2(m_p + arm_p, m_p), pcol, 2.6)
			draw_line(Vector2(m_p, m_p), Vector2(m_p, m_p + arm_p), pcol, 2.6)
			draw_line(Vector2(vp.x - m_p, m_p), Vector2(vp.x - m_p - arm_p, m_p), pcol, 2.6)
			draw_line(Vector2(vp.x - m_p, m_p), Vector2(vp.x - m_p, m_p + arm_p), pcol, 2.6)
			draw_line(Vector2(m_p, vp.y - m_p), Vector2(m_p + arm_p, vp.y - m_p), pcol, 2.6)
			draw_line(Vector2(m_p, vp.y - m_p), Vector2(m_p, vp.y - m_p - arm_p), pcol, 2.6)
			draw_line(Vector2(vp.x - m_p, vp.y - m_p), Vector2(vp.x - m_p - arm_p, vp.y - m_p), pcol, 2.6)
			draw_line(Vector2(vp.x - m_p, vp.y - m_p), Vector2(vp.x - m_p, vp.y - m_p - arm_p), pcol, 2.6)

			var cx: float = vp.x * 0.5
			var hy: float = vp.y * 0.5 + 32.0
			var warn_txt: String = ShiftLoc.t("hud_host_sync_warn")
			var ww: float = maxf(font_ui.get_string_size(warn_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 18.0, 168.0)
			var wrect := Rect2(cx - ww * 0.5, hy, ww, 17.0)
			draw_rect(wrect, Color(0.24, 0.03, 0.06, 0.86))
			draw_rect(wrect, Color(1.0, 0.24, 0.34, 0.85 * pulse), false, 1.2)
			draw_string(font_ui, Vector2(wrect.position.x, wrect.position.y + 12.5), warn_txt, HORIZONTAL_ALIGNMENT_CENTER, ww, 10, Color(1.0, 0.82, 0.82))

			# Live [RMB/E] Signature Monster Skill Cooldown Gauge right under the warning!
			var alt_cd: float = float(shift_info.get("host_alt_cd", 0.0))
			var alt_max: float = maxf(float(shift_info.get("host_alt_max_cd", 1.35)), 0.1)
			var bar_w: float = 132.0
			var by_s: float = hy + 21.0
			var brect := Rect2(cx - bar_w * 0.5, by_s, bar_w, 6.0)
			var ready_r: float = clampf(1.0 - (alt_cd / alt_max), 0.0, 1.0)
			var scol: Color = Color(0.18, 0.98, 0.86) if alt_cd <= 0.0 else ShiftConst.COL_AMBER
			draw_rect(brect, Color(0.06, 0.04, 0.08, 0.82))
			if ready_r > 0.01:
				draw_rect(Rect2(brect.position.x, brect.position.y, bar_w * ready_r, 6.0), scol)
			draw_rect(brect, Color(scol.r, scol.g, scol.b, 0.55), false, 1.0)
			var stxt: String = ShiftLoc.t("hud_host_skill_ready") if alt_cd <= 0.0 else ShiftLoc.tf("hud_host_skill_cd", [alt_cd])
			draw_string(font_mono, Vector2(cx - 100.0, by_s + 17.0), stxt, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 10, scol)

	func _draw_boss_hijack_overlay(vp: Vector2) -> void:
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		var danger: bool = bool(shift_info.get("boss_aiming_at_body", true))
		var hj_rem: float = float(shift_info.get("hijack_timer", 2.0))
		var hj_max: float = maxf(float(shift_info.get("hijack_max", 2.0)), 0.1)
		var hj_ratio: float = clampf(hj_rem / hj_max, 0.0, 1.0)
		var low_t: bool = hj_rem <= 0.65
		var pulse: float = 0.58 + 0.42 * sin(_t * (22.0 if low_t else 14.0))
		var rim_col: Color = Color(1.0, 0.16, 0.28, 0.78 * pulse) if (danger or low_t) else Color(0.14, 1.0, 0.64, 0.65)

		# 1. Sovereign Eclipse Rim Frame
		var m_b: float = 14.0
		var arm_b: float = 48.0
		draw_rect(Rect2(m_b, m_b, vp.x - m_b * 2.0, vp.y - m_b * 2.0), Color(rim_col.r, rim_col.g, rim_col.b, 0.18), false, 2.0)
		draw_line(Vector2(m_b, m_b), Vector2(m_b + arm_b, m_b), rim_col, 3.2)
		draw_line(Vector2(m_b, m_b), Vector2(m_b, m_b + arm_b), rim_col, 3.2)
		draw_line(Vector2(vp.x - m_b, m_b), Vector2(vp.x - m_b - arm_b, m_b), rim_col, 3.2)
		draw_line(Vector2(vp.x - m_b, m_b), Vector2(vp.x - m_b, m_b + arm_b), rim_col, 3.2)
		draw_line(Vector2(m_b, vp.y - m_b), Vector2(m_b + arm_b, vp.y - m_b), rim_col, 3.2)
		draw_line(Vector2(m_b, vp.y - m_b), Vector2(m_b, vp.y - m_b - arm_b), rim_col, 3.2)
		draw_line(Vector2(vp.x - m_b, vp.y - m_b), Vector2(vp.x - m_b - arm_b, vp.y - m_b), rim_col, 3.2)
		draw_line(Vector2(vp.x - m_b, vp.y - m_b), Vector2(vp.x - m_b, vp.y - m_b - arm_b), rim_col, 3.2)

		# Top Sovereign Control Header Pill + Urgent 2.0s Link Countdown Bar!
		var hdr: String = ShiftLoc.t("hud_boss_pov_header")
		var hw: float = clampf(font_ui.get_string_size(hdr, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 24.0, 360.0, minf(484.0, vp.x - 480.0))
		var hrect := Rect2((vp.x - hw) * 0.5, 98.0, hw, 34.0)
		draw_rect(hrect, Color(0.08, 0.03, 0.06, 0.90))
		draw_rect(hrect, ShiftConst.COL_RED if low_t else ShiftConst.COL_AMBER, false, 1.5)
		draw_string(font_ui, Vector2(hrect.position.x + 4.0, hrect.position.y + 13.5), hdr, HORIZONTAL_ALIGNMENT_CENTER, hw - 8.0, 10, Color(1.0, 0.92, 0.68))

		var tb_x: float = hrect.position.x + 12.0
		var tb_y: float = hrect.position.y + 19.0
		var tb_w: float = hw - 148.0
		var tcol: Color = ShiftConst.COL_RED if low_t else (ShiftConst.COL_AMBER if danger else Color(0.14, 1.0, 0.66))
		draw_rect(Rect2(tb_x, tb_y, tb_w, 9.0), Color(0.04, 0.02, 0.05, 0.92))
		if hj_ratio > 0.005:
			draw_rect(Rect2(tb_x, tb_y, tb_w * hj_ratio, 9.0), tcol)
			draw_rect(Rect2(tb_x, tb_y, tb_w * hj_ratio, 2.5), Color(1.0, 0.98, 0.92, 0.68))
		draw_rect(Rect2(tb_x, tb_y, tb_w, 9.0), Color(tcol.r, tcol.g, tcol.b, 0.55), false, 1.0)
		var t_lbl: String = ShiftLoc.tf("hud_boss_link_timer", [hj_rem])
		draw_string(font_mono, Vector2(tb_x + tb_w + 6.0, tb_y + 8.5), t_lbl, HORIZONTAL_ALIGNMENT_RIGHT, 122.0, 10, Color.WHITE if low_t else tcol)

		# 2. World-Projected Parked Body Tracker ("YOUR BODY — AIM AWAY!" vs "YOUR BODY SAFE!")
		if shift_info.has("body_pos"):
			var bp: Vector2 = shift_info["body_pos"] as Vector2
			var on_scr: bool = bool(shift_info.get("body_on_screen", true))
			var bdist: int = int(roundf(float(shift_info.get("body_dist", 20.0))))
			var bcol: Color = Color(1.0, 0.16, 0.28, 0.96) if danger else Color(0.14, 1.0, 0.66, 0.94)
			var btxt: String = "%s (%dm)" % [ShiftLoc.t("hud_boss_body_danger" if danger else "hud_boss_body_safe"), bdist]
			if on_scr:
				var bs: float = 20.0 + (sin(_t * 18.0) * 3.5 if danger else 0.0)
				draw_rect(Rect2(bp.x - bs, bp.y - bs, bs * 2.0, bs * 2.0), Color(0.02, 0.02, 0.03, 0.65), false, 4.5)
				draw_rect(Rect2(bp.x - bs, bp.y - bs, bs * 2.0, bs * 2.0), bcol, false, 2.4)
				draw_line(bp + Vector2(0.0, -bs - 8.0), bp + Vector2(0.0, -bs - 2.0), bcol, 2.4)
			else:
				var ang: float = float(shift_info.get("body_angle", 0.0))
				var dir_v := Vector2(cos(ang), sin(ang))
				var perp := Vector2(-dir_v.y, dir_v.x)
				var tri := PackedVector2Array([bp + dir_v * 14.0, bp - dir_v * 6.0 + perp * 9.0, bp - dir_v * 6.0 - perp * 9.0])
				draw_colored_polygon(tri, bcol)
			var tw: float = maxf(font_ui.get_string_size(btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16.0, 152.0)
			var tx: float = clampf(bp.x - tw * 0.5, 16.0, vp.x - tw - 16.0)
			var ty: float = clampf(bp.y - 46.0, 132.0, vp.y - 68.0)
			draw_rect(Rect2(tx, ty, tw, 20.0), Color(0.08, 0.02, 0.04, 0.88) if danger else Color(0.02, 0.10, 0.07, 0.86))
			draw_rect(Rect2(tx, ty, tw, 20.0), bcol, false, 1.5)
			draw_string(font_ui, Vector2(tx, ty + 14.0), btxt, HORIZONTAL_ALIGNMENT_CENTER, tw, 11, Color.WHITE)

# =========================================================================
# 2. CUSTOM VECTOR CYBER-GLASS CHROME, SEGMENTED GAUGES & WEAPON CARD ART
# =========================================================================

class HudChromeLayer:
	extends Control
	var is_fp: bool = false
	var stage_idx: int = 1
	var focus_ratio: float = 1.0
	var is_slowmo: bool = false
	var rewind_ratio: float = 0.0
	var is_rewinding: bool = false
	var current_weapon: int = 1
	var unlocked_weapons: Array = [true, true, true, true]
	var banner_alpha: float = 0.0
	var banner_col: Color = ShiftConst.COL_CYAN
	var hud_visible: bool = true
	var boss_active: bool = false
	var boss_hp: int = 180
	var boss_max_hp: int = 180
	var boss_phase: int = 1
	var boss_trail: float = 1.0
	var mech_info: Dictionary = {}
	var shift_info: Dictionary = {}
	var _t: float = 0.0
	var _last_usec: int = 0
	var _redraw_accum: float = 0.0
	var _footer_cache_key: String = ""
	var _footer_items: Array = []
	var _footer_k_widths: Array[float] = []
	var _footer_seg_widths: Array[float] = []
	var _footer_total_w: float = 0.0

	func _ready() -> void:
		_last_usec = Time.get_ticks_usec()

	func _process(_delta: float) -> void:
		var now_u: int = Time.get_ticks_usec()
		var rdt: float = (1.0 / 60.0) if OS.has_feature("movie") else clampf(float(now_u - _last_usec) / 1000000.0, 0.0001, 0.05)
		_last_usec = now_u
		_t += rdt
		if boss_active and boss_max_hp > 0:
			var target_r: float = clampf(float(boss_hp) / float(boss_max_hp), 0.0, 1.0)
			boss_trail = lerpf(boss_trail, target_r, clampf(rdt * 4.5, 0.0, 1.0))
		if OS.has_feature("web"):
			_redraw_accum += rdt
			if _redraw_accum >= 0.05:
				_redraw_accum = 0.0
				queue_redraw()
		else:
			queue_redraw()

	func _weapon_color(wid: int) -> Color:
		if wid == 0:
			return Color(0.16, 0.98, 0.84)
		if wid == 1:
			return ShiftConst.COL_CYAN
		if wid == 2:
			return ShiftConst.COL_MAGENTA
		return ShiftConst.COL_AMBER

	func _draw_chamfer_panel(rect: Rect2, c_tl: float, c_tr: float, c_br: float, c_bl: float, fill: Color, border: Color) -> void:
		var x0: float = rect.position.x
		var y0: float = rect.position.y
		var x1: float = rect.end.x
		var y1: float = rect.end.y
		var pts := PackedVector2Array([
			Vector2(x0 + c_tl, y0),
			Vector2(x1 - c_tr, y0),
			Vector2(x1, y0 + c_tr),
			Vector2(x1, y1 - c_br),
			Vector2(x1 - c_br, y1),
			Vector2(x0 + c_bl, y1),
			Vector2(x0, y1 - c_bl),
			Vector2(x0, y0 + c_tl),
		])
		draw_colored_polygon(pts, fill)
		var out := pts.duplicate()
		out.append(pts[0])
		draw_polyline(out, border, 1.25, true)

	func _draw() -> void:
		if not hud_visible:
			return
		var vp: Vector2 = get_viewport_rect().size
		if vp.x < 100.0 or vp.y < 100.0:
			return

		var glass := Color(0.032, 0.044, 0.086, 0.78)
		var border_dim := Color(0.46, 0.62, 0.82, 0.24)
		var mode_col: Color = ShiftConst.COL_MAGENTA if is_fp else ShiftConst.COL_CYAN

		# 1. TOP-LEFT TACTICAL MISSION MODULE (408 x 122)
		var tl_rect := Rect2(20.0, 16.0, 408.0, 122.0)
		_draw_chamfer_panel(tl_rect, 10.0, 4.0, 20.0, 4.0, glass, Color(mode_col.r, mode_col.g, mode_col.b, 0.42))
		# Glowing left vertical status rail
		draw_rect(Rect2(20.0, 26.0, 3.5, 102.0), mode_col)
		# Crisp internal horizontal hairlines separating Sector / Mode / Telemetry Trio
		draw_line(Vector2(30.0, 44.0), Vector2(416.0, 44.0), border_dim, 1.0)
		draw_line(Vector2(30.0, 86.0), Vector2(416.0, 86.0), border_dim, 1.0)
		# Telemetry Trio vertical dividers
		draw_line(Vector2(154.0, 92.0), Vector2(154.0, 131.0), border_dim, 1.0)
		draw_line(Vector2(272.0, 92.0), Vector2(272.0, 131.0), border_dim, 1.0)
		# Sector Number Pill Backing
		var sec_col: Color = Color(0.14, 1.0, 0.64) if stage_idx == 4 else (ShiftConst.COL_AMBER if stage_idx == 3 else (ShiftConst.COL_CYAN if stage_idx == 2 else ShiftConst.COL_MAGENTA))
		draw_rect(Rect2(32.0, 21.0, 30.0, 18.0), Color(sec_col.r, sec_col.g, sec_col.b, 0.22))
		draw_rect(Rect2(32.0, 21.0, 30.0, 18.0), Color(sec_col.r, sec_col.g, sec_col.b, 0.78), false, 1.2)

		# 1B. ELDRITCH BOSS HEALTH BAR (Top-Center when Boss active!)
		if boss_active and boss_max_hp > 0:
			_draw_boss_bar(vp)

		# 2. TOP-RIGHT SCORE CARD (234 x 58)
		var tr_rect := Rect2(vp.x - 254.0, 16.0, 234.0, 58.0)
		_draw_chamfer_panel(tr_rect, 4.0, 10.0, 4.0, 18.0, glass, Color(1.0, 0.78, 0.16, 0.42))
		draw_rect(Rect2(vp.x - 23.5, 26.0, 3.5, 42.0), ShiftConst.COL_AMBER)

		# 3. BOTTOM-LEFT BIOMETRIC GAUGE DECK (366 x 94)
		var bl_y: float = vp.y - 134.0
		var bl_rect := Rect2(20.0, bl_y, 366.0, 94.0)
		_draw_chamfer_panel(bl_rect, 4.0, 18.0, 4.0, 10.0, glass, Color(0.18, 0.85, 1.0, 0.34))
		draw_rect(Rect2(20.0, bl_y + 8.0, 3.5, 76.0), ShiftConst.COL_MAGENTA if is_slowmo else ShiftConst.COL_CYAN)

		# 20-Cell Segmented Shift Energy Bar (with crisp 45% EMP Threshold Marker!)
		var seg_x0: float = 34.0
		var seg_y0: float = bl_y + 27.0
		var seg_total_w: float = 334.0
		var seg_h: float = 13.0
		var n_segs: int = 20
		var gap: float = 3.0
		var sw: float = (seg_total_w - gap * float(n_segs - 1)) / float(n_segs)
		var lit_col: Color = ShiftConst.COL_MAGENTA if is_slowmo else ShiftConst.COL_CYAN
		var emp_ready: bool = (not is_fp) and focus_ratio >= 0.45
		if emp_ready:
			lit_col = Color(0.22, 1.0, 0.96)
		for i in range(n_segs):
			var frac0: float = float(i) / float(n_segs)
			var frac1: float = float(i + 1) / float(n_segs)
			var fill_k: float = clampf((focus_ratio - frac0) / (frac1 - frac0), 0.0, 1.0)
			var sx: float = seg_x0 + float(i) * (sw + gap)
			var srect := Rect2(sx, seg_y0, sw, seg_h)
			draw_rect(srect, Color(0.09, 0.13, 0.22, 0.72))
			if fill_k > 0.02:
				var fcol := Color(lit_col.r, lit_col.g, lit_col.b, 0.88 + 0.12 * fill_k)
				draw_rect(Rect2(sx, seg_y0, sw * fill_k, seg_h), fcol)
				draw_rect(Rect2(sx, seg_y0, sw * fill_k, 2.5), Color(0.92, 1.0, 1.0, 0.55))
		# 45% Top-Down EMP Activation Threshold Tick
		var emp_x: float = seg_x0 + seg_total_w * 0.45
		draw_line(Vector2(emp_x, seg_y0 - 3.0), Vector2(emp_x, seg_y0 + seg_h + 3.0), Color(1.0, 0.84, 0.24, 0.88), 1.8)

		# VHS Rewind Cassette Buffer Bar
		var rew_y0: float = bl_y + 68.0
		var rew_h: float = 11.0
		draw_rect(Rect2(seg_x0, rew_y0, seg_total_w, rew_h), Color(0.11, 0.05, 0.16, 0.78))
		var rcol: Color = ShiftConst.COL_CYAN if is_rewinding else ShiftConst.COL_MAGENTA
		var rw: float = seg_total_w * clampf(rewind_ratio, 0.0, 1.0)
		if rw > 1.0:
			draw_rect(Rect2(seg_x0, rew_y0, rw, rew_h), Color(rcol.r, rcol.g, rcol.b, 0.88))
			draw_rect(Rect2(seg_x0, rew_y0, rw, 2.5), Color(1.0, 0.88, 0.96, 0.48))
		# Tape second notches
		for k in range(1, 5):
			var tx: float = seg_x0 + seg_total_w * (float(k) * 0.2)
			draw_line(Vector2(tx, rew_y0), Vector2(tx, rew_y0 + rew_h), Color(0.02, 0.02, 0.05, 0.55), 1.2)
		draw_rect(Rect2(seg_x0, rew_y0, seg_total_w, rew_h), Color(rcol.r, rcol.g, rcol.b, 0.35), false, 1.0)
		# Small pulsing REC / REW status LED next to VHS title
		var led_a: float = 0.50 + 0.50 * sin(_t * (16.0 if is_rewinding else 4.2))
		draw_circle(Vector2(seg_x0 + 4.0, bl_y + 57.0), 3.2, Color(rcol.r, rcol.g, rcol.b, led_a))

		# 3B. IRON-SHIFT EXO-MECH STATUS / 10-BAR ARMOR & 10s DURATION DECK (Above Bottom-Left Deck!)
		if bool(mech_info.get("unlocked", false)):
			_draw_mech_status_panel(vp, bl_y)

		# 4. BOTTOM-RIGHT TACTICAL ARSENAL DOCK (424 x 94)
		var br_w: float = 424.0
		var br_x: float = vp.x - br_w - 20.0
		var br_y: float = vp.y - 134.0
		var mech_on: bool = bool(mech_info.get("active", false))
		var wcol_cur: Color = ShiftConst.COL_AMBER if mech_on else _weapon_color(current_weapon)
		var br_rect := Rect2(br_x, br_y, br_w, 94.0)
		_draw_chamfer_panel(br_rect, 18.0, 4.0, 10.0, 4.0, glass, Color(wcol_cur.r, wcol_cur.g, wcol_cur.b, 0.55 if mech_on else 0.42))
		draw_rect(Rect2(vp.x - 23.5, br_y + 8.0, 3.5, 76.0), wcol_cur)

		# 4 Angled Vector Weapon Cards inside Dock (or Mech Hardpoints / Stage 02 Monster Skill Cards!)
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		if mech_on:
			_draw_mech_weapon_cards(br_x, br_y, font_ui, font_mono)
		elif stage_idx == 2:
			_draw_host_skill_cards(br_x, br_y, font_ui, font_mono)
		else:
			var card_w: float = 95.0
			var card_h: float = 50.0
			var card_gap: float = 6.0
			var card_x0: float = br_x + 12.0
			var card_y0: float = br_y + 34.0

			for i in range(4):
				var is_unl: bool = i < unlocked_weapons.size() and bool(unlocked_weapons[i])
				var is_cur: bool = (i == current_weapon)
				var wc: Color = _weapon_color(i)
				var cx0: float = card_x0 + float(i) * (card_w + card_gap)
				var cy0: float = card_y0 - (4.0 if is_cur else 0.0)
				var ch: float = card_h + (4.0 if is_cur else 0.0)
				var crect := Rect2(cx0, cy0, card_w, ch)

				var cfill: Color
				var cbord: Color
				if is_cur:
					cfill = Color(wc.r * 0.22, wc.g * 0.22, wc.b * 0.24, 0.92)
					cbord = Color(wc.r, wc.g, wc.b, 0.95)
				elif is_unl:
					cfill = Color(0.08, 0.11, 0.18, 0.78)
					cbord = Color(0.45, 0.56, 0.74, 0.34)
				else:
					cfill = Color(0.04, 0.05, 0.09, 0.56)
					cbord = Color(0.28, 0.32, 0.42, 0.22)

				_draw_chamfer_panel(crect, 7.0, 2.0, 7.0, 2.0, cfill, cbord)
				if is_cur:
					draw_rect(Rect2(cx0 + 7.0, cy0, card_w - 9.0, 3.0), wc)

				# Small keycap number [1..4] in top-left of card
				var kc_col: Color = wc if is_cur else (Color(0.66, 0.74, 0.86, 0.85) if is_unl else Color(0.36, 0.40, 0.48, 0.6))
				draw_string(font_mono, Vector2(cx0 + 7.0, cy0 + 15.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, 16.0, 11, kc_col)

				# Crisp Vector Weapon Silhouette Icon!
				var icon_col: Color = Color.WHITE if is_cur else (Color(0.70, 0.78, 0.88, 0.76) if is_unl else Color(0.32, 0.36, 0.44, 0.40))
				_draw_weapon_icon(i, Vector2(cx0 + card_w * 0.55, cy0 + 20.0), icon_col, wc if is_cur else icon_col)

				# Weapon short name (or LOCKED)
				var wname: String = ShiftLoc.get_weapon_short(i) if is_unl else ShiftLoc.t("hud_locked")
				var txt_col: Color = Color.WHITE if is_cur else (Color(0.80, 0.86, 0.94, 0.88) if is_unl else Color(0.42, 0.46, 0.54, 0.70))
				draw_string(font_ui, Vector2(cx0 + 2.0, cy0 + ch - 7.0), wname, HORIZONTAL_ALIGNMENT_CENTER, card_w - 4.0, 11, txt_col)

		# 5. COMPACT KEYCAP FOOTER BAR (Centered sleek pills, zero wall of text!)
		_draw_keycap_footer(vp)

		# 6. TOAST BANNER BACKING (Only when banner active)
		if banner_alpha > 0.02:
			var bw: float = minf(vp.x - 160.0, 760.0)
			var bh: float = 34.0
			var bx: float = (vp.x - bw) * 0.5
			var by: float = 148.0
			var ba: float = clampf(banner_alpha, 0.0, 1.0)
			_draw_chamfer_panel(
				Rect2(bx, by, bw, bh), 10.0, 10.0, 10.0, 10.0,
				Color(0.025, 0.038, 0.075, ba * 0.84),
				Color(banner_col.r, banner_col.g, banner_col.b, ba * 0.78)
			)
			draw_rect(Rect2(bx + 10.0, by, 44.0, 2.5), Color(banner_col.r, banner_col.g, banner_col.b, ba))
			draw_rect(Rect2(bx + bw - 54.0, by + bh - 2.5, 44.0, 2.5), Color(banner_col.r, banner_col.g, banner_col.b, ba))

	func _draw_mech_status_panel(_vp: Vector2, bl_y: float) -> void:
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		var active: bool = bool(mech_info.get("active", false))
		var armor: int = int(mech_info.get("armor", 0))
		var max_armor: int = maxi(int(mech_info.get("max_armor", 10)), 1)
		var timer: float = float(mech_info.get("timer", 0.0))
		var dur: float = maxf(float(mech_info.get("duration", 10.0)), 0.1)
		var cd: float = float(mech_info.get("cd", 0.0))
		var max_cd: float = maxf(float(mech_info.get("max_cd", 20.0)), 0.1)
		var e_cost: float = float(mech_info.get("energy_cost", 0.50))
		var a_flash: float = clampf(float(mech_info.get("armor_flash", 0.0)), 0.0, 1.0)
		var px: float = 20.0
		var pw: float = 366.0

		if active:
			var ph: float = 74.0
			var py: float = bl_y - ph - 8.0
			var bord: Color = ShiftConst.COL_RED if a_flash > 0.15 else ShiftConst.COL_AMBER
			_draw_chamfer_panel(Rect2(px, py, pw, ph), 8.0, 14.0, 4.0, 8.0, Color(0.06, 0.045, 0.025, 0.88), Color(bord.r, bord.g, bord.b, 0.82))
			draw_rect(Rect2(px, py + 8.0, 4.0, ph - 16.0), bord)

			# Header: Mech Title | Duration Countdown | 10-Bar Armor Count
			draw_string(font_ui, Vector2(px + 14.0, py + 17.0), ShiftLoc.t("hud_mech_title"), HORIZONTAL_ALIGNMENT_LEFT, 175.0, 11, ShiftConst.COL_AMBER)
			draw_string(font_mono, Vector2(px + 188.0, py + 17.0), "%.1fs" % timer, HORIZONTAL_ALIGNMENT_CENTER, 62.0, 12, Color(1.0, 0.94, 0.72))
			var arm_col: Color = ShiftConst.COL_RED if armor <= 3 else ShiftConst.COL_CYAN
			draw_string(font_mono, Vector2(px + 252.0, py + 17.0), "%s %d/%d" % [ShiftLoc.t("hud_mech_armor"), armor, max_armor], HORIZONTAL_ALIGNMENT_RIGHT, 102.0, 11, arm_col)

			# 10 Chunky Segmented Armor Blocks!
			var ax0: float = px + 14.0
			var ay0: float = py + 25.0
			var aw_tot: float = pw - 28.0
			var agap: float = 4.0
			var abw: float = (aw_tot - agap * float(max_armor - 1)) / float(max_armor)
			var abh: float = 19.0
			for i in range(max_armor):
				var bx: float = ax0 + float(i) * (abw + agap)
				var filled: bool = i < armor
				draw_rect(Rect2(bx, ay0, abw, abh), Color(0.10, 0.08, 0.06, 0.88))
				if filled:
					var bc: Color = Color(1.0, 0.36, 0.20) if a_flash > 0.15 else (ShiftConst.COL_RED if armor <= 2 else ShiftConst.COL_AMBER)
					draw_rect(Rect2(bx, ay0, abw, abh), bc)
					draw_rect(Rect2(bx, ay0, abw, 3.5), Color(1.0, 0.96, 0.80, 0.72))
				else:
					draw_rect(Rect2(bx, ay0, abw, abh), Color(0.45, 0.35, 0.25, 0.28), false, 1.0)

			# 10.0s Reactor Fuel Bar
			var fy0: float = py + 53.0
			var fh: float = 10.0
			var tr: float = clampf(timer / dur, 0.0, 1.0)
			draw_rect(Rect2(ax0, fy0, aw_tot, fh), Color(0.08, 0.06, 0.04, 0.88))
			var fc: Color = ShiftConst.COL_RED if timer < 2.5 else ShiftConst.COL_CYAN
			if tr > 0.005:
				draw_rect(Rect2(ax0, fy0, aw_tot * tr, fh), fc)
				draw_rect(Rect2(ax0, fy0, aw_tot * tr, 2.5), Color(0.92, 1.0, 1.0, 0.55))
			draw_rect(Rect2(ax0, fy0, aw_tot, fh), Color(fc.r, fc.g, fc.b, 0.42), false, 1.0)
		else:
			var ph: float = 42.0
			var py: float = bl_y - ph - 8.0
			var ready: bool = (cd <= 0.0 and focus_ratio >= e_cost)
			var pulse: float = 0.65 + 0.35 * sin(_t * 8.0)
			var accent: Color = ShiftConst.COL_AMBER if ready else (Color(0.95, 0.48, 0.16) if cd > 0.0 else Color(0.56, 0.64, 0.74))
			_draw_chamfer_panel(Rect2(px, py, pw, ph), 6.0, 12.0, 4.0, 6.0, Color(0.045, 0.04, 0.035, 0.82), Color(accent.r, accent.g, accent.b, (0.78 * pulse) if ready else 0.42))
			draw_rect(Rect2(px, py + 6.0, 3.5, ph - 12.0), accent)
			draw_string(font_ui, Vector2(px + 14.0, py + 17.0), "[F] " + ShiftLoc.t("hud_mech_title"), HORIZONTAL_ALIGNMENT_LEFT, 175.0, 11, Color.WHITE if ready else Color(0.82, 0.86, 0.92))
			var stat_s: String
			if cd > 0.0:
				stat_s = ShiftLoc.tf("hud_mech_cd", [cd])
			elif focus_ratio < e_cost:
				stat_s = ShiftLoc.t("hud_mech_need_en")
			else:
				stat_s = ShiftLoc.t("hud_mech_ready")
			draw_string(font_mono, Vector2(px + 184.0, py + 17.0), stat_s, HORIZONTAL_ALIGNMENT_RIGHT, 170.0, 11, accent)
			# Progress bar (Cooldown recharge OR ready full amber bar)
			var bx0: float = px + 14.0
			var by0: float = py + 26.0
			var bw0: float = pw - 28.0
			draw_rect(Rect2(bx0, by0, bw0, 7.0), Color(0.10, 0.09, 0.08, 0.88))
			var prog: float = (1.0 - clampf(cd / max_cd, 0.0, 1.0)) if cd > 0.0 else clampf(focus_ratio / maxf(e_cost, 0.01), 0.0, 1.0)
			if prog > 0.01:
				draw_rect(Rect2(bx0, by0, bw0 * prog, 7.0), Color(accent.r, accent.g, accent.b, 0.92 if ready else 0.65))

	func _draw_mech_weapon_cards(br_x: float, br_y: float, font_ui: Font, font_mono: Font) -> void:
		var cw: float = 196.0
		var ch: float = 52.0
		var cy0: float = br_y + 32.0
		var g_spin: float = clampf(float(mech_info.get("gatling_spin", 0.0)), 0.0, 1.0)
		var c_chg: float = clampf(float(mech_info.get("cannon_charge", 0.0)), 0.0, 1.0)
		var c_cd: float = float(mech_info.get("cannon_cd", 0.0))

		# LEFT HARDPOINT: [LMB] 6-BARREL ROTARY GATLING
		var gx0: float = br_x + 12.0
		_draw_chamfer_panel(Rect2(gx0, cy0, cw, ch), 7.0, 2.0, 7.0, 2.0, Color(0.22, 0.14, 0.04, 0.92), ShiftConst.COL_AMBER)
		draw_rect(Rect2(gx0 + 7.0, cy0, cw - 9.0, 3.0), ShiftConst.COL_AMBER)
		draw_string(font_mono, Vector2(gx0 + 8.0, cy0 + 16.0), "LMB", HORIZONTAL_ALIGNMENT_LEFT, 42.0, 10, ShiftConst.COL_AMBER)
		# Crisp 6-barrel Gatling silhouette
		var gc := Vector2(gx0 + cw * 0.56, cy0 + 18.0)
		draw_rect(Rect2(gc.x - 26.0, gc.y - 6.0, 20.0, 12.0), Color.WHITE)
		for row in [-4.0, 0.0, 4.0]:
			draw_line(Vector2(gc.x - 6.0, gc.y + row), Vector2(gc.x + 28.0, gc.y + row), ShiftConst.COL_AMBER, 2.0)
		draw_rect(Rect2(gc.x + 8.0, gc.y - 6.0, 4.0, 12.0), Color.WHITE)
		draw_string(font_ui, Vector2(gx0 + 4.0, cy0 + 38.0), ShiftLoc.t("mech_wp_gatling"), HORIZONTAL_ALIGNMENT_CENTER, cw - 8.0, 11, Color.WHITE)
		draw_rect(Rect2(gx0 + 10.0, cy0 + 43.0, cw - 20.0, 4.5), Color(0.08, 0.06, 0.04, 0.85))
		draw_rect(Rect2(gx0 + 10.0, cy0 + 43.0, (cw - 20.0) * maxf(g_spin, 0.08), 4.5), ShiftConst.COL_AMBER)

		# RIGHT HARDPOINT: [RMB HOLD] CHARGED MEGA-AOE PLASMA CANNON
		var cx0: float = gx0 + cw + 8.0
		var c_ready: bool = c_chg >= 0.80
		var c_col: Color = ShiftConst.COL_AMBER if c_ready else ShiftConst.COL_CYAN
		_draw_chamfer_panel(Rect2(cx0, cy0, cw, ch), 7.0, 2.0, 7.0, 2.0, Color(0.04, 0.16, 0.22, 0.92), c_col)
		draw_rect(Rect2(cx0 + 7.0, cy0, cw - 9.0, 3.0), c_col)
		draw_string(font_mono, Vector2(cx0 + 8.0, cy0 + 16.0), "RMB", HORIZONTAL_ALIGNMENT_LEFT, 42.0, 10, c_col)
		# Crisp Twin-Rail AOE Plasma Cannon silhouette
		var cc := Vector2(cx0 + cw * 0.56, cy0 + 18.0)
		draw_rect(Rect2(cc.x - 24.0, cc.y - 6.0, 20.0, 12.0), Color.WHITE)
		draw_rect(Rect2(cc.x - 4.0, cc.y - 7.0, 26.0, 4.0), c_col)
		draw_rect(Rect2(cc.x - 4.0, cc.y + 3.0, 26.0, 4.0), c_col)
		draw_circle(Vector2(cc.x + 18.0, cc.y), 4.2 + c_chg * 3.0, Color.WHITE if c_ready else ShiftConst.COL_AMBER)
		draw_string(font_ui, Vector2(cx0 + 4.0, cy0 + 38.0), ShiftLoc.t("mech_wp_cannon"), HORIZONTAL_ALIGNMENT_CENTER, cw - 8.0, 11, Color.WHITE)
		draw_rect(Rect2(cx0 + 10.0, cy0 + 43.0, cw - 20.0, 4.5), Color(0.04, 0.08, 0.12, 0.85))
		var bar_r: float = c_chg if c_chg > 0.01 else (clampf(1.0 - c_cd / 0.85, 0.0, 1.0) if c_cd > 0.0 else 1.0)
		draw_rect(Rect2(cx0 + 10.0, cy0 + 43.0, (cw - 20.0) * bar_r, 4.5), c_col if c_cd <= 0.0 else Color(0.45, 0.55, 0.65, 0.7))

	func _draw_host_skill_cards(br_x: float, br_y: float, font_ui: Font, font_mono: Font) -> void:
		var poss: bool = bool(shift_info.get("possessing", false))
		var cy0: float = br_y + 32.0
		if not poss:
			var cage_r := Rect2(br_x + 12.0, cy0, 400.0, 52.0)
			_draw_chamfer_panel(cage_r, 7.0, 2.0, 7.0, 2.0, Color(0.14, 0.08, 0.04, 0.88), ShiftConst.COL_AMBER)
			draw_rect(Rect2(cage_r.position.x + 7.0, cy0, 391.0, 3.0), ShiftConst.COL_AMBER)
			draw_string(font_ui, Vector2(cage_r.position.x + 8.0, cy0 + 31.0), ShiftLoc.t("host_card_cage"), HORIZONTAL_ALIGNMENT_CENTER, 384.0, 12, Color(1.0, 0.94, 0.72))
			return

		var arch: int = int(shift_info.get("host_archetype", 0))
		var alt_cd: float = float(shift_info.get("host_alt_cd", 0.0))
		var alt_max: float = maxf(float(shift_info.get("host_alt_max_cd", 1.35)), 0.1)
		var ready_r: float = clampf(1.0 - (alt_cd / alt_max), 0.0, 1.0)
		var cw1: float = 142.0
		var cw2: float = 148.0
		var cw3: float = 98.0
		var ch: float = 52.0

		# Card 1: [LMB] Primary Monster Attack
		var x1: float = br_x + 12.0
		var c1: Color = ShiftConst.COL_AMBER if arch == 0 else (Color(1.0, 0.28, 0.34) if arch == 1 else (Color(0.24, 0.96, 1.0) if arch == 2 else ShiftConst.COL_MAGENTA))
		_draw_chamfer_panel(Rect2(x1, cy0, cw1, ch), 7.0, 2.0, 7.0, 2.0, Color(c1.r * 0.20, c1.g * 0.18, c1.b * 0.20, 0.92), c1)
		draw_rect(Rect2(x1 + 7.0, cy0, cw1 - 9.0, 3.0), c1)
		draw_string(font_mono, Vector2(x1 + 8.0, cy0 + 16.0), "LMB", HORIZONTAL_ALIGNMENT_LEFT, 40.0, 10, c1)
		draw_string(font_ui, Vector2(x1 + 4.0, cy0 + 36.0), ShiftLoc.get_host_lmb(arch), HORIZONTAL_ALIGNMENT_CENTER, cw1 - 8.0, 11, Color.WHITE)

		# Card 2: [RMB / E] Creative Monster Signature Skill + Live CD Bar
		var x2: float = x1 + cw1 + 6.0
		var c2: Color = Color(0.18, 0.98, 0.86) if alt_cd <= 0.0 else ShiftConst.COL_AMBER
		_draw_chamfer_panel(Rect2(x2, cy0, cw2, ch), 7.0, 2.0, 7.0, 2.0, Color(0.04, 0.14, 0.18, 0.92), c2)
		draw_rect(Rect2(x2 + 7.0, cy0, cw2 - 9.0, 3.0), c2)
		draw_string(font_mono, Vector2(x2 + 8.0, cy0 + 16.0), "RMB / E", HORIZONTAL_ALIGNMENT_LEFT, 68.0, 10, c2)
		draw_string(font_ui, Vector2(x2 + 4.0, cy0 + 34.0), ShiftLoc.get_host_rmb(arch), HORIZONTAL_ALIGNMENT_CENTER, cw2 - 8.0, 11, Color.WHITE)
		draw_rect(Rect2(x2 + 10.0, cy0 + 42.0, cw2 - 20.0, 5.0), Color(0.04, 0.06, 0.10, 0.88))
		draw_rect(Rect2(x2 + 10.0, cy0 + 42.0, (cw2 - 20.0) * ready_r, 5.0), c2)

		# Card 3: [Q] Hold Bullet-Time Scan while >=2 enemies remain; unlocks FINAL OVERLOAD on last host!
		var is_final: bool = bool(shift_info.get("final_host", false))
		var x3: float = x2 + cw2 + 6.0
		if is_final:
			var c3 := Color(1.0, 0.24, 0.34)
			var pulse_f: float = 0.65 + 0.35 * sin(_t * 14.0)
			_draw_chamfer_panel(Rect2(x3, cy0, cw3, ch), 7.0, 2.0, 7.0, 2.0, Color(0.28, 0.04, 0.08, 0.94), Color(c3.r, c3.g, c3.b, pulse_f))
			draw_rect(Rect2(x3 + 7.0, cy0, cw3 - 9.0, 3.0), ShiftConst.COL_AMBER)
			draw_string(font_mono, Vector2(x3 + 8.0, cy0 + 16.0), "Q", HORIZONTAL_ALIGNMENT_LEFT, 24.0, 10, ShiftConst.COL_AMBER)
			draw_string(font_ui, Vector2(x3 + 4.0, cy0 + 36.0), ShiftLoc.t("host_card_q"), HORIZONTAL_ALIGNMENT_CENTER, cw3 - 8.0, 11, Color.WHITE)
		else:
			var c3_s := ShiftConst.COL_MAGENTA
			_draw_chamfer_panel(Rect2(x3, cy0, cw3, ch), 7.0, 2.0, 7.0, 2.0, Color(0.12, 0.04, 0.16, 0.90), c3_s)
			draw_rect(Rect2(x3 + 7.0, cy0, cw3 - 9.0, 3.0), c3_s)
			draw_string(font_mono, Vector2(x3 + 8.0, cy0 + 16.0), "HOLD Q", HORIZONTAL_ALIGNMENT_LEFT, 56.0, 10, c3_s)
			draw_string(font_ui, Vector2(x3 + 4.0, cy0 + 36.0), ShiftLoc.t("host_card_q_slowmo"), HORIZONTAL_ALIGNMENT_CENTER, cw3 - 8.0, 11, Color(0.92, 0.88, 1.0))

	func _draw_boss_bar(vp: Vector2) -> void:
		var font_disp: Font = ShiftConst.get_display_font()
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		var bw: float = clampf(vp.x - 760.0, 380.0, 500.0)
		var bh: float = 76.0
		var bx: float = (vp.x - bw) * 0.5
		if bx < 438.0:
			bx = 438.0
		var by: float = 16.0
		var ph_col: Color = ShiftConst.COL_AMBER if boss_phase == 1 else (Color(1.0, 0.45, 0.14) if boss_phase == 2 else Color(1.0, 0.14, 0.34))
		_draw_chamfer_panel(
			Rect2(bx, by, bw, bh), 12.0, 12.0, 12.0, 12.0,
			Color(0.042, 0.024, 0.036, 0.88),
			Color(ph_col.r, ph_col.g, ph_col.b, 0.82)
		)
		draw_rect(Rect2(bx + 12.0, by, bw - 24.0, 2.5), ph_col)
		# Title & HP numbers
		draw_string(font_disp, Vector2(bx + 16.0, by + 18.0), ShiftLoc.t("boss_name"), HORIZONTAL_ALIGNMENT_LEFT, bw - 102.0, 12, Color(1.0, 0.96, 0.88))
		draw_string(font_mono, Vector2(bx + bw - 92.0, by + 18.0), "%d / %d" % [boss_hp, boss_max_hp], HORIZONTAL_ALIGNMENT_RIGHT, 78.0, 11, ph_col)
		# Main Health Bar + Smooth Trailing Damage Drain + Phase Threshold Ticks (66% & 33%)
		var bar_x: float = bx + 16.0
		var bar_y: float = by + 24.0
		var bar_w: float = bw - 32.0
		var bar_h: float = 11.0
		var hp_r: float = clampf(float(boss_hp) / float(boss_max_hp), 0.0, 1.0)
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.08, 0.04, 0.06, 0.92))
		if boss_trail > hp_r:
			draw_rect(Rect2(bar_x, bar_y, bar_w * boss_trail, bar_h), Color(1.0, 0.94, 0.72, 0.82))
		if hp_r > 0.001:
			draw_rect(Rect2(bar_x, bar_y, bar_w * hp_r, bar_h), ph_col)
			draw_rect(Rect2(bar_x, bar_y, bar_w * hp_r, 3.0), Color(1.0, 0.96, 0.84, 0.62))
		for mark in [0.33, 0.66]:
			var mx: float = bar_x + bar_w * float(mark)
			draw_line(Vector2(mx, bar_y - 2.0), Vector2(mx, bar_y + bar_h + 2.0), Color(0.02, 0.02, 0.03, 0.95), 2.0)
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(ph_col.r, ph_col.g, ph_col.b, 0.45), false, 1.0)
		# Phase subtitle
		var ph_key: String = "boss_phase_%d" % clampi(boss_phase, 1, 3)
		draw_string(font_mono, Vector2(bx + 16.0, by + 48.0), ShiftLoc.t(ph_key), HORIZONTAL_ALIGNMENT_CENTER, bw - 32.0, 10, Color(0.80, 0.94, 0.90, 0.90))

		# Stage 04 Sovereign Hijack (2.0s Active / 5.0s Cooldown) & Cataclysm Warning Strip!
		var py0: float = by + 53.0
		var ph_chip: float = 17.0
		var cata_on: bool = bool(shift_info.get("cataclysm_active", false))
		var hj_on: bool = bool(shift_info.get("hijacking_boss", false))
		var hj_timer: float = float(shift_info.get("hijack_timer", 0.0))
		var hj_max: float = maxf(float(shift_info.get("hijack_max", 2.0)), 0.1)
		var hj_cd: float = float(shift_info.get("hijack_cd", 0.0))
		var hj_max_cd: float = maxf(float(shift_info.get("hijack_max_cd", 5.0)), 0.1)
		var strip_rect := Rect2(bar_x, py0, bar_w, ph_chip)
		var strip_col: Color
		var strip_bg: Color
		var strip_txt: String
		if hj_on:
			var r_act: float = clampf(hj_timer / hj_max, 0.0, 1.0)
			strip_col = ShiftConst.COL_RED if hj_timer <= 0.65 else Color(0.14, 1.0, 0.64)
			strip_bg = Color(0.05, 0.12, 0.08, 0.92)
			draw_rect(strip_rect, strip_bg)
			draw_rect(Rect2(bar_x, py0, bar_w * r_act, ph_chip), Color(strip_col.r, strip_col.g, strip_col.b, 0.38))
			strip_txt = ShiftLoc.tf("hud_boss_bar_active", [hj_timer])
		elif hj_cd > 0.0:
			var r_cd: float = clampf(1.0 - (hj_cd / hj_max_cd), 0.0, 1.0)
			strip_col = Color(0.95, 0.52, 0.18)
			strip_bg = Color(0.08, 0.05, 0.04, 0.90)
			draw_rect(strip_rect, strip_bg)
			draw_rect(Rect2(bar_x, py0, bar_w * r_cd, ph_chip), Color(0.95, 0.52, 0.18, 0.28))
			strip_txt = ShiftLoc.tf("hud_boss_bar_cd", [hj_cd])
		elif cata_on:
			strip_col = Color(1.0, 0.18, 0.30)
			strip_bg = Color(0.36, 0.05, 0.10, 0.94)
			draw_rect(strip_rect, strip_bg)
			strip_txt = ShiftLoc.t("hud_boss_bar_cataclysm")
		else:
			strip_col = ShiftConst.COL_AMBER
			strip_bg = Color(0.08, 0.06, 0.04, 0.84)
			draw_rect(strip_rect, strip_bg)
			strip_txt = ShiftLoc.t("hud_boss_bar_hijack")
		draw_rect(strip_rect, strip_col, false, 1.5 if (cata_on or hj_on) else 1.0)
		draw_string(font_ui, Vector2(bar_x + 6.0, py0 + 12.5), strip_txt, HORIZONTAL_ALIGNMENT_CENTER, bar_w - 12.0, 10, Color.WHITE if (cata_on or hj_on) else (Color(1.0, 0.78, 0.56) if hj_cd > 0.0 else Color(0.96, 0.88, 0.66)))

	func _draw_weapon_icon(wid: int, c: Vector2, main_col: Color, accent_col: Color) -> void:
		if wid == 0:
			# Katana: sleek diagonal blade + tsuba guard + hilt
			draw_line(c + Vector2(-22.0, 7.0), c + Vector2(20.0, -7.0), accent_col, 2.6, true)
			draw_line(c + Vector2(-13.0, 4.0), c + Vector2(20.0, -7.0), main_col, 1.4, true)
			draw_line(c + Vector2(-12.0, 0.0), c + Vector2(-9.0, 9.0), main_col, 2.4, true)
		elif wid == 1:
			# Rail Pistol: crisp slide + rail glow + angled grip
			draw_rect(Rect2(c.x - 14.0, c.y - 6.0, 28.0, 7.5), main_col)
			draw_rect(Rect2(c.x - 8.0, c.y - 4.0, 20.0, 2.2), accent_col)
			var grip := PackedVector2Array([
				Vector2(c.x - 13.0, c.y + 1.0), Vector2(c.x - 5.0, c.y + 1.0),
				Vector2(c.x - 8.0, c.y + 11.0), Vector2(c.x - 16.0, c.y + 11.0)
			])
			draw_colored_polygon(grip, main_col)
		elif wid == 2:
			# Vector SMG: compact body + angled extended mag + muzzle + rear stock
			draw_rect(Rect2(c.x - 18.0, c.y - 5.0, 32.0, 8.0), main_col)
			draw_rect(Rect2(c.x + 14.0, c.y - 3.5, 7.0, 3.2), accent_col)
			var mag := PackedVector2Array([
				Vector2(c.x + 1.0, c.y + 3.0), Vector2(c.x + 6.0, c.y + 3.0),
				Vector2(c.x + 9.0, c.y + 12.0), Vector2(c.x + 4.0, c.y + 12.0)
			])
			draw_colored_polygon(mag, accent_col)
			draw_rect(Rect2(c.x - 14.0, c.y + 3.0, 6.0, 8.0), main_col)
		else:
			# Valkyrie Sniper: long rail barrel + elevated tactical scope + bipod stock
			draw_rect(Rect2(c.x - 23.0, c.y - 2.0, 44.0, 5.2), main_col)
			draw_rect(Rect2(c.x + 10.0, c.y - 1.5, 14.0, 2.4), accent_col)
			draw_rect(Rect2(c.x - 9.0, c.y - 8.5, 18.0, 4.2), accent_col)
			draw_line(Vector2(c.x - 5.0, c.y - 4.0), Vector2(c.x - 5.0, c.y - 2.0), main_col, 2.0)
			draw_line(Vector2(c.x + 4.0, c.y - 4.0), Vector2(c.x + 4.0, c.y - 2.0), main_col, 2.0)
			draw_rect(Rect2(c.x - 23.0, c.y + 2.0, 9.0, 6.5), main_col)

	func _draw_keycap_footer(vp: Vector2) -> void:
		var font_ui: Font = ShiftConst.get_ui_font()
		var font_mono: Font = ShiftConst.get_mono_font()
		var has_mech: bool = bool(mech_info.get("unlocked", false)) and stage_idx == 4
		var is_poss: bool = (stage_idx == 2) and bool(shift_info.get("possessing", false))
		var is_final_h: bool = (stage_idx == 2) and bool(shift_info.get("final_host", false))
		var cache_key: String = "%s_%d_%d_%d_%d_%d" % [ShiftLoc.lang, stage_idx, 1 if is_fp else 0, 1 if has_mech else 0, 1 if is_poss else 0, 1 if is_final_h else 0]
		if cache_key != _footer_cache_key:
			_footer_cache_key = cache_key
			var shift_key: String = "key_shift_s%d" % clampi(stage_idx, 1, 4)
			var q_label: String = ShiftLoc.t("key_q_overload") if is_final_h else (ShiftLoc.t("key_q_fp") if is_fp else ShiftLoc.t("key_q_td"))
			_footer_items = [
				["WASD", ShiftLoc.t("key_move")],
				["SPACE", ShiftLoc.t("key_jump")],
			]
			if stage_idx != 2:
				_footer_items.append(["1-4", ShiftLoc.t("key_weapons")])
			_footer_items.append(["SHIFT", ShiftLoc.t(shift_key)])
			_footer_items.append(["Q", q_label])
			if has_mech:
				_footer_items.append(["F", ShiftLoc.t("key_mech")])
			_footer_items.append(["R", ShiftLoc.t("key_rewind")])
			_footer_items.append(["ESC", ShiftLoc.t("key_menu")])
			_footer_total_w = 0.0
			_footer_seg_widths.clear()
			_footer_k_widths.clear()
			for it in _footer_items:
				var ks: String = String(it[0])
				var ls: String = String(it[1])
				var kw: float = maxf(font_mono.get_string_size(ks, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 12.0, 24.0)
				var lw: float = font_ui.get_string_size(ls, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 6.0
				_footer_k_widths.append(kw)
				_footer_seg_widths.append(kw + lw + 14.0)
				_footer_total_w += kw + lw + 14.0
			_footer_total_w -= 10.0

		var items: Array = _footer_items
		var k_widths: Array[float] = _footer_k_widths
		var seg_widths: Array[float] = _footer_seg_widths
		var total_w: float = _footer_total_w

		var bar_w: float = total_w + 26.0
		var bar_h: float = 24.0
		var bx0: float = (vp.x - bar_w) * 0.5
		var by0: float = vp.y - 31.0
		_draw_chamfer_panel(
			Rect2(bx0, by0, bar_w, bar_h), 6.0, 6.0, 6.0, 6.0,
			Color(0.025, 0.036, 0.072, 0.72),
			Color(0.36, 0.52, 0.72, 0.24)
		)
		var cur_x: float = bx0 + 13.0
		for idx in range(items.size()):
			var ks: String = String(items[idx][0])
			var ls: String = String(items[idx][1])
			var kw: float = k_widths[idx]
			var krect := Rect2(cur_x, by0 + 4.0, kw, 16.0)
			draw_rect(krect, Color(0.10, 0.16, 0.26, 0.90))
			draw_rect(krect, Color(0.28, 0.84, 1.0, 0.52), false, 1.0)
			draw_string(font_mono, Vector2(krect.position.x, krect.position.y + 12.0), ks, HORIZONTAL_ALIGNMENT_CENTER, kw, 10, Color(0.86, 0.98, 1.0, 0.95))
			draw_string(font_ui, Vector2(cur_x + kw + 5.0, by0 + 16.0), ls, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.76, 0.84, 0.94, 0.88))
			cur_x += seg_widths[idx]

# =========================================================================
# 3. MAIN HUD CONTROLLER & INTERACTIVE CYBER-GLASS MODALS
# =========================================================================

var _root: Control
var _hud_group: Control
var _chrome: HudChromeLayer
var _drawer: ReticleDrawer

# Top-Left Telemetry Nodes
var _sector_num_lbl: Label
var _stage_title_lbl: Label
var _stage_keys_lbl: Label
var _mode_lbl: Label
var _phase_lbl: Label
var _hostiles_cap_lbl: Label
var _hostiles_val_lbl: Label
var _shards_cap_lbl: Label
var _shards_val_lbl: Label
var _time_cap_lbl: Label
var _time_val_lbl: Label

# Top-Right Score & Style Nodes
var _score_cap_lbl: Label
var _score_val_lbl: Label
var _combo_lbl: Label
var _style_rank_lbl: Label
var _style_feed_lbl: Label
var _style_feed_timer: float = 0.0

# Center & Meter Labels
var _parkour_badge: Label
var _scope_hint_lbl: Label
var _rewind_stamp: Label
var _banner_lbl: Label
var _banner_timer: float = 0.0
var _banner_max_dur: float = 2.0

var _focus_title_lbl: Label
var _focus_hint_lbl: Label
var _rewind_title_lbl: Label
var _rewind_hint_lbl: Label
var _weapon_name_lbl: Label
var _weapon_perk_lbl: Label

# Cached HUD State (for instant live locale switching!)
var _stage_idx: int = 1
var _has_phase: bool = false
var _is_fp: bool = false
var _cur_weapon: int = 1
var _unlocked_weapons: Array = [true, true, true, true]
var _last_hostiles: int = 0
var _last_shards_got: int = 0
var _last_shards_total: int = 2
var _last_combo: int = 0
var _last_focus: float = 1.0
var _last_elapsed: float = 0.0
var _last_score: int = 0
var _last_usec: int = 0

# Interactive Modal Backdrop + 4 Polished Cards (Start Setup, Pause/Settings, Victory, Death)
var _modal_backdrop: ColorRect
var _start_card: PanelContainer
var _pause_card: PanelContainer
var _victory_card: PanelContainer
var _death_card: PanelContainer
var _active_modal: String = "" # "", "start", "pause", "victory", "death"
var _return_modal: String = "" # If user opened Settings from Victory/Death

# Startup Pre-Launch Setup Widgets
var _s_title_lbl: Label
var _s_sub_lbl: Label
var _s_lang_hdr: Label
var _start_lang_btns: Dictionary = {}
var _s_qual_hdr: Label
var _start_qual_btns: Dictionary = {}
var _s_qual_desc_lbl: Label
var _s_start_btn: Button
var _s_hint_lbl: Label

# Pause / Settings Interactive Widgets
var _p_title_lbl: Label
var _p_sub_lbl: Label
var _p_resume_btn: Button
var _p_restart_btn: Button
var _p_settings_hdr: Label
var _p_lang_hdr: Label
var _lang_btns: Dictionary = {}
var _p_qual_hdr: Label
var _qual_btns: Dictionary = {}
var _p_bgm_hdr: Label
var _p_bgm_btn: Button
var _p_sens_hdr: Label
var _p_sens_slider: HSlider
var _p_sens_val_lbl: Label
var _p_stages_hdr: Label
var _stage_btns: Array[Button] = []
var _p_ctrl_hdr: Label
var _p_ctrl_l: Label
var _p_ctrl_r: Label

# Victory Widgets
var _v_title_lbl: Label
var _v_grade_cap: Label
var _v_grade_val: Label
var _v_stat_caps: Array[Label] = []
var _v_stat_vals: Array[Label] = []
var _v_next_btn: Button
var _v_retry_btn: Button
var _v_settings_btn: Button
var _v_cached: Dictionary = {}

# Death Widgets
var _d_title_lbl: Label
var _d_sub_lbl: Label
var _d_hint_lbl: Label
var _d_retry_btn: Button
var _d_settings_btn: Button
var _d_cached: Dictionary = {}

func _ready() -> void:
	layer = 10
	_last_usec = Time.get_ticks_usec()

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_hud_group = Control.new()
	_hud_group.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud_group)

	# Layer 1: Vector Reticle, Sniper Optic & Bullet-Time Neural Scanner (behind HUD chrome)
	_drawer = ReticleDrawer.new()
	_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_group.add_child(_drawer)

	# Layer 2: Vector Cyber-Glass HUD Panels, Segmented Bars & Weapon Cards
	_chrome = HudChromeLayer.new()
	_chrome.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_group.add_child(_chrome)

	_build_hud_labels()
	_build_modals()
	refresh_locale()

func _make_lbl(text: String, size: int, color: Color, kind: String = "ui", align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.horizontal_alignment = align
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.set_meta("font_kind", kind)
	_apply_font_to_label(lb, kind, size)
	lb.add_theme_color_override("font_color", color)
	lb.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	lb.add_theme_constant_override("shadow_offset_x", 1)
	lb.add_theme_constant_override("shadow_offset_y", 1)
	lb.add_theme_constant_override("shadow_outline_size", 2)
	return lb

func _apply_font_to_label(lb: Control, kind: String, size: int = -1) -> void:
	var f: Font
	if kind == "display":
		f = ShiftConst.get_display_font()
	elif kind == "mono":
		f = ShiftConst.get_mono_font()
	else:
		f = ShiftConst.get_ui_font()
	lb.add_theme_font_override("font", f)
	if size > 0:
		lb.add_theme_font_size_override("font_size", size)

func _make_stylebox(bg: Color, border: Color, border_w: int = 1, radius: int = 4, pad_h: int = 14, pad_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

func _style_btn(btn: Button, accent: Color, active: bool = false, font_size: int = 13) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.set_meta("font_kind", "display")
	_apply_font_to_label(btn, "display", font_size)
	if active:
		btn.add_theme_stylebox_override("normal", _make_stylebox(Color(accent.r, accent.g, accent.b, 0.92), Color.WHITE, 1, 3, 14, 7))
		btn.add_theme_stylebox_override("hover", _make_stylebox(Color(minf(accent.r + 0.12, 1.0), minf(accent.g + 0.12, 1.0), minf(accent.b + 0.12, 1.0), 1.0), Color.WHITE, 1, 3, 14, 7))
		btn.add_theme_stylebox_override("pressed", _make_stylebox(accent, Color.WHITE, 1, 3, 14, 7))
		btn.add_theme_color_override("font_color", Color(0.03, 0.04, 0.08))
		btn.add_theme_color_override("font_hover_color", Color(0.02, 0.03, 0.06))
		btn.add_theme_color_override("font_pressed_color", Color(0.02, 0.03, 0.06))
	else:
		btn.add_theme_stylebox_override("normal", _make_stylebox(Color(0.07, 0.09, 0.16, 0.90), Color(accent.r, accent.g, accent.b, 0.45), 1, 3, 14, 7))
		btn.add_theme_stylebox_override("hover", _make_stylebox(Color(accent.r * 0.24, accent.g * 0.24, accent.b * 0.28, 0.95), Color(accent.r, accent.g, accent.b, 0.95), 1, 3, 14, 7))
		btn.add_theme_stylebox_override("pressed", _make_stylebox(Color(accent.r * 0.36, accent.g * 0.36, accent.b * 0.40, 1.0), Color.WHITE, 1, 3, 14, 7))
		btn.add_theme_color_override("font_color", Color(0.90, 0.94, 0.99))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_pressed_color", Color.WHITE)

func _build_hud_labels() -> void:
	# --- TOP-LEFT MISSION MODULE LABELS ---
	_sector_num_lbl = _make_lbl("01", 12, ShiftConst.COL_AMBER, "mono", HORIZONTAL_ALIGNMENT_CENTER)
	_sector_num_lbl.position = Vector2(32.0, 21.0)
	_sector_num_lbl.size = Vector2(30.0, 18.0)
	_hud_group.add_child(_sector_num_lbl)

	_stage_title_lbl = _make_lbl("NEON SKYLINE", 15, Color(0.96, 0.98, 1.0), "display")
	_stage_title_lbl.position = Vector2(69.0, 19.0)
	_stage_title_lbl.size = Vector2(246.0, 22.0)
	_hud_group.add_child(_stage_title_lbl)

	_stage_keys_lbl = _make_lbl("[F5–F8]", 11, Color(0.56, 0.66, 0.80), "mono", HORIZONTAL_ALIGNMENT_RIGHT)
	_stage_keys_lbl.position = Vector2(344.0, 22.0)
	_stage_keys_lbl.size = Vector2(72.0, 18.0)
	_hud_group.add_child(_stage_keys_lbl)

	_mode_lbl = _make_lbl("TOP-DOWN // TACTICAL", 14, ShiftConst.COL_CYAN, "display")
	_mode_lbl.position = Vector2(32.0, 48.0)
	_mode_lbl.size = Vector2(384.0, 20.0)
	_hud_group.add_child(_mode_lbl)

	_phase_lbl = _make_lbl("", 11, Color(0.76, 0.86, 0.96, 0.92), "ui")
	_phase_lbl.position = Vector2(32.0, 67.0)
	_phase_lbl.size = Vector2(386.0, 18.0)
	_hud_group.add_child(_phase_lbl)

	# Telemetry Trio (Hostiles | Shards | Time)
	_hostiles_cap_lbl = _make_lbl("HOSTILES", 10, Color(0.56, 0.66, 0.80), "display")
	_hostiles_cap_lbl.position = Vector2(32.0, 90.0)
	_hostiles_cap_lbl.size = Vector2(114.0, 14.0)
	_hud_group.add_child(_hostiles_cap_lbl)

	_hostiles_val_lbl = _make_lbl("15", 22, Color.WHITE, "mono")
	_hostiles_val_lbl.position = Vector2(32.0, 103.0)
	_hostiles_val_lbl.size = Vector2(116.0, 28.0)
	_hud_group.add_child(_hostiles_val_lbl)

	_shards_cap_lbl = _make_lbl("SHARDS", 10, Color(0.56, 0.66, 0.80), "display")
	_shards_cap_lbl.position = Vector2(166.0, 90.0)
	_shards_cap_lbl.size = Vector2(96.0, 14.0)
	_hud_group.add_child(_shards_cap_lbl)

	_shards_val_lbl = _make_lbl("0 / 2", 20, ShiftConst.COL_GREEN, "mono")
	_shards_val_lbl.position = Vector2(166.0, 105.0)
	_shards_val_lbl.size = Vector2(96.0, 26.0)
	_hud_group.add_child(_shards_val_lbl)

	_time_cap_lbl = _make_lbl("TIME", 10, Color(0.56, 0.66, 0.80), "display")
	_time_cap_lbl.position = Vector2(284.0, 90.0)
	_time_cap_lbl.size = Vector2(124.0, 14.0)
	_hud_group.add_child(_time_cap_lbl)

	_time_val_lbl = _make_lbl("00.00s", 20, Color(0.88, 0.93, 1.0), "mono")
	_time_val_lbl.position = Vector2(284.0, 105.0)
	_time_val_lbl.size = Vector2(128.0, 26.0)
	_hud_group.add_child(_time_val_lbl)

	# --- TOP-RIGHT SCORE & STYLE MODULE ---
	_score_cap_lbl = _make_lbl("SCORE", 10, Color(0.88, 0.76, 0.44), "display", HORIZONTAL_ALIGNMENT_RIGHT)
	_score_cap_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_score_cap_lbl.offset_left = -242.0
	_score_cap_lbl.offset_right = -34.0
	_score_cap_lbl.offset_top = 20.0
	_score_cap_lbl.offset_bottom = 35.0
	_hud_group.add_child(_score_cap_lbl)

	_score_val_lbl = _make_lbl("000000", 26, Color(1.0, 0.86, 0.34), "mono", HORIZONTAL_ALIGNMENT_RIGHT)
	_score_val_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_score_val_lbl.offset_left = -246.0
	_score_val_lbl.offset_right = -34.0
	_score_val_lbl.offset_top = 34.0
	_score_val_lbl.offset_bottom = 68.0
	_hud_group.add_child(_score_val_lbl)

	var style_box := VBoxContainer.new()
	style_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	style_box.offset_left = -360.0
	style_box.offset_right = -24.0
	style_box.offset_top = 82.0
	style_box.offset_bottom = 210.0
	style_box.add_theme_constant_override("separation", 2)
	style_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_group.add_child(style_box)

	_combo_lbl = _make_lbl("", 28, ShiftConst.COL_MAGENTA, "display", HORIZONTAL_ALIGNMENT_RIGHT)
	style_box.add_child(_combo_lbl)

	_style_rank_lbl = _make_lbl("", 22, ShiftConst.COL_AMBER, "display", HORIZONTAL_ALIGNMENT_RIGHT)
	style_box.add_child(_style_rank_lbl)

	_style_feed_lbl = _make_lbl("", 13, ShiftConst.COL_CYAN, "mono", HORIZONTAL_ALIGNMENT_RIGHT)
	style_box.add_child(_style_feed_lbl)

	# --- CENTER BADGES, SCOPE OPTIC, REWIND STAMP & TOAST BANNER ---
	_parkour_badge = _make_lbl("", 15, ShiftConst.COL_CYAN, "display", HORIZONTAL_ALIGNMENT_CENTER)
	_parkour_badge.set_anchors_preset(Control.PRESET_CENTER)
	_parkour_badge.offset_left = -280.0
	_parkour_badge.offset_right = 280.0
	_parkour_badge.offset_top = 48.0
	_parkour_badge.offset_bottom = 76.0
	_hud_group.add_child(_parkour_badge)

	_scope_hint_lbl = _make_lbl("", 13, ShiftConst.COL_AMBER, "mono", HORIZONTAL_ALIGNMENT_CENTER)
	_scope_hint_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_scope_hint_lbl.offset_left = -260.0
	_scope_hint_lbl.offset_right = 260.0
	_scope_hint_lbl.offset_top = 154.0
	_scope_hint_lbl.offset_bottom = 180.0
	_scope_hint_lbl.visible = false
	_hud_group.add_child(_scope_hint_lbl)

	_rewind_stamp = _make_lbl("", 30, ShiftConst.COL_MAGENTA, "display", HORIZONTAL_ALIGNMENT_CENTER)
	_rewind_stamp.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rewind_stamp.offset_left = -320.0
	_rewind_stamp.offset_right = 320.0
	_rewind_stamp.offset_top = 20.0
	_rewind_stamp.offset_bottom = 64.0
	_hud_group.add_child(_rewind_stamp)

	_banner_lbl = _make_lbl("", 14, ShiftConst.COL_CYAN, "display", HORIZONTAL_ALIGNMENT_CENTER)
	_banner_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_lbl.offset_left = -370.0
	_banner_lbl.offset_right = 370.0
	_banner_lbl.offset_top = 155.0
	_banner_lbl.offset_bottom = 180.0
	_hud_group.add_child(_banner_lbl)

	# --- BOTTOM-LEFT BIOMETRIC GAUGE LABELS ---
	_focus_title_lbl = _make_lbl("SHIFT ENERGY", 11, Color(0.76, 0.88, 0.98), "display")
	_focus_title_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_focus_title_lbl.offset_left = 34.0
	_focus_title_lbl.offset_right = 156.0
	_focus_title_lbl.offset_top = -126.0
	_focus_title_lbl.offset_bottom = -109.0
	_hud_group.add_child(_focus_title_lbl)

	_focus_hint_lbl = _make_lbl("[Q] EMP NOVA READY", 11, ShiftConst.COL_CYAN, "mono", HORIZONTAL_ALIGNMENT_RIGHT)
	_focus_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_focus_hint_lbl.offset_left = 140.0
	_focus_hint_lbl.offset_right = 368.0
	_focus_hint_lbl.offset_top = -126.0
	_focus_hint_lbl.offset_bottom = -109.0
	_hud_group.add_child(_focus_hint_lbl)

	_rewind_title_lbl = _make_lbl("VHS TAPE", 11, Color(0.92, 0.72, 0.86), "display")
	_rewind_title_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_rewind_title_lbl.offset_left = 44.0
	_rewind_title_lbl.offset_right = 166.0
	_rewind_title_lbl.offset_top = -86.0
	_rewind_title_lbl.offset_bottom = -69.0
	_hud_group.add_child(_rewind_title_lbl)

	_rewind_hint_lbl = _make_lbl("HOLD [R] REWIND", 11, ShiftConst.COL_MAGENTA, "mono", HORIZONTAL_ALIGNMENT_RIGHT)
	_rewind_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_rewind_hint_lbl.offset_left = 170.0
	_rewind_hint_lbl.offset_right = 368.0
	_rewind_hint_lbl.offset_top = -86.0
	_rewind_hint_lbl.offset_bottom = -69.0
	_hud_group.add_child(_rewind_hint_lbl)

	# --- BOTTOM-RIGHT WEAPON DOCK HEADER LABELS ---
	_weapon_name_lbl = _make_lbl("SHIFT-9 RAIL PISTOL", 13, Color.WHITE, "display")
	_weapon_name_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapon_name_lbl.offset_left = -430.0
	_weapon_name_lbl.offset_right = -210.0
	_weapon_name_lbl.offset_top = -125.0
	_weapon_name_lbl.offset_bottom = -105.0
	_hud_group.add_child(_weapon_name_lbl)

	_weapon_perk_lbl = _make_lbl("HOLD LMB: EMP BREAKER", 10, ShiftConst.COL_CYAN, "mono", HORIZONTAL_ALIGNMENT_RIGHT)
	_weapon_perk_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapon_perk_lbl.offset_left = -265.0
	_weapon_perk_lbl.offset_right = -32.0
	_weapon_perk_lbl.offset_top = -124.0
	_weapon_perk_lbl.offset_bottom = -105.0
	_hud_group.add_child(_weapon_perk_lbl)

func _build_modals() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.color = Color(0.015, 0.022, 0.048, 0.80)
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.visible = false
	_modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_modal_backdrop)

	var center_wrap := CenterContainer.new()
	center_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_backdrop.add_child(center_wrap)

	_build_start_setup_card(center_wrap)
	_build_pause_settings_card(center_wrap)
	_build_victory_card(center_wrap)
	_build_death_card(center_wrap)

func _build_start_setup_card(parent: Control) -> void:
	_start_card = PanelContainer.new()
	_start_card.custom_minimum_size = Vector2(600.0, 0.0)
	_start_card.add_theme_stylebox_override("panel", _make_stylebox(Color(0.026, 0.036, 0.078, 0.94), ShiftConst.COL_CYAN, 2, 8, 30, 24))
	_start_card.visible = false
	parent.add_child(_start_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_start_card.add_child(vb)

	# Dual-tone Cyberpunk Top Accent Bar
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 4)
	vb.add_child(bar_row)
	var bar_c := ColorRect.new()
	bar_c.color = ShiftConst.COL_CYAN
	bar_c.custom_minimum_size = Vector2(0.0, 3.0)
	bar_c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(bar_c)
	var bar_m := ColorRect.new()
	bar_m.color = ShiftConst.COL_MAGENTA
	bar_m.custom_minimum_size = Vector2(140.0, 3.0)
	bar_row.add_child(bar_m)

	# Title Logo & Localized Subtitle
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 3)
	vb.add_child(title_box)
	_s_title_lbl = _make_lbl("ULTRA-SHIFT", 46, Color.WHITE, "display", HORIZONTAL_ALIGNMENT_CENTER)
	_s_title_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.72, 0.96, 0.65))
	_s_title_lbl.add_theme_constant_override("outline_size", 4)
	title_box.add_child(_s_title_lbl)
	_s_sub_lbl = _make_lbl("4-STAGE PERSPECTIVE-SHIFTING ACTION  //  PRE-LAUNCH SETUP", 12, ShiftConst.COL_CYAN, "mono", HORIZONTAL_ALIGNMENT_CENTER)
	title_box.add_child(_s_sub_lbl)

	# Setup Inset Panel (01 Language + 02 Graphics Quality)
	var opt_panel := PanelContainer.new()
	opt_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.018, 0.025, 0.056, 0.92), Color(0.28, 0.46, 0.68, 0.42), 1, 6, 20, 16))
	vb.add_child(opt_panel)

	var ovb := VBoxContainer.new()
	ovb.add_theme_constant_override("separation", 11)
	opt_panel.add_child(ovb)

	# 01 // Language Selection
	_s_lang_hdr = _make_lbl("01  //  LANGUAGE", 12, ShiftConst.COL_AMBER, "mono")
	ovb.add_child(_s_lang_hdr)

	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 10)
	ovb.add_child(lang_row)
	_start_lang_btns.clear()
	var langs: Array = [["en", "ENGLISH"], ["ja", "日本語"], ["zh", "中文"]]
	for ld in langs:
		var code: String = String(ld[0])
		var cap: String = String(ld[1])
		var lb_btn := Button.new()
		lb_btn.text = cap
		lb_btn.custom_minimum_size = Vector2(0.0, 42.0)
		lb_btn.focus_mode = Control.FOCUS_NONE
		lb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb_btn.pressed.connect(func(): language_changed.emit(code))
		lang_row.add_child(lb_btn)
		_start_lang_btns[code] = lb_btn

	# Subtle Separator
	var sep := ColorRect.new()
	sep.color = Color(0.28, 0.44, 0.66, 0.30)
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	ovb.add_child(sep)

	# 02 // Graphics Quality Selection
	_s_qual_hdr = _make_lbl("02  //  GRAPHICS QUALITY", 12, ShiftConst.COL_AMBER, "mono")
	ovb.add_child(_s_qual_hdr)

	var qual_row := HBoxContainer.new()
	qual_row.add_theme_constant_override("separation", 10)
	ovb.add_child(qual_row)
	_start_qual_btns.clear()
	for q_idx in range(3):
		var qb_btn := Button.new()
		qb_btn.custom_minimum_size = Vector2(0.0, 42.0)
		qb_btn.focus_mode = Control.FOCUS_NONE
		qb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_q: int = q_idx
		qb_btn.pressed.connect(func(): quality_changed.emit(cap_q))
		qual_row.add_child(qb_btn)
		_start_qual_btns[q_idx] = qb_btn

	_s_qual_desc_lbl = _make_lbl("", 12, Color(0.76, 0.88, 0.98), "ui", HORIZONTAL_ALIGNMENT_CENTER)
	_s_qual_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ovb.add_child(_s_qual_desc_lbl)

	# Primary Launch CTA Button
	_s_start_btn = Button.new()
	_s_start_btn.custom_minimum_size = Vector2(0.0, 50.0)
	_s_start_btn.focus_mode = Control.FOCUS_NONE
	_s_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_s_start_btn.pressed.connect(func(): start_game_requested.emit())
	vb.add_child(_s_start_btn)

	# Concise Footer Hint
	_s_hint_lbl = _make_lbl("", 11, Color(0.60, 0.72, 0.86), "mono", HORIZONTAL_ALIGNMENT_CENTER)
	_s_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_s_hint_lbl)

func _build_pause_settings_card(parent: Control) -> void:
	_pause_card = PanelContainer.new()
	_pause_card.custom_minimum_size = Vector2(690.0, 0.0)
	_pause_card.add_theme_stylebox_override("panel", _make_stylebox(Color(0.035, 0.048, 0.095, 0.96), ShiftConst.COL_CYAN, 2, 6, 24, 18))
	_pause_card.visible = false
	parent.add_child(_pause_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	_pause_card.add_child(vb)

	# Header Row
	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	hdr.add_child(title_col)
	_p_title_lbl = _make_lbl("SYSTEM PAUSED", 28, Color.WHITE, "display")
	title_col.add_child(_p_title_lbl)
	_p_sub_lbl = _make_lbl("TACTICAL COMMAND & SETTINGS", 11, ShiftConst.COL_CYAN, "mono")
	title_col.add_child(_p_sub_lbl)

	# Primary Action Buttons
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	vb.add_child(act_row)
	_p_resume_btn = Button.new()
	_p_resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_resume_btn.pressed.connect(func():
		if _return_modal != "":
			_show_modal(_return_modal)
			_return_modal = ""
		else:
			resume_requested.emit()
	)
	act_row.add_child(_p_resume_btn)

	_p_restart_btn = Button.new()
	_p_restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_restart_btn.pressed.connect(func(): restart_requested.emit())
	act_row.add_child(_p_restart_btn)

	# Settings Inset Panel (Language + BGM + Mouse Sensitivity)
	var set_panel := PanelContainer.new()
	set_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.022, 0.030, 0.064, 0.92), Color(0.28, 0.42, 0.62, 0.40), 1, 4, 16, 12))
	vb.add_child(set_panel)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	set_panel.add_child(svb)

	_p_settings_hdr = _make_lbl("SETTINGS", 11, ShiftConst.COL_AMBER, "mono")
	svb.add_child(_p_settings_hdr)

	# Row 1: Language Switcher (English | 日本語 | 中文)
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 8)
	svb.add_child(lang_row)
	_p_lang_hdr = _make_lbl("LANGUAGE", 13, Color(0.84, 0.90, 0.98), "display")
	_p_lang_hdr.custom_minimum_size = Vector2(210.0, 0.0)
	lang_row.add_child(_p_lang_hdr)

	var langs: Array = [["en", "ENGLISH"], ["ja", "日本語"], ["zh", "中文"]]
	for ld in langs:
		var code: String = String(ld[0])
		var cap: String = String(ld[1])
		var b := Button.new()
		b.text = cap
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): language_changed.emit(code))
		lang_row.add_child(b)
		_lang_btns[code] = b

	# Row 2: Graphics Quality Switcher (PERF | HIGH | ULTRA)
	var qual_row := HBoxContainer.new()
	qual_row.add_theme_constant_override("separation", 8)
	svb.add_child(qual_row)
	_p_qual_hdr = _make_lbl("GRAPHICS QUALITY", 13, Color(0.84, 0.90, 0.98), "display")
	_p_qual_hdr.custom_minimum_size = Vector2(210.0, 0.0)
	qual_row.add_child(_p_qual_hdr)

	for q_idx in range(3):
		var qb := Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_q: int = q_idx
		qb.pressed.connect(func(): quality_changed.emit(cap_q))
		qual_row.add_child(qb)
		_qual_btns[q_idx] = qb

	# Row 3: BGM Toggle
	var bgm_row := HBoxContainer.new()
	bgm_row.add_theme_constant_override("separation", 8)
	svb.add_child(bgm_row)
	_p_bgm_hdr = _make_lbl("SYNTHWAVE BGM", 13, Color(0.84, 0.90, 0.98), "display")
	_p_bgm_hdr.custom_minimum_size = Vector2(210.0, 0.0)
	bgm_row.add_child(_p_bgm_hdr)
	_p_bgm_btn = Button.new()
	_p_bgm_btn.custom_minimum_size = Vector2(150.0, 0.0)
	_p_bgm_btn.pressed.connect(func(): bgm_toggled.emit(not ShiftLoc.bgm_muted))
	bgm_row.add_child(_p_bgm_btn)

	# Row 3: Mouse Sensitivity Slider
	var sens_row := HBoxContainer.new()
	sens_row.add_theme_constant_override("separation", 10)
	svb.add_child(sens_row)
	_p_sens_hdr = _make_lbl("MOUSE SENSITIVITY", 13, Color(0.84, 0.90, 0.98), "display")
	_p_sens_hdr.custom_minimum_size = Vector2(210.0, 0.0)
	sens_row.add_child(_p_sens_hdr)

	_p_sens_slider = HSlider.new()
	_p_sens_slider.min_value = 0.4
	_p_sens_slider.max_value = 2.2
	_p_sens_slider.step = 0.05
	_p_sens_slider.value = ShiftLoc.mouse_sens_mult
	_p_sens_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p_sens_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_p_sens_slider.value_changed.connect(func(v: float):
		_p_sens_val_lbl.text = "%.2fx" % v
		sensitivity_changed.emit(v)
	)
	sens_row.add_child(_p_sens_slider)

	_p_sens_val_lbl = _make_lbl("%.2fx" % ShiftLoc.mouse_sens_mult, 13, ShiftConst.COL_CYAN, "mono", HORIZONTAL_ALIGNMENT_RIGHT)
	_p_sens_val_lbl.custom_minimum_size = Vector2(54.0, 0.0)
	sens_row.add_child(_p_sens_val_lbl)

	# Stage Select 2x2 Grid (Stages 01-04!)
	_p_stages_hdr = _make_lbl("STAGE SELECT", 11, ShiftConst.COL_AMBER, "mono")
	vb.add_child(_p_stages_hdr)
	var st_grid := GridContainer.new()
	st_grid.columns = 2
	st_grid.add_theme_constant_override("h_separation", 8)
	st_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(st_grid)
	_stage_btns.clear()
	for sidx in range(1, 5):
		var sb_btn := Button.new()
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_idx: int = sidx
		sb_btn.pressed.connect(func(): stage_selected.emit(cap_idx))
		st_grid.add_child(sb_btn)
		_stage_btns.append(sb_btn)

	# Compact 2-Column Combat Controls Reference
	var ctrl_panel := PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.020, 0.028, 0.058, 0.85), Color(0.24, 0.34, 0.52, 0.35), 1, 4, 14, 10))
	vb.add_child(ctrl_panel)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 6)
	ctrl_panel.add_child(cvb)
	_p_ctrl_hdr = _make_lbl("COMBAT CONTROLS", 10, Color(0.58, 0.72, 0.88), "mono")
	cvb.add_child(_p_ctrl_hdr)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 18)
	cvb.add_child(crow)
	_p_ctrl_l = _make_lbl("", 11, Color(0.84, 0.90, 0.98), "ui")
	_p_ctrl_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(_p_ctrl_l)
	_p_ctrl_r = _make_lbl("", 11, Color(0.84, 0.90, 0.98), "ui")
	_p_ctrl_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(_p_ctrl_r)

func _build_victory_card(parent: Control) -> void:
	_victory_card = PanelContainer.new()
	_victory_card.custom_minimum_size = Vector2(620.0, 0.0)
	_victory_card.add_theme_stylebox_override("panel", _make_stylebox(Color(0.032, 0.052, 0.088, 0.96), ShiftConst.COL_GREEN, 2, 6, 26, 22))
	_victory_card.visible = false
	parent.add_child(_victory_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_victory_card.add_child(vb)

	# Title + Big Grade Badge
	var top := HBoxContainer.new()
	vb.add_child(top)
	_v_title_lbl = _make_lbl("STAGE 01 CLEARED", 30, ShiftConst.COL_GREEN, "display")
	_v_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_v_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_v_title_lbl)

	var grade_box := PanelContainer.new()
	grade_box.add_theme_stylebox_override("panel", _make_stylebox(Color(0.14, 0.10, 0.02, 0.92), ShiftConst.COL_AMBER, 2, 4, 18, 6))
	top.add_child(grade_box)
	var gvb := VBoxContainer.new()
	gvb.alignment = BoxContainer.ALIGNMENT_CENTER
	grade_box.add_child(gvb)
	_v_grade_cap = _make_lbl("RANK", 10, ShiftConst.COL_AMBER, "mono", HORIZONTAL_ALIGNMENT_CENTER)
	gvb.add_child(_v_grade_cap)
	_v_grade_val = _make_lbl("S+", 34, Color.WHITE, "display", HORIZONTAL_ALIGNMENT_CENTER)
	gvb.add_child(_v_grade_val)

	# 3x2 Telemetry Grid
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	_v_stat_caps.clear()
	_v_stat_vals.clear()
	for _i in range(6):
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", _make_stylebox(Color(0.022, 0.032, 0.062, 0.90), Color(0.28, 0.44, 0.62, 0.35), 1, 4, 12, 8))
		grid.add_child(cell)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 2)
		cell.add_child(cvb)
		var cap := _make_lbl("", 10, Color(0.58, 0.70, 0.86), "mono")
		var val := _make_lbl("0", 20, Color.WHITE, "mono")
		cvb.add_child(cap)
		cvb.add_child(val)
		_v_stat_caps.append(cap)
		_v_stat_vals.append(val)

	# Action Buttons
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)
	_v_next_btn = Button.new()
	_v_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_v_next_btn.pressed.connect(func(): next_stage_requested.emit())
	brow.add_child(_v_next_btn)

	_v_retry_btn = Button.new()
	_v_retry_btn.pressed.connect(func(): restart_requested.emit())
	brow.add_child(_v_retry_btn)

	_v_settings_btn = Button.new()
	_v_settings_btn.pressed.connect(func():
		_return_modal = "victory"
		_show_modal("pause")
	)
	brow.add_child(_v_settings_btn)

func _build_death_card(parent: Control) -> void:
	_death_card = PanelContainer.new()
	_death_card.custom_minimum_size = Vector2(540.0, 0.0)
	_death_card.add_theme_stylebox_override("panel", _make_stylebox(Color(0.065, 0.020, 0.048, 0.96), ShiftConst.COL_RED, 2, 6, 28, 24))
	_death_card.visible = false
	parent.add_child(_death_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_death_card.add_child(vb)

	_d_title_lbl = _make_lbl("FLATLINED", 38, ShiftConst.COL_RED, "display", HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_d_title_lbl)

	_d_sub_lbl = _make_lbl("", 15, Color(0.95, 0.88, 0.92), "mono", HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_d_sub_lbl)

	var hint_panel := PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.14, 0.03, 0.12, 0.88), ShiftConst.COL_MAGENTA, 1, 4, 14, 10))
	vb.add_child(hint_panel)
	_d_hint_lbl = _make_lbl("", 14, Color(1.0, 0.72, 0.94), "display", HORIZONTAL_ALIGNMENT_CENTER)
	hint_panel.add_child(_d_hint_lbl)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)
	_d_retry_btn = Button.new()
	_d_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_retry_btn.pressed.connect(func(): restart_requested.emit())
	brow.add_child(_d_retry_btn)

	_d_settings_btn = Button.new()
	_d_settings_btn.pressed.connect(func():
		_return_modal = "death"
		_show_modal("pause")
	)
	brow.add_child(_d_settings_btn)

# =========================================================================
# 4. LIVE LOCALE REFRESH (INSTANT EN / JA / ZH SWITCHING!)
# =========================================================================

func refresh_locale() -> void:
	# Re-apply language-appropriate crisp fonts across every Label & Button in HUD
	_reapply_fonts_recursive(_root)

	_hostiles_cap_lbl.text = ShiftLoc.t("hud_hostiles")
	_shards_cap_lbl.text = ShiftLoc.t("hud_shards")
	_time_cap_lbl.text = ShiftLoc.t("hud_time")
	_score_cap_lbl.text = ShiftLoc.t("hud_score")
	_focus_title_lbl.text = ShiftLoc.t("hud_focus_title")
	_rewind_title_lbl.text = ShiftLoc.t("hud_rewind_title")
	_rewind_hint_lbl.text = ShiftLoc.t("hud_rewind_hint")
	_scope_hint_lbl.text = ShiftLoc.t("hud_scope_hint")

	_last_hostiles_ui = -999
	_last_combo_ui = -999
	_last_style_rank_ui = "__init__"
	_last_parkour_ui = "__init__"
	_last_rewind_ui = "__init__"
	_last_mech_active_ui = -1
	set_stage_info(_stage_idx, "", _has_phase)
	set_weapon(_cur_weapon, "")
	update_arsenal(_cur_weapon, _unlocked_weapons)
	_refresh_focus_hint(true)

	# Refresh Startup Pre-Launch Setup Modal
	if _s_sub_lbl:
		_s_sub_lbl.text = ShiftLoc.t("start_subtitle")
		_s_lang_hdr.text = ShiftLoc.t("start_lang_hdr")
		_s_qual_hdr.text = ShiftLoc.t("start_qual_hdr")
		_s_qual_desc_lbl.text = ShiftLoc.t("start_qual_desc_%d" % clampi(ShiftLoc.graphics_quality, 0, 2))
		_s_start_btn.text = ShiftLoc.t("start_btn")
		_s_hint_lbl.text = ShiftLoc.t("start_hint")
		for code in _start_lang_btns.keys():
			var slb: Button = _start_lang_btns[code] as Button
			_style_btn(slb, ShiftConst.COL_CYAN, String(code) == ShiftLoc.lang, 15)
		var sq_cols: Array[Color] = [ShiftConst.COL_GREEN, ShiftConst.COL_CYAN, ShiftConst.COL_AMBER]
		for q_idx in range(3):
			if _start_qual_btns.has(q_idx):
				var sqb: Button = _start_qual_btns[q_idx] as Button
				sqb.text = ShiftLoc.t("menu_qual_%d" % q_idx)
				_style_btn(sqb, sq_cols[q_idx], q_idx == ShiftLoc.graphics_quality, 14)
		_style_btn(_s_start_btn, ShiftConst.COL_GREEN, true, 17)

	# Refresh Pause & Settings Modal
	_p_title_lbl.text = ShiftLoc.t("menu_pause_title")
	_p_sub_lbl.text = ShiftLoc.t("menu_pause_sub")
	_p_resume_btn.text = ShiftLoc.t("menu_resume")
	_p_restart_btn.text = ShiftLoc.t("menu_restart")
	_p_settings_hdr.text = ShiftLoc.t("menu_settings_hdr")
	_p_lang_hdr.text = ShiftLoc.t("menu_lang_hdr")
	_p_qual_hdr.text = ShiftLoc.t("menu_qual_hdr")
	_p_bgm_hdr.text = ShiftLoc.t("menu_bgm_hdr")
	_p_bgm_btn.text = ShiftLoc.t("menu_bgm_off") if ShiftLoc.bgm_muted else ShiftLoc.t("menu_bgm_on")
	_p_sens_hdr.text = ShiftLoc.t("menu_sens_hdr")
	_p_sens_slider.set_value_no_signal(ShiftLoc.mouse_sens_mult)
	_p_sens_val_lbl.text = "%.2fx" % ShiftLoc.mouse_sens_mult
	_p_stages_hdr.text = ShiftLoc.t("menu_stages_hdr")
	_p_ctrl_hdr.text = ShiftLoc.t("menu_controls_hdr")
	_p_ctrl_l.text = ShiftLoc.t("menu_ctrl_left")
	_p_ctrl_r.text = ShiftLoc.t("menu_ctrl_right")

	_style_btn(_p_resume_btn, ShiftConst.COL_CYAN, true, 14)
	_style_btn(_p_restart_btn, ShiftConst.COL_MAGENTA, false, 13)
	for code in _lang_btns.keys():
		var lb_btn: Button = _lang_btns[code] as Button
		_style_btn(lb_btn, ShiftConst.COL_CYAN, String(code) == ShiftLoc.lang, 13)
	var q_cols: Array[Color] = [ShiftConst.COL_GREEN, ShiftConst.COL_CYAN, ShiftConst.COL_AMBER]
	for q_idx in range(3):
		if _qual_btns.has(q_idx):
			var qb_btn: Button = _qual_btns[q_idx] as Button
			qb_btn.text = ShiftLoc.t("menu_qual_%d" % q_idx)
			_style_btn(qb_btn, q_cols[q_idx], q_idx == ShiftLoc.graphics_quality, 12)
	_style_btn(_p_bgm_btn, ShiftConst.COL_RED if ShiftLoc.bgm_muted else ShiftConst.COL_GREEN, not ShiftLoc.bgm_muted, 12)

	var st_keys: Array[String] = ["menu_stage1_btn", "menu_stage2_btn", "menu_stage3_btn", "menu_stage4_btn"]
	var st_cols: Array[Color] = [ShiftConst.COL_MAGENTA, ShiftConst.COL_CYAN, ShiftConst.COL_AMBER, Color(0.14, 1.0, 0.64)]
	for i in range(mini(_stage_btns.size(), 4)):
		_stage_btns[i].text = ShiftLoc.t(st_keys[i])
		_style_btn(_stage_btns[i], st_cols[i], (i + 1) == _stage_idx, 12)

	# Refresh Victory & Death Modals if populated
	if not _v_cached.is_empty():
		_populate_victory_modal()
	if not _d_cached.is_empty():
		_populate_death_modal()

	_chrome.queue_redraw()
	_drawer.queue_redraw()

func _reapply_fonts_recursive(node: Node) -> void:
	if node is Control and node.has_meta("font_kind"):
		_apply_font_to_label(node as Control, String(node.get_meta("font_kind")))
	for c in node.get_children():
		_reapply_fonts_recursive(c)

func _process(_delta: float) -> void:
	var now_u: int = Time.get_ticks_usec()
	var rdt: float = clampf(float(now_u - _last_usec) / 1000000.0, 0.0001, 0.05)
	_last_usec = now_u

	if _banner_timer > 0.0:
		_banner_timer = maxf(_banner_timer - rdt, 0.0)
		var fade: float = clampf(_banner_timer / 0.35, 0.0, 1.0)
		_chrome.banner_alpha = fade
		_banner_lbl.modulate.a = fade
		if _banner_timer <= 0.0:
			_banner_lbl.text = ""
			_chrome.banner_alpha = 0.0
	else:
		_chrome.banner_alpha = 0.0
		if _banner_lbl.text != "":
			_banner_lbl.text = ""

	if _style_feed_timer > 0.0:
		_style_feed_timer = maxf(_style_feed_timer - rdt, 0.0)
		_style_feed_lbl.modulate.a = clampf(_style_feed_timer / 0.35, 0.0, 1.0)
		if _style_feed_timer <= 0.0:
			_style_feed_lbl.text = ""

var _last_focus_hint_state: String = ""
var _last_hostiles_ui: int = -999
var _last_style_rank_ui: String = "__init__"
var _last_score_ui: int = -999
var _last_combo_ui: int = -999
var _last_shards_ui: String = ""
var _last_parkour_ui: String = "__init__"
var _last_rewind_ui: String = "__init__"
var _last_mech_active_ui: int = -1

func _refresh_focus_hint(force: bool = false) -> void:
	var state_key: String = "%s_%d_%d" % [ShiftLoc.lang, 1 if _is_fp else 0, 1 if _last_focus >= 0.45 else 0]
	if not force and state_key == _last_focus_hint_state:
		return
	_last_focus_hint_state = state_key
	if _is_fp:
		_focus_hint_lbl.text = ShiftLoc.t("hud_focus_hint_fp")
		_focus_hint_lbl.add_theme_color_override("font_color", ShiftConst.COL_MAGENTA)
	else:
		if _last_focus >= 0.45:
			_focus_hint_lbl.text = ShiftLoc.t("hud_focus_hint_td_ready")
			_focus_hint_lbl.add_theme_color_override("font_color", Color(0.24, 1.0, 0.94))
		else:
			_focus_hint_lbl.text = ShiftLoc.t("hud_focus_hint_td_low")
			_focus_hint_lbl.add_theme_color_override("font_color", Color(0.56, 0.68, 0.80))

# =========================================================================
# 5. PUBLIC API (CALLED BY GAME MANAGER)
# =========================================================================

func push_style_tag(tag: String, col: Color = ShiftConst.COL_CYAN) -> void:
	_style_feed_lbl.text = tag
	_style_feed_lbl.add_theme_color_override("font_color", col)
	_style_feed_lbl.modulate.a = 1.0
	_style_feed_timer = 2.2

func _get_weapon_color(weapon_id: int) -> Color:
	if weapon_id == 0:
		return Color(0.16, 0.98, 0.84)
	if weapon_id == 1:
		return ShiftConst.COL_CYAN
	if weapon_id == 2:
		return ShiftConst.COL_MAGENTA
	return ShiftConst.COL_AMBER

func set_weapon(weapon_id: int, _weapon_name: String = "") -> void:
	_cur_weapon = weapon_id
	_chrome.current_weapon = weapon_id
	var col: Color = _get_weapon_color(weapon_id)
	_weapon_name_lbl.text = ShiftLoc.get_weapon_name(weapon_id)
	_weapon_perk_lbl.text = ShiftLoc.get_weapon_perk(weapon_id)
	_weapon_perk_lbl.add_theme_color_override("font_color", col)
	_chrome.queue_redraw()

func update_arsenal(current_id: int, unlocked: Array) -> void:
	_cur_weapon = current_id
	_unlocked_weapons = unlocked.duplicate()
	_chrome.current_weapon = current_id
	_chrome.unlocked_weapons = _unlocked_weapons
	_chrome.queue_redraw()

func set_stage_info(stage_idx: int, _stage_name: String, has_phase: bool) -> void:
	_stage_idx = stage_idx
	_has_phase = has_phase
	_chrome.stage_idx = stage_idx
	_sector_num_lbl.text = "%02d" % stage_idx
	var sec_col: Color = Color(0.14, 1.0, 0.64) if stage_idx == 4 else (ShiftConst.COL_AMBER if stage_idx == 3 else (ShiftConst.COL_CYAN if stage_idx == 2 else ShiftConst.COL_MAGENTA))
	_sector_num_lbl.add_theme_color_override("font_color", sec_col)
	var title_key: String = "s%d_title" % clampi(stage_idx, 1, 4)
	_stage_title_lbl.text = ShiftLoc.t(title_key)
	set_mode(_is_fp)
	# Keep active stage button highlight synced
	var st_cols: Array[Color] = [ShiftConst.COL_MAGENTA, ShiftConst.COL_CYAN, ShiftConst.COL_AMBER, Color(0.14, 1.0, 0.64)]
	for i in range(mini(_stage_btns.size(), 4)):
		_style_btn(_stage_btns[i], st_cols[i], (i + 1) == _stage_idx, 12)

func set_mode(is_fp: bool) -> void:
	_is_fp = is_fp
	_drawer.is_fp = is_fp
	_chrome.is_fp = is_fp
	_last_shift_hud_key = ""
	if is_fp:
		_mode_lbl.text = ShiftLoc.t("hud_mode_fp")
		_mode_lbl.add_theme_color_override("font_color", ShiftConst.COL_MAGENTA)
		if _has_phase:
			var k: String = "hud_phase_s%d_fp" % clampi(_stage_idx, 1, 4)
			_phase_lbl.text = ShiftLoc.t(k)
		else:
			_phase_lbl.text = ShiftLoc.t("hud_phase_fp_default")
	else:
		_mode_lbl.text = ShiftLoc.t("hud_mode_td")
		_mode_lbl.add_theme_color_override("font_color", ShiftConst.COL_CYAN)
		if _has_phase:
			var k: String = "hud_phase_s%d_td" % clampi(_stage_idx, 1, 4)
			_phase_lbl.text = ShiftLoc.t(k)
		else:
			_phase_lbl.text = ShiftLoc.t("hud_phase_td_default")
	_refresh_focus_hint()
	_chrome.queue_redraw()

func update_boss_bar(active: bool, hp: int, max_hp: int, phase: int) -> void:
	_chrome.boss_active = active
	_chrome.boss_hp = hp
	_chrome.boss_max_hp = max_hp
	_chrome.boss_phase = phase
	_drawer.boss_active = active
	if not active:
		_chrome.boss_trail = 1.0

func update_guided_state(info: Dictionary) -> void:
	_drawer.guided_info = info

func update_optical_state(occluded: bool, ortho_blend: float) -> void:
	_drawer.is_td_occluded = occluded
	_drawer.td_ortho_alpha = ortho_blend

var _last_shift_hud_key: String = ""

func update_shift_state(info: Dictionary) -> void:
	_drawer.shift_info = info
	_chrome.shift_info = info
	var st: int = int(info.get("stage", _stage_idx))
	var poss: bool = bool(info.get("possessing", false))
	var hj: bool = bool(info.get("hijacking_boss", false))
	var hname: String = String(info.get("host_name", ""))
	var m_act: bool = bool(_chrome.mech_info.get("active", false))
	var key: String = "%s_%d_%d_%d_%s_%d" % [ShiftLoc.lang, st, 1 if poss else 0, 1 if hj else 0, hname, 1 if m_act else 0]
	if key == _last_shift_hud_key:
		return
	_last_shift_hud_key = key
	if st == 2:
		if poss:
			_mode_lbl.text = ShiftLoc.tf("hud_mode_s2_host", [hname])
			_mode_lbl.add_theme_color_override("font_color", Color(1.0, 0.30, 0.38))
			_weapon_name_lbl.text = hname
			_weapon_perk_lbl.text = String(info.get("host_ability", ""))
			_weapon_perk_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER)
		else:
			_mode_lbl.text = ShiftLoc.t("hud_mode_s2_cage")
			_mode_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER)
			_weapon_name_lbl.text = ShiftLoc.t("hud_mode_s2_cage")
			_weapon_perk_lbl.text = ShiftLoc.t("key_shift_s2")
			_weapon_perk_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER)
		_phase_lbl.text = ShiftLoc.t("hud_phase_s2_fp")
	elif st == 3:
		if m_act:
			_mode_lbl.text = ShiftLoc.t("hud_mode_s3_mech")
			_mode_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER)
		else:
			_mode_lbl.text = ShiftLoc.t("hud_mode_s3_pilot")
			_mode_lbl.add_theme_color_override("font_color", ShiftConst.COL_CYAN)
		_phase_lbl.text = ShiftLoc.t("hud_phase_s3_fp")
	elif st == 4:
		if hj:
			_mode_lbl.text = ShiftLoc.t("hud_mode_s4_boss")
			_mode_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER)
		else:
			_mode_lbl.text = ShiftLoc.t("hud_mode_s4_hunter")
			_mode_lbl.add_theme_color_override("font_color", ShiftConst.COL_MAGENTA)
		_phase_lbl.text = ShiftLoc.t("hud_phase_s4_fp")
	_chrome.queue_redraw()

func update_mech_state(info: Dictionary) -> void:
	_drawer.mech_info = info
	_chrome.mech_info = info
	var ma: int = 1 if bool(info.get("active", false)) else 0
	if ma != _last_mech_active_ui:
		_last_mech_active_ui = ma
		if ma == 1:
			_weapon_name_lbl.text = ShiftLoc.t("hud_mech_title")
			_weapon_perk_lbl.text = ShiftLoc.t("hud_mech_perk")
			_weapon_perk_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER)
		else:
			set_weapon(_cur_weapon)
		_chrome.queue_redraw()

func trigger_hitmarker(is_crit: bool) -> void:
	_drawer.hitmarker_timer = 0.22 if is_crit else 0.14
	_drawer.hitmarker_crit = is_crit

func show_banner(text: String, color: Color = ShiftConst.COL_CYAN, duration: float = 2.4) -> void:
	_banner_lbl.text = text
	_banner_lbl.add_theme_color_override("font_color", Color.WHITE)
	_banner_lbl.modulate.a = 1.0
	_chrome.banner_col = color
	_chrome.banner_alpha = 1.0
	_banner_max_dur = duration
	_banner_timer = duration

func clear_banner() -> void:
	_banner_timer = 0.0
	_banner_lbl.text = ""
	_chrome.banner_alpha = 0.0

func update_stats(
	hostiles_left: int,
	score: int,
	combo: int,
	elapsed: float,
	focus_ratio: float,
	is_slowmo: bool,
	shards_got: int,
	shards_total: int,
	rewind_ratio: float,
	is_rewinding: bool,
	rewound_sec: float,
	at_tape_start: bool,
	style_rank: String = "",
	parkour_state: String = "",
	scope_alpha: float = 0.0,
	pistol_charge: float = 0.0,
	threat_markers: Array = [],
	charge_is_katana: bool = false
) -> void:
	_last_hostiles = hostiles_left
	_last_shards_got = shards_got
	_last_shards_total = shards_total
	_last_combo = combo
	_last_focus = focus_ratio
	_last_elapsed = elapsed
	_last_score = score

	if hostiles_left != _last_hostiles_ui:
		_last_hostiles_ui = hostiles_left
		if hostiles_left <= 0:
			_hostiles_val_lbl.text = ShiftLoc.t("hud_clear")
			_hostiles_val_lbl.add_theme_color_override("font_color", ShiftConst.COL_GREEN)
		else:
			_hostiles_val_lbl.text = "%02d" % hostiles_left
			_hostiles_val_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER if hostiles_left <= 3 else Color.WHITE)

	var sh_str: String = "%d / %d" % [shards_got, shards_total]
	if sh_str != _last_shards_ui:
		_last_shards_ui = sh_str
		_shards_val_lbl.text = sh_str
	_time_val_lbl.text = "%.2fs" % elapsed
	if score != _last_score_ui:
		_last_score_ui = score
		_score_val_lbl.text = "%06d" % score

	if combo != _last_combo_ui:
		_last_combo_ui = combo
		if combo >= 2:
			_combo_lbl.text = ShiftLoc.tf("hud_combo", [combo])
		else:
			_combo_lbl.text = ""

	if style_rank != _last_style_rank_ui:
		_last_style_rank_ui = style_rank
		_style_rank_lbl.text = style_rank
		if style_rank.find("ULTRA") >= 0:
			_style_rank_lbl.add_theme_color_override("font_color", ShiftConst.COL_MAGENTA)
		elif style_rank.find("S") >= 0:
			_style_rank_lbl.add_theme_color_override("font_color", ShiftConst.COL_AMBER)
		else:
			_style_rank_lbl.add_theme_color_override("font_color", ShiftConst.COL_CYAN)

	var pk_txt: String = parkour_state if not is_rewinding else ""
	if pk_txt != _last_parkour_ui:
		_last_parkour_ui = pk_txt
		_parkour_badge.text = pk_txt

	_chrome.focus_ratio = focus_ratio
	_chrome.is_slowmo = is_slowmo
	_chrome.rewind_ratio = rewind_ratio
	_chrome.is_rewinding = is_rewinding
	_refresh_focus_hint()

	_drawer.slowmo_alpha = lerpf(_drawer.slowmo_alpha, 1.0 if is_slowmo else 0.0, 0.24)
	_drawer.rewind_alpha = lerpf(_drawer.rewind_alpha, 1.0 if is_rewinding else 0.0, 0.28)
	_drawer.scope_alpha = scope_alpha
	_drawer.charge_ratio = pistol_charge
	_drawer.charge_is_katana = charge_is_katana
	_drawer.threat_markers = threat_markers

	if _scope_hint_lbl:
		_scope_hint_lbl.visible = (_drawer.is_fp and scope_alpha > 0.55 and not is_rewinding)

	var rw_txt: String = ""
	if is_rewinding:
		rw_txt = ShiftLoc.t("hud_rew_start") if at_tape_start else ShiftLoc.tf("hud_rew_sec", [rewound_sec])
	if rw_txt != _last_rewind_ui:
		_last_rewind_ui = rw_txt
		_rewind_stamp.text = rw_txt

# =========================================================================
# 6. MODAL SHOW / HIDE CONTROLLERS
# =========================================================================

func _show_modal(which: String) -> void:
	_active_modal = which
	_modal_backdrop.visible = (which != "")
	_modal_backdrop.color = Color(0.010, 0.016, 0.036, 0.62) if which == "start" else Color(0.015, 0.022, 0.048, 0.80)
	if _hud_group:
		_hud_group.visible = (which != "start")
	if _start_card:
		_start_card.visible = (which == "start")
	_pause_card.visible = (which == "pause")
	_victory_card.visible = (which == "victory")
	_death_card.visible = (which == "death")
	_drawer.show_reticle = (which == "")

func show_start_menu() -> void:
	_return_modal = ""
	refresh_locale()
	_show_modal("start")

func show_pause_menu() -> void:
	_return_modal = ""
	refresh_locale()
	_show_modal("pause")

func show_victory_screen(stage_idx: int, grade: String, elapsed: float, score: int, max_combo: int, shift_kills: int, headshots: int, shards_got: int, shards_total: int) -> void:
	_v_cached = {
		"stage_idx": stage_idx,
		"grade": grade,
		"elapsed": elapsed,
		"score": score,
		"max_combo": max_combo,
		"shift_kills": shift_kills,
		"headshots": headshots,
		"shards_got": shards_got,
		"shards_total": shards_total,
	}
	_populate_victory_modal()
	_show_modal("victory")

func _populate_victory_modal() -> void:
	var sidx: int = int(_v_cached.get("stage_idx", 1))
	var grade: String = String(_v_cached.get("grade", "A"))
	_v_title_lbl.text = ShiftLoc.t("ov_clear_s%d" % clampi(sidx, 1, 4))
	_v_grade_cap.text = ShiftLoc.t("ov_grade_lbl")
	_v_grade_val.text = grade
	_v_grade_val.add_theme_color_override("font_color", ShiftConst.COL_AMBER if grade.begins_with("S") else ShiftConst.COL_CYAN)

	var caps: Array[String] = [
		ShiftLoc.t("ov_stat_time"),
		ShiftLoc.t("ov_stat_score"),
		ShiftLoc.t("ov_stat_combo"),
		ShiftLoc.t("ov_stat_shift"),
		ShiftLoc.t("ov_stat_head"),
		ShiftLoc.t("ov_stat_shards"),
	]
	var vals: Array[String] = [
		"%.2fs" % float(_v_cached.get("elapsed", 0.0)),
		"%06d" % int(_v_cached.get("score", 0)),
		"%dx" % int(_v_cached.get("max_combo", 0)),
		str(int(_v_cached.get("shift_kills", 0))),
		str(int(_v_cached.get("headshots", 0))),
		"%d / %d" % [int(_v_cached.get("shards_got", 0)), int(_v_cached.get("shards_total", 2))],
	]
	for i in range(6):
		_v_stat_caps[i].text = caps[i]
		_v_stat_vals[i].text = vals[i]

	if sidx == 1:
		_v_next_btn.text = ShiftLoc.t("ov_btn_next_s2")
	elif sidx == 2:
		_v_next_btn.text = ShiftLoc.t("ov_btn_next_s3")
	elif sidx == 3:
		_v_next_btn.text = ShiftLoc.t("ov_btn_next_s4")
	else:
		_v_next_btn.text = ShiftLoc.t("ov_btn_replay_all")
	_v_retry_btn.text = ShiftLoc.t("ov_btn_retry")
	_v_settings_btn.text = ShiftLoc.t("ov_btn_settings")
	_style_btn(_v_next_btn, ShiftConst.COL_GREEN, true, 14)
	_style_btn(_v_retry_btn, ShiftConst.COL_CYAN, false, 13)
	_style_btn(_v_settings_btn, ShiftConst.COL_AMBER, false, 13)

func show_death_screen(is_abyss: bool, killer_key_or_name: String) -> void:
	_d_cached = {
		"is_abyss": is_abyss,
		"killer": killer_key_or_name,
	}
	_populate_death_modal()
	_show_modal("death")

func _populate_death_modal() -> void:
	var is_abyss: bool = bool(_d_cached.get("is_abyss", false))
	var killer: String = String(_d_cached.get("killer", "kill_enemy_fire"))
	if is_abyss:
		_d_title_lbl.text = ShiftLoc.t("ov_abyss_title")
		_d_title_lbl.add_theme_color_override("font_color", ShiftConst.COL_MAGENTA)
		_d_sub_lbl.text = ShiftLoc.t("ov_abyss_sub")
		_d_hint_lbl.text = ShiftLoc.t("ov_abyss_hint")
	else:
		_d_title_lbl.text = ShiftLoc.t("ov_dead_title")
		_d_title_lbl.add_theme_color_override("font_color", ShiftConst.COL_RED)
		var killer_disp: String = ShiftLoc.t(killer)
		_d_sub_lbl.text = ShiftLoc.tf("ov_dead_reason", [killer_disp])
		_d_hint_lbl.text = ShiftLoc.t("ov_dead_hint")
	_d_retry_btn.text = ShiftLoc.t("ov_btn_retry")
	_d_settings_btn.text = ShiftLoc.t("ov_btn_settings")
	_style_btn(_d_retry_btn, ShiftConst.COL_RED, true, 14)
	_style_btn(_d_settings_btn, ShiftConst.COL_CYAN, false, 13)

func hide_overlay() -> void:
	_return_modal = ""
	_show_modal("")
