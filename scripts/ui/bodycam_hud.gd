extends CanvasLayer
## SECTOR 09 Tactical HUD with Full Visual Guidance & Zero Clipping:
## - Live Tactical Minimap Radar (top-left)
## - Floating 3D-Projected Objective Waypoint (edge-clamped if offscreen!)
## - GTA San Andreas Style Target-Lock Health Ring (Green -> Yellow -> Red)
## - Directional Red Hit Indicator Arc pointing toward attacker
## - Visual Health Bar, Visual Reload Progress Bar & Contextual Action Tips
## - Always-Readable Visual Keyboard Controls Strip ([H] toggle)
## - Clean x2 Optical Scope Overlay + Unclipped Bottom-Right Ammo & Grenade Panel

const BodycamShader = preload("res://shaders/bodycam_post.gdshader")
const SettingsPanelScript = preload("res://scripts/ui/settings_panel.gd")

var _post_rect: ColorRect
var _post_mat: ShaderMaterial

var _radar_ctrl: Control
var _target_lock_ctrl: Control
var _scope_ctrl: Control
var _crosshair_ctrl: Control
var _hit_arc_ctrl: Control
var _compass_label: Label
var _objective_label: Label
var _score_fps_label: Label
var _event_log_label: Label
var _interact_label: Label
var _context_tip_label: Label
var _help_bar: PanelContainer
var _health_bar_fill: ColorRect
var _health_pct_label: Label
var _reload_bar_bg: ColorRect
var _reload_bar_fill: ColorRect
var _ammo_big_label: Label
var _weapon_info_label: Label
var _score_popup_label: Label
var _damage_border: ColorRect
var _hitmarker_label: Label

var _mission_banner: PanelContainer
var _pause_menu: PanelContainer
var _settings_panel: PanelContainer
var _death_overlay: PanelContainer

var _event_lines: Array[String] = []
var _hitmarker_timer: float = 0.0
var _popup_timer: float = 0.0
var _shutter_flash: float = 0.0
var _damage_alpha: float = 0.0
var _hit_dir_timer: float = 0.0
var _hit_from_world: Vector3 = Vector3.ZERO


class RadarControl extends Control:
	func _draw() -> void:
		var r := size.x * 0.5
		var c := Vector2(r, r)
		draw_circle(c, r, Color(0.05, 0.07, 0.09, 0.80))
		draw_arc(c, r - 1.5, 0.0, TAU, 36, Color(0.45, 0.62, 0.72, 0.85), 2.0)
		draw_arc(c, r * 0.55, 0.0, TAU, 24, Color(0.35, 0.48, 0.56, 0.35), 1.0)
		draw_line(Vector2(c.x, 4), Vector2(c.x, size.y - 4), Color(0.35, 0.48, 0.56, 0.22), 1.0)
		draw_line(Vector2(4, c.y), Vector2(size.x - 4, c.y), Color(0.35, 0.48, 0.56, 0.22), 1.0)

		if not is_instance_valid(GameManager.player):
			return
		var p_pos := GameManager.player.global_position
		var p_yaw := GameManager.player.rotation.y
		var scale_m := (r - 8.0) / 38.0

		if not GameManager.intel_secured:
			var op := _to_radar(GameManager.intel_position - p_pos, p_yaw, scale_m, r - 8.0)
			draw_circle(c + op, 5.0, Color(1.0, 0.82, 0.16))

		for a in get_tree().get_nodes_in_group("allies"):
			if is_instance_valid(a) and a.get("state") != 4:
				var ap := _to_radar(a.global_position - p_pos, p_yaw, scale_m, r - 8.0)
				draw_circle(c + ap, 4.0, Color(0.24, 0.75, 1.0))

		for h in get_tree().get_nodes_in_group("hostiles"):
			if is_instance_valid(h) and h.get("state") != 4:
				var hp := _to_radar(h.global_position - p_pos, p_yaw, scale_m, r - 8.0)
				draw_circle(c + hp, 4.2, Color(0.98, 0.22, 0.18))

		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(-5, 5), c + Vector2(5, 5)]), Color(0.32, 0.96, 0.48))

	func _to_radar(delta_w: Vector3, yaw: float, scale_m: float, max_r: float) -> Vector2:
		var cos_y := cos(-yaw)
		var sin_y := sin(-yaw)
		var v := Vector2(delta_w.x * cos_y - delta_w.z * sin_y, delta_w.x * sin_y + delta_w.z * cos_y) * scale_m
		return v.normalized() * max_r if v.length() > max_r else v


class WorldOverlayControl extends Control:
	# Draws BOTH the GTA San Andreas Target-Lock Health Ring AND the 3D-Projected Objective ALPHA Waypoint!
	func _draw() -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var vp := get_viewport_rect().size

		# 1. Floating Objective ALPHA 3D Waypoint Diamond (clamped to screen margins if offscreen!)
		if not GameManager.intel_secured and is_instance_valid(GameManager.player):
			var obj_w := GameManager.intel_position + Vector3(0.0, 2.2, 0.0)
			if obj_w.distance_to(cam.global_position) > 0.5 and absf(cam.global_transform.basis.z.dot((obj_w - cam.global_position).normalized())) > 0.05:
				var behind := cam.is_position_behind(obj_w)
				var sp := cam.unproject_position(obj_w)
				if behind:
					sp = Vector2(vp.x - sp.x, vp.y - 90.0)
				sp.x = clampf(sp.x, 56.0, vp.x - 56.0)
				sp.y = clampf(sp.y, 82.0, vp.y - 125.0)
				var gold := Color(1.0, 0.84, 0.18, 0.95)
				var diamond := PackedVector2Array([
					sp + Vector2(0, -11), sp + Vector2(11, 0), sp + Vector2(0, 11), sp + Vector2(-11, 0)
				])
				draw_colored_polygon(diamond, Color(1.0, 0.82, 0.16, 0.35))
				draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), gold, 2.2)
				var d_m := int(GameManager.player.global_position.distance_to(GameManager.intel_position))
				draw_rect(Rect2(sp + Vector2(-42, -35), Vector2(84, 17)), Color(0.03, 0.04, 0.06, 0.72))
				draw_string(ThemeDB.fallback_font, sp + Vector2(-38, -22), "ALPHA %dm" % d_m, HORIZONTAL_ALIGNMENT_CENTER, 80, 12, gold)

		# 2. GTA San Andreas Target-Lock Health Ring over detected/locked enemy!
		var tgt: Node3D = GameManager.locked_target if is_instance_valid(GameManager.locked_target) else GameManager.soft_target
		if is_instance_valid(tgt) and tgt.get("state") != 4:
			var world_pt := tgt.global_position + Vector3(0.0, 1.25, 0.0)
			if not cam.is_position_behind(world_pt) and world_pt.distance_to(cam.global_position) > 0.5:
				var pt := cam.unproject_position(world_pt)
				var is_locked := (tgt == GameManager.locked_target)
				var hp_val: float = clampf(float(tgt.get("health")) / 95.0, 0.0, 1.0)
				var col := Color(0.22, 0.96, 0.35, 0.95) if hp_val > 0.6 else (Color(1.0, 0.82, 0.16, 0.95) if hp_val > 0.3 else Color(1.0, 0.18, 0.15, 0.95))
				if not is_locked:
					col.a = 0.68
				var rad := 26.0 if is_locked else 21.0
				draw_arc(pt, rad, -PI * 0.5, -PI * 0.5 + TAU * hp_val, 24, col, 3.0 if is_locked else 2.2)
				var b := rad + 6.0
				var l := 8.0
				for sx in [-1.0, 1.0]:
					for sy in [-1.0, 1.0]:
						var corner := pt + Vector2(sx * b, sy * b)
						draw_line(corner, corner - Vector2(sx * l, 0), col, 2.2)
						draw_line(corner, corner - Vector2(0, sy * l), col, 2.2)
				var tag := "VERROUILLÉ [F]" if is_locked else "CIBLE [Tab / F]"
				draw_rect(Rect2(pt + Vector2(-52, rad + 6), Vector2(104, 17)), Color(0.03, 0.04, 0.06, 0.74))
				draw_string(ThemeDB.fallback_font, pt + Vector2(-48, rad + 18), tag, HORIZONTAL_ALIGNMENT_CENTER, 96, 11, col)


class HitArcControl extends Control:
	var hit_angle: float = 0.0
	var alpha: float = 0.0
	func _draw() -> void:
		if alpha <= 0.02:
			return
		var c := size * 0.5
		draw_arc(c, 74.0, hit_angle - 0.38, hit_angle + 0.38, 16, Color(1.0, 0.12, 0.10, alpha), 5.0)


class OpticalScopeControl extends Control:
	func _draw() -> void:
		var c := size * 0.5
		draw_arc(c, 74.0, 0.0, TAU, 44, Color(0.92, 0.96, 1.0, 0.48), 1.6)
		draw_line(c + Vector2(-88, 0), c + Vector2(-24, 0), Color(0.92, 0.96, 1.0, 0.42), 1.4)
		draw_line(c + Vector2(24, 0), c + Vector2(88, 0), Color(0.92, 0.96, 1.0, 0.42), 1.4)
		draw_line(c + Vector2(0, -88), c + Vector2(0, -24), Color(0.92, 0.96, 1.0, 0.42), 1.4)
		draw_line(c + Vector2(0, 24), c + Vector2(0, 88), Color(0.92, 0.96, 1.0, 0.42), 1.4)
		draw_circle(c, 2.5, Color(1.0, 0.22, 0.16, 0.95))


class CrosshairControl extends Control:
	var gap: float = 8.0
	func _draw() -> void:
		var c := size * 0.5
		var l := 8.0
		var col := Color(0.96, 0.98, 0.96, 0.90)
		draw_line(c + Vector2(0, -gap - l), c + Vector2(0, -gap), col, 2.0)
		draw_line(c + Vector2(0, gap), c + Vector2(0, gap + l), col, 2.0)
		draw_line(c + Vector2(-gap - l, 0), c + Vector2(-gap, 0), col, 2.0)
		draw_line(c + Vector2(gap, 0), c + Vector2(gap + l, 0), col, 2.0)
		draw_circle(c, 1.5, col)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	GameManager.hud = self

	_build_post_processing()
	_build_hud()
	_build_pause_menu()
	_build_overlays()

	GameManager.event_logged.connect(_on_event_logged)
	GameManager.interact_prompt_changed.connect(_on_interact_changed)
	GameManager.mag_status_displayed.connect(_on_mag_status)
	GameManager.player_damaged.connect(_on_player_damaged)
	GameManager.player_died.connect(_on_player_died)
	GameManager.mission_updated.connect(_on_mission_updated)
	GameManager.settings_changed.connect(_sync_shader_settings)
	GameManager.enemy_hit.connect(_on_enemy_hit)
	GameManager.score_popup.connect(_on_score_popup)
	GameManager.ammo_updated.connect(_on_ammo_updated)

	_sync_shader_settings()
	_on_event_logged(GameManager.LEVEL_NAMES[GameManager.current_level_index], "OP")
	_on_event_logged("SUIVEZ LE LOSANGE OR 'ALPHA' OU ÉLIMINEZ LES HOSTILES !", "AIDE")


func _exit_tree() -> void:
	for sig_cb in [
		[GameManager.event_logged, _on_event_logged],
		[GameManager.interact_prompt_changed, _on_interact_changed],
		[GameManager.mag_status_displayed, _on_mag_status],
		[GameManager.player_damaged, _on_player_damaged],
		[GameManager.player_died, _on_player_died],
		[GameManager.mission_updated, _on_mission_updated],
		[GameManager.settings_changed, _sync_shader_settings],
		[GameManager.enemy_hit, _on_enemy_hit],
		[GameManager.score_popup, _on_score_popup],
		[GameManager.ammo_updated, _on_ammo_updated],
	]:
		if sig_cb[0].is_connected(sig_cb[1]):
			sig_cb[0].disconnect(sig_cb[1])


func _build_post_processing() -> void:
	_post_rect = ColorRect.new()
	_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = BodycamShader
	_post_rect.material = _post_mat
	add_child(_post_rect)


func _build_hud() -> void:
	_damage_border = ColorRect.new()
	_damage_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_border.color = Color(0.75, 0.04, 0.04, 0.0)
	_damage_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage_border)

	# Fullscreen 3D-Projected Waypoint + GTA Lock-On Ring Overlay
	_target_lock_ctrl = WorldOverlayControl.new()
	_target_lock_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_target_lock_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_target_lock_ctrl)

	# Top-left Live Tactical Radar Minimap
	_radar_ctrl = RadarControl.new()
	_radar_ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_radar_ctrl.offset_left = 18
	_radar_ctrl.offset_top = 16
	_radar_ctrl.offset_right = 154
	_radar_ctrl.offset_bottom = 152
	_radar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radar_ctrl)

	# Top-center Compass + Objective Banner
	var top_vb := VBoxContainer.new()
	top_vb.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_vb.offset_left = -240
	top_vb.offset_top = 12
	top_vb.offset_right = 240
	top_vb.offset_bottom = 72
	top_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_vb)

	_compass_label = Label.new()
	_compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_label.add_theme_font_size_override("font_size", 15)
	_compass_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.94))
	_compass_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	top_vb.add_child(_compass_label)

	_objective_label = Label.new()
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.add_theme_font_size_override("font_size", 14)
	_objective_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25, 0.98))
	_objective_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	top_vb.add_child(_objective_label)

	# Top-right Score, Kills & Live FPS
	_score_fps_label = Label.new()
	_score_fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_score_fps_label.offset_left = -280
	_score_fps_label.offset_top = 16
	_score_fps_label.offset_right = -18
	_score_fps_label.offset_bottom = 80
	_score_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_fps_label.add_theme_font_size_override("font_size", 14)
	_score_fps_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.98, 0.94))
	_score_fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.92))
	_score_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_score_fps_label)

	# Bottom-left Visual Health Bar + Tactical Comms Log
	var hp_panel := PanelContainer.new()
	hp_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hp_panel.offset_left = 18
	hp_panel.offset_top = -94
	hp_panel.offset_right = 242
	hp_panel.offset_bottom = -52
	hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hst := StyleBoxFlat.new()
	hst.bg_color = Color(0.05, 0.06, 0.08, 0.78)
	hst.set_border_width_all(1)
	hst.border_color = Color(0.45, 0.58, 0.68, 0.55)
	hst.set_content_margin_all(7)
	hp_panel.add_theme_stylebox_override("panel", hst)
	add_child(hp_panel)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 3)
	hp_panel.add_child(hvb)
	_health_pct_label = Label.new()
	_health_pct_label.text = "SANTÉ : 100%"
	_health_pct_label.add_theme_font_size_override("font_size", 12)
	hvb.add_child(_health_pct_label)
	var hp_bg := ColorRect.new()
	hp_bg.custom_minimum_size = Vector2(204, 10)
	hp_bg.color = Color(0.16, 0.18, 0.20, 0.9)
	hvb.add_child(hp_bg)
	_health_bar_fill = ColorRect.new()
	_health_bar_fill.size = Vector2(204, 10)
	_health_bar_fill.color = Color(0.24, 0.92, 0.40)
	hp_bg.add_child(_health_bar_fill)

	_event_log_label = Label.new()
	_event_log_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_event_log_label.offset_left = 18
	_event_log_label.offset_top = -182
	_event_log_label.offset_right = 460
	_event_log_label.offset_bottom = -100
	_event_log_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_event_log_label.add_theme_font_size_override("font_size", 12)
	_event_log_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.92, 0.92))
	_event_log_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_event_log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_event_log_label)

	# Bottom-right UNCLIPPED Ammo, Weapon & Grenade Panel (generous 280px width, concise text!)
	var ammo_panel := PanelContainer.new()
	ammo_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ammo_panel.offset_left = -298
	ammo_panel.offset_top = -124
	ammo_panel.offset_right = -18
	ammo_panel.offset_bottom = -52
	ammo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ast := StyleBoxFlat.new()
	ast.bg_color = Color(0.05, 0.06, 0.08, 0.78)
	ast.set_border_width_all(1)
	ast.border_color = Color(0.55, 0.68, 0.78, 0.55)
	ast.set_content_margin_all(8)
	ammo_panel.add_theme_stylebox_override("panel", ast)
	add_child(ammo_panel)

	var avb := VBoxContainer.new()
	avb.add_theme_constant_override("separation", 2)
	ammo_panel.add_child(avb)

	_ammo_big_label = Label.new()
	_ammo_big_label.text = "30  /  150"
	_ammo_big_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_big_label.add_theme_font_size_override("font_size", 26)
	_ammo_big_label.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	avb.add_child(_ammo_big_label)

	_weapon_info_label = Label.new()
	_weapon_info_label.text = "M4A1 [AUTO]  •  GRENADES: 3"
	_weapon_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon_info_label.add_theme_font_size_override("font_size", 12)
	_weapon_info_label.add_theme_color_override("font_color", Color(0.78, 0.86, 0.92))
	avb.add_child(_weapon_info_label)

	# Bottom-center Always-Visible Visual Keyboard Controls Strip ([H] to hide/show)
	_help_bar = PanelContainer.new()
	_help_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_help_bar.offset_left = 18
	_help_bar.offset_top = -42
	_help_bar.offset_right = -18
	_help_bar.offset_bottom = -10
	_help_bar.visible = GameManager.show_help_hints
	_help_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.04, 0.05, 0.07, 0.76)
	bst.set_border_width_all(1)
	bst.border_color = Color(0.42, 0.54, 0.64, 0.45)
	bst.set_content_margin_all(5)
	_help_bar.add_theme_stylebox_override("panel", bst)
	add_child(_help_bar)

	var hbar_lbl := Label.new()
	hbar_lbl.text = "[↑↓←→ / ZQSD] Bouger & Tourner   •   [F / ClicG] Tirer (Visée Auto)   •   [Tab] Cible   •   [V / ClicD] Zoom ×2   •   [G] Grenade   •   [R] Recharger   •   [L] Lampe   •   [1/2] Arme   •   [H] Aide   •   [ESC] Menu"
	hbar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hbar_lbl.add_theme_font_size_override("font_size", 12)
	hbar_lbl.add_theme_color_override("font_color", Color(0.88, 0.93, 0.96))
	_help_bar.add_child(hbar_lbl)

	# Center Directional Hit Arc, Optical Zoom Scope, Crosshair & Hitmarker
	_hit_arc_ctrl = HitArcControl.new()
	_hit_arc_ctrl.set_anchors_preset(Control.PRESET_CENTER)
	_hit_arc_ctrl.offset_left = -90
	_hit_arc_ctrl.offset_top = -90
	_hit_arc_ctrl.offset_right = 90
	_hit_arc_ctrl.offset_bottom = 90
	_hit_arc_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hit_arc_ctrl)

	_scope_ctrl = OpticalScopeControl.new()
	_scope_ctrl.set_anchors_preset(Control.PRESET_CENTER)
	_scope_ctrl.offset_left = -90
	_scope_ctrl.offset_top = -90
	_scope_ctrl.offset_right = 90
	_scope_ctrl.offset_bottom = 90
	_scope_ctrl.visible = false
	_scope_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scope_ctrl)

	_crosshair_ctrl = CrosshairControl.new()
	_crosshair_ctrl.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair_ctrl.offset_left = -40
	_crosshair_ctrl.offset_top = -40
	_crosshair_ctrl.offset_right = 40
	_crosshair_ctrl.offset_bottom = 40
	_crosshair_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair_ctrl)

	_hitmarker_label = Label.new()
	_hitmarker_label.set_anchors_preset(Control.PRESET_CENTER)
	_hitmarker_label.offset_left = -22
	_hitmarker_label.offset_top = -20
	_hitmarker_label.offset_right = 22
	_hitmarker_label.offset_bottom = 20
	_hitmarker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hitmarker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hitmarker_label.text = "✕"
	_hitmarker_label.add_theme_font_size_override("font_size", 26)
	_hitmarker_label.visible = false
	_hitmarker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hitmarker_label)

	# Visual Reload Progress Bar right under crosshair!
	_reload_bar_bg = ColorRect.new()
	_reload_bar_bg.set_anchors_preset(Control.PRESET_CENTER)
	_reload_bar_bg.offset_left = -65
	_reload_bar_bg.offset_top = 42
	_reload_bar_bg.offset_right = 65
	_reload_bar_bg.offset_bottom = 52
	_reload_bar_bg.color = Color(0.06, 0.08, 0.10, 0.85)
	_reload_bar_bg.visible = false
	_reload_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reload_bar_bg)
	_reload_bar_fill = ColorRect.new()
	_reload_bar_fill.position = Vector2(2, 2)
	_reload_bar_fill.size = Vector2(0, 6)
	_reload_bar_fill.color = Color(1.0, 0.82, 0.22)
	_reload_bar_bg.add_child(_reload_bar_fill)

	# Contextual Visual Hint Banner (low ammo / target detected / etc.)
	_context_tip_label = Label.new()
	_context_tip_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_context_tip_label.offset_left = -260
	_context_tip_label.offset_top = 74
	_context_tip_label.offset_right = 260
	_context_tip_label.offset_bottom = 102
	_context_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_context_tip_label.add_theme_font_size_override("font_size", 14)
	_context_tip_label.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56))
	_context_tip_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_context_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_context_tip_label)

	_score_popup_label = Label.new()
	_score_popup_label.set_anchors_preset(Control.PRESET_CENTER)
	_score_popup_label.offset_left = 45
	_score_popup_label.offset_top = -35
	_score_popup_label.offset_right = 330
	_score_popup_label.offset_bottom = 20
	_score_popup_label.add_theme_font_size_override("font_size", 18)
	_score_popup_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25))
	_score_popup_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_score_popup_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_score_popup_label)

	_interact_label = Label.new()
	_interact_label.set_anchors_preset(Control.PRESET_CENTER)
	_interact_label.offset_left = -220
	_interact_label.offset_top = 64
	_interact_label.offset_right = 220
	_interact_label.offset_bottom = 100
	_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_label.add_theme_font_size_override("font_size", 17)
	_interact_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	_interact_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_interact_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_interact_label)


func _build_pause_menu() -> void:
	_pause_menu = PanelContainer.new()
	_pause_menu.set_anchors_preset(Control.PRESET_CENTER)
	_pause_menu.offset_left = -270
	_pause_menu.offset_top = -245
	_pause_menu.offset_right = 270
	_pause_menu.offset_bottom = 245
	_pause_menu.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.06, 0.08, 0.94)
	st.set_border_width_all(2)
	st.border_color = Color(0.42, 0.56, 0.68, 0.85)
	st.set_content_margin_all(22)
	_pause_menu.add_theme_stylebox_override("panel", st)
	add_child(_pause_menu)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	_pause_menu.add_child(vb)

	var title := Label.new()
	title.text = "SECTOR 09 // MENU PAUSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	vb.add_child(title)

	var btn_res := Button.new()
	btn_res.text = "▶ REPRENDRE LE COMBAT"
	btn_res.custom_minimum_size = Vector2(0, 38)
	btn_res.pressed.connect(func(): _toggle_pause(false))
	vb.add_child(btn_res)

	for i in range(GameManager.LEVEL_NAMES.size()):
		var lb := Button.new()
		lb.text = GameManager.LEVEL_NAMES[i]
		var idx := i
		lb.pressed.connect(func(): GameManager.load_level(idx))
		vb.add_child(lb)

	var btn_set := Button.new()
	btn_set.text = "⚙ RÉGLAGES DU JEU"
	btn_set.pressed.connect(func():
		_pause_menu.visible = false
		_settings_panel.visible = true
	)
	vb.add_child(btn_set)

	var btn_w := Button.new()
	btn_w.text = "☀ Changer Atmosphère (Jour / Crépuscule / Orage / Nuit)"
	btn_w.pressed.connect(func(): GameManager.cycle_weather_preset())
	vb.add_child(btn_w)

	var btn_menu := Button.new()
	btn_menu.text = "← MENU PRINCIPAL"
	btn_menu.pressed.connect(func():
		GameManager.set_paused(false)
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	vb.add_child(btn_menu)

	var btn_q := Button.new()
	btn_q.text = "✕ QUITTER"
	btn_q.pressed.connect(func(): get_tree().quit())
	vb.add_child(btn_q)

	_settings_panel = PanelContainer.new()
	_settings_panel.set_script(SettingsPanelScript)
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -300
	_settings_panel.offset_top = -255
	_settings_panel.offset_right = 300
	_settings_panel.offset_bottom = 255
	_settings_panel.visible = false
	_settings_panel.closed.connect(func():
		_settings_panel.visible = false
		_pause_menu.visible = true
	)
	add_child(_settings_panel)


func _build_overlays() -> void:
	_mission_banner = PanelContainer.new()
	_mission_banner.set_anchors_preset(Control.PRESET_CENTER)
	_mission_banner.offset_left = -280
	_mission_banner.offset_top = -95
	_mission_banner.offset_right = 280
	_mission_banner.offset_bottom = 95
	_mission_banner.visible = false
	var vst := StyleBoxFlat.new()
	vst.bg_color = Color(0.05, 0.14, 0.08, 0.94)
	vst.set_border_width_all(2)
	vst.border_color = Color(0.32, 0.88, 0.46, 0.95)
	vst.set_content_margin_all(20)
	_mission_banner.add_theme_stylebox_override("panel", vst)
	add_child(_mission_banner)

	var vvb := VBoxContainer.new()
	vvb.add_theme_constant_override("separation", 12)
	_mission_banner.add_child(vvb)
	var vl := Label.new()
	vl.text = "VICTOIRE // OPÉRATION ACCOMPLIE !"
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vl.add_theme_font_size_override("font_size", 22)
	vvb.add_child(vl)
	var bn := Button.new()
	bn.text = "▶ OPÉRATION SUIVANTE"
	bn.custom_minimum_size = Vector2(0, 40)
	bn.pressed.connect(func(): GameManager.next_level())
	vvb.add_child(bn)

	_death_overlay = PanelContainer.new()
	_death_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_death_overlay.offset_left = -240
	_death_overlay.offset_top = -90
	_death_overlay.offset_right = 240
	_death_overlay.offset_bottom = 90
	_death_overlay.visible = false
	var dst := StyleBoxFlat.new()
	dst.bg_color = Color(0.16, 0.02, 0.02, 0.94)
	dst.set_border_width_all(2)
	dst.border_color = Color(0.90, 0.20, 0.16, 0.95)
	dst.set_content_margin_all(20)
	_death_overlay.add_theme_stylebox_override("panel", dst)
	add_child(_death_overlay)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 12)
	_death_overlay.add_child(dvb)
	var dl := Label.new()
	dl.text = "TUÉ AU COMBAT — MISSION ÉCHOUÉE"
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.add_theme_font_size_override("font_size", 20)
	dvb.add_child(dl)
	var br := Button.new()
	br.text = "↻ RECOMMENCER L'OPÉRATION"
	br.custom_minimum_size = Vector2(0, 40)
	br.pressed.connect(func(): GameManager.load_level(GameManager.current_level_index))
	dvb.add_child(br)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and GameManager.player_health > 0.0:
		_toggle_pause(not GameManager.is_paused)
	elif event.is_action_pressed("toggle_help"):
		GameManager.show_help_hints = not GameManager.show_help_hints
		_help_bar.visible = GameManager.show_help_hints


func _toggle_pause(paused: bool) -> void:
	GameManager.set_paused(paused)
	_pause_menu.visible = paused
	if not paused and is_instance_valid(_settings_panel):
		_settings_panel.visible = false


func _process(delta: float) -> void:
	var combat_hud_active: bool = (not GameManager.is_paused) and (not GameManager.mission_completed) and (GameManager.player_health > 0.0)
	_target_lock_ctrl.visible = combat_hud_active
	_radar_ctrl.queue_redraw()
	if combat_hud_active:
		_target_lock_ctrl.queue_redraw()

	if is_instance_valid(GameManager.player):
		var deg := int(fposmod(-rad_to_deg(GameManager.player.rotation.y), 360.0))
		var dirs: Array[String] = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"]
		var card: String = dirs[int(round(float(deg) / 45.0)) % 8]
		_compass_label.text = "◄   %s   %03d°   ►" % [card, deg]

		var dist := int(GameManager.player.global_position.distance_to(GameManager.intel_position))
		_objective_label.text = "◆ OBJECTIF ALPHA : %dm   |   HOSTILES : %d" % [dist, GameManager.hostiles_alive]

		# Contextual Visual Action Hints (hidden cleanly on Victory / Death / Pause!)
		var rel_prog: float = GameManager.player.get_reload_progress() if GameManager.player.has_method("get_reload_progress") else 0.0
		_reload_bar_bg.visible = combat_hud_active and rel_prog > 0.001
		if _reload_bar_bg.visible:
			_reload_bar_fill.size.x = 126.0 * rel_prog

		var ammo_now: int = GameManager.player.get_ammo_in_mag() if GameManager.player.has_method("get_ammo_in_mag") else 30
		if not combat_hud_active:
			_context_tip_label.text = ""
		elif rel_prog > 0.001:
			_context_tip_label.text = "RECHARGEMENT EN COURS..."
		elif ammo_now <= 6:
			_context_tip_label.text = "⚠ CHARGEUR BAS — APPUYEZ SUR [R] POUR RECHARGER"
		elif is_instance_valid(GameManager.locked_target):
			_context_tip_label.text = "● CIBLE VERROUILLÉE — MAINTENEZ [F] POUR TIRER  |  [Tab] AUTRE CIBLE"
		elif is_instance_valid(GameManager.soft_target):
			_context_tip_label.text = "◎ ENNEMI DÉTECTÉ — APPUYEZ SUR [F] POUR TIRER EN VISÉE AUTO"
		else:
			_context_tip_label.text = "◆ SUIVEZ LE LOSANGE OR 'ALPHA' OU AFFRONTEZ LES HOSTILES"

		var aiming: bool = GameManager.player.has_method("is_player_aiming") and GameManager.player.is_player_aiming()
		_scope_ctrl.visible = combat_hud_active and aiming
		_crosshair_ctrl.visible = combat_hud_active and GameManager.show_crosshair and not aiming
		if _crosshair_ctrl.visible and GameManager.player.has_method("get_crosshair_bloom"):
			_crosshair_ctrl.gap = 7.0 + GameManager.player.get_crosshair_bloom() * 14.0
			_crosshair_ctrl.queue_redraw()

		# Directional Red Hit Arc pointing to enemy who shot you
		if combat_hud_active and _hit_dir_timer > 0.0:
			_hit_dir_timer -= delta
			var to_src := _hit_from_world - GameManager.player.global_position
			var p_yaw := GameManager.player.rotation.y
			var local_x := to_src.x * cos(-p_yaw) - to_src.z * sin(-p_yaw)
			var local_z := to_src.x * sin(-p_yaw) + to_src.z * cos(-p_yaw)
			_hit_arc_ctrl.hit_angle = atan2(local_z, local_x)
			_hit_arc_ctrl.alpha = clampf(_hit_dir_timer * 1.4, 0.0, 0.9)
			_hit_arc_ctrl.queue_redraw()
		elif _hit_arc_ctrl.alpha > 0.0:
			_hit_arc_ctrl.alpha = 0.0
			_hit_arc_ctrl.queue_redraw()

	# Visual Health Bar Update
	var hp_ratio := clampf(GameManager.player_health / GameManager.player_max_health, 0.0, 1.0)
	_health_pct_label.text = "SANTÉ : %d%%" % int(GameManager.player_health)
	_health_bar_fill.size.x = 204.0 * hp_ratio
	_health_bar_fill.color = Color(0.24, 0.92, 0.40) if hp_ratio > 0.55 else (Color(1.0, 0.78, 0.16) if hp_ratio > 0.25 else Color(0.98, 0.20, 0.16))

	_score_fps_label.text = "SCORE : %d   |   KILLS : %d\n%d FPS" % [
		GameManager.score, GameManager.kills, int(Engine.get_frames_per_second())
	]

	_damage_alpha = lerpf(_damage_alpha, (1.0 - hp_ratio) * 0.28, delta * 5.0)
	_damage_border.color.a = _damage_alpha

	if _post_rect.visible:
		_shutter_flash = maxf(0.0, _shutter_flash - delta * 6.0)
		_post_mat.set_shader_parameter("shutter_flash", _shutter_flash)

	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		if _hitmarker_timer <= 0.0:
			_hitmarker_label.visible = false

	if _popup_timer > 0.0:
		_popup_timer -= delta
		if _popup_timer <= 0.0:
			_score_popup_label.text = ""


func _sync_shader_settings() -> void:
	var need_post: bool = GameManager.nvg_enabled or GameManager.barrel_strength > 0.005
	_post_rect.visible = need_post
	_post_mat.set_shader_parameter("barrel_strength", GameManager.barrel_strength)
	_post_mat.set_shader_parameter("nvg_amount", 1.0 if GameManager.nvg_enabled else 0.0)


func trigger_shutter_flash(amount: float) -> void:
	_shutter_flash = maxf(_shutter_flash, clampf(amount, 0.0, 1.0))


func _on_ammo_updated(in_mag: int, _cap: int, reserve: int, wname: String, mode: String, grenades: int) -> void:
	_ammo_big_label.text = "%02d  /  %d" % [in_mag, reserve]
	_ammo_big_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2) if in_mag <= 5 else Color(0.98, 0.99, 1.0))
	_weapon_info_label.text = "%s [%s]  •  GRENADES: %d" % [wname, mode, grenades]


func _on_enemy_hit(is_headshot: bool, is_kill: bool) -> void:
	AudioManager.play_2d("hitmarker", -4.0 if is_kill else -9.0, 0.06)
	_hitmarker_label.visible = true
	_hitmarker_label.add_theme_color_override("font_color", Color(1.0, 0.16, 0.12) if (is_headshot or is_kill) else Color(1.0, 1.0, 1.0))
	_hitmarker_timer = 0.20 if is_kill else 0.12


func _on_score_popup(points: int, reason: String) -> void:
	_score_popup_label.text = "+%d  %s" % [points, reason]
	_popup_timer = 2.0


func _on_event_logged(text: String, level: String) -> void:
	_event_lines.append("[%s] %s" % [level, text])
	if _event_lines.size() > 4:
		_event_lines.pop_front()
	_event_log_label.text = "\n".join(_event_lines)


func _on_interact_changed(prompt: String) -> void:
	_interact_label.text = prompt


func _on_mag_status(status_text: String) -> void:
	_score_popup_label.text = status_text
	_popup_timer = 1.6


func _on_player_damaged(_hp: float, _max_hp: float, from_pos: Vector3) -> void:
	_damage_alpha = minf(0.45, _damage_alpha + 0.22)
	if from_pos != Vector3.ZERO:
		_hit_from_world = from_pos
		_hit_dir_timer = 0.95


func _on_player_died() -> void:
	_death_overlay.visible = true


func _on_mission_updated() -> void:
	if GameManager.mission_completed:
		_mission_banner.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
