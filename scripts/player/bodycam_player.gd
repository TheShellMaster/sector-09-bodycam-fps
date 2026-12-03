extends CharacterBody3D
## GTA San Andreas Style Auto-Aim + Full Keyboard Controller (Zero Mouse Required!)
## - Playable 100% on keyboard: Z/S or Up/Down move, Q/D or Left/Right turn smoothly (or circle-strafe when locked!)
## - Automatic Target Detection & Lock-On (Tab / Right-Click / Hold Aim / Auto-snap on Fire!)
## - Smooth Auto-Horizon Camera Leveling (never stare awkwardly at the floor or sky!)
## - Clean 2x Tactical Optical Zoom (zero weapon clipping!) + Mouse still supported seamlessly if used.

const WeaponScript = preload("res://scripts/weapons/tactical_weapon.gd")

@export var walk_speed: float = 4.5
@export var sprint_speed: float = 7.0
@export var crouch_speed: float = 2.4
@export var ads_speed: float = 3.0
@export var jump_velocity: float = 5.0
@export var keyboard_turn_speed: float = 2.35

var _head_pivot: Node3D
var _camera: Camera3D
var _weapon: Node3D
var _standing_col: CollisionShape3D
var _floor_ray: RayCast3D
var _ceiling_ray: RayCast3D
var _interact_ray: RayCast3D

var _pitch: float = 0.0
var _crouch_blend: float = 0.0
var _step_distance: float = 0.0
var _bob_time: float = 0.0
var _was_on_floor: bool = true
var _land_dip: float = 0.0
var _damage_punch: Vector3 = Vector3.ZERO
var _camera_shake: float = 0.0
var _camera_recoil_pitch: float = 0.0
var _regen_delay: float = 0.0
var _current_interactable: Node = null
var _is_dead: bool = false
var _manual_lock_active: bool = false
var _lock_target: Node3D = null
var _zoom_toggled: bool = false
var _fire_was_held: bool = false
var _target_scan_timer: float = 0.0

const STAND_EYE_HEIGHT: float = 1.64
const CROUCH_EYE_HEIGHT: float = 1.02


func _ready() -> void:
	collision_layer = 1 << 1
	collision_mask = 1 | (1 << 2) | (1 << 3)

	_standing_col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.82
	_standing_col.shape = cap
	_standing_col.position = Vector3(0, 0.91, 0)
	add_child(_standing_col)

	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, STAND_EYE_HEIGHT, 0)
	add_child(_head_pivot)

	_camera = Camera3D.new()
	_camera.fov = GameManager.base_fov
	_camera.near = 0.05
	_camera.far = 220.0
	_camera.current = true
	_head_pivot.add_child(_camera)

	_weapon = Node3D.new()
	_weapon.set_script(WeaponScript)
	_weapon.setup(self)
	_camera.add_child(_weapon)
	_weapon.fired.connect(_on_weapon_fired)

	_floor_ray = RayCast3D.new()
	_floor_ray.position = Vector3(0, 0.3, 0)
	_floor_ray.target_position = Vector3(0, -0.65, 0)
	_floor_ray.collision_mask = 1 | (1 << 3)
	add_child(_floor_ray)

	_ceiling_ray = RayCast3D.new()
	_ceiling_ray.position = Vector3(0, 1.5, 0)
	_ceiling_ray.target_position = Vector3(0, 14.0, 0)
	_ceiling_ray.collision_mask = 1
	add_child(_ceiling_ray)

	_interact_ray = RayCast3D.new()
	_interact_ray.target_position = Vector3(0, 0, -3.5)
	_interact_ray.collision_mask = (1 << 4) | 1
	_interact_ray.collide_with_areas = true
	_camera.add_child(_interact_ray)

	GameManager.player = self
	GameManager.locked_target = null
	GameManager.soft_target = null
	GameManager.player_damaged.connect(_on_player_damaged)
	GameManager.player_died.connect(_on_player_died)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	GameManager.locked_target = null
	GameManager.soft_target = null
	if GameManager.player_damaged.is_connected(_on_player_damaged):
		GameManager.player_damaged.disconnect(_on_player_damaged)
	if GameManager.player_died.is_connected(_on_player_died):
		GameManager.player_died.disconnect(_on_player_died)


func add_camera_shake(intensity: float) -> void:
	_camera_shake = minf(0.45, _camera_shake + intensity)


func get_crosshair_bloom() -> float:
	return float(_weapon.crosshair_bloom) if _weapon else 0.0


func is_player_aiming() -> bool:
	return _weapon != null and bool(_weapon.is_aiming)


func get_reload_progress() -> float:
	if _weapon and _weapon.has_method("get_reload_progress"):
		return float(_weapon.get_reload_progress())
	return 0.0


func get_ammo_in_mag() -> int:
	if _weapon:
		return int(_weapon.weapons[int(_weapon.weapon_slot)]["in_mag"])
	return 30


func _unhandled_input(event: InputEvent) -> void:
	if _is_dead or GameManager.is_paused:
		return

	# Optional smooth mouse look (never mandatory when keyboard_only_mode is active!)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not _manual_lock_active:
			var sens: float = GameManager.mouse_sensitivity * (0.55 if bool(_weapon.is_aiming) else 1.0)
			var y_sign: float = 1.0 if GameManager.invert_y else -1.0
			rotate_y(-event.relative.x * sens)
			_pitch = clampf(_pitch + y_sign * event.relative.y * sens, deg_to_rad(-65.0), deg_to_rad(65.0))
			_weapon.add_look_sway(event.relative)

	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				_weapon.switch_weapon(0)
			KEY_2:
				_weapon.switch_weapon(1)
			KEY_G:
				_weapon.throw_grenade()
			KEY_TAB:
				# GTA San Andreas Target Lock / Switch Target — consume Tab so UI never steals focus!
				_cycle_or_toggle_lock()
				get_viewport().set_input_as_handled()
			KEY_V:
				# Dedicated clean x2 Optical Zoom toggle (NEVER triggers firing!)
				_zoom_toggled = not _zoom_toggled
				AudioManager.play_2d("flashlight_click", -12.0, 0.05)
				get_viewport().set_input_as_handled()
			KEY_E:
				if _current_interactable != null and _current_interactable.has_method("interact"):
					_current_interactable.interact(self)
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_weapon.switch_weapon(1 - int(_weapon.weapon_slot))

	if event.is_action_pressed("reload"):
		_weapon.start_reload()
	elif event.is_action_pressed("fire_mode"):
		_weapon.toggle_fire_mode()
	elif event.is_action_pressed("flashlight"):
		_weapon.toggle_flashlight()
	elif event.is_action_pressed("mag_check"):
		_weapon.check_magazine()
	elif event.is_action_pressed("nvg_toggle"):
		GameManager.nvg_enabled = not GameManager.nvg_enabled
		AudioManager.play_2d("bodycam_beep", -8.0, 0.04)
		GameManager.notify_settings_changed()
	elif event.is_action_pressed("cycle_weather"):
		GameManager.cycle_weather_preset()
		AudioManager.play_2d("bodycam_beep", -10.0, 0.05)


func _physics_process(delta: float) -> void:
	if _is_dead:
		_head_pivot.position.y = lerpf(_head_pivot.position.y, 0.28, delta * 4.0)
		_camera.rotation.z = lerpf(_camera.rotation.z, 1.1, delta * 4.0)
		return

	GameManager.player_indoors = _ceiling_ray.is_colliding()

	# Read clean movement & action inputs (100% keyboard friendly!)
	var fwd_input: float = Input.get_axis("move_forward", "move_backward") # -1 forward, +1 backward
	var turn_or_strafe: float = Input.get_axis("move_left", "move_right")  # -1 left, +1 right
	var strafe_extra: float = Input.get_axis("lean_left", "lean_right")    # Q/E or A/E explicit strafe!
	if _current_interactable != null and strafe_extra > 0.0:
		strafe_extra = 0.0 # [E] interacts near an object instead of also strafing right

	# Dedicated conflict-free Fire detection: ONLY [F], [Enter], or [Left Click] (NEVER collides with V Zoom or E Interact!)
	var kb_fire_held: bool = Input.is_physical_key_pressed(KEY_F) or Input.is_key_pressed(KEY_ENTER) or Input.is_action_pressed("fire")
	var kb_fire_just: bool = kb_fire_held and not _fire_was_held
	_fire_was_held = kb_fire_held

	# Clean Optical Zoom via Right-Click OR [V] toggle
	var wants_zoom: bool = (Input.is_action_pressed("aim") or _zoom_toggled) and not bool(_weapon.is_reloading)
	_weapon.is_aiming = wants_zoom

	# ---- GTA SAN ANDREAS AUTOMATIC TARGET DETECTION & LOCK-ON ----
	_update_auto_targeting(delta, wants_zoom, kb_fire_held)

	var is_crouching: bool = Input.is_physical_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
	var is_sprinting: bool = Input.is_action_pressed("sprint") and fwd_input < -0.2 and not is_crouching and not wants_zoom

	# Movement: GTA San Andreas Keyboard Style vs Classic Strafe
	var wish_dir := Vector3.ZERO
	var locked_on: bool = is_instance_valid(_lock_target) and (_manual_lock_active or wants_zoom or kb_fire_held)

	if GameManager.keyboard_only_mode and not locked_on:
		# Free exploration without mouse: Left/Right turns camera smoothly, Up/Down moves forward/back, A/E strafes!
		if absf(turn_or_strafe) > 0.05:
			rotate_y(-turn_or_strafe * keyboard_turn_speed * delta)
		wish_dir = (transform.basis * Vector3(strafe_extra, 0.0, fwd_input)).normalized()
		# Gently auto-level pitch back to horizontal when walking so camera never drifts into sky/floor!
		if absf(fwd_input) > 0.1 or absf(turn_or_strafe) > 0.1:
			_pitch = lerpf(_pitch, 0.0, delta * 2.2)
	else:
		# While locked onto an enemy (or Mouse-FPS mode): Left/Right circle-strafes cleanly around the target!
		var lat := clampf(turn_or_strafe + strafe_extra, -1.0, 1.0)
		wish_dir = (transform.basis * Vector3(lat, 0.0, fwd_input)).normalized()

	# Modern Warfare health regen
	if _regen_delay > 0.0:
		_regen_delay -= delta
	elif GameManager.player_health < GameManager.player_max_health:
		GameManager.player_health = minf(GameManager.player_max_health, GameManager.player_health + 25.0 * delta)

	# Gravity & Jump
	if not is_on_floor():
		velocity.y -= 12.2 * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching:
		velocity.y = jump_velocity

	var speed := sprint_speed if is_sprinting else (crouch_speed if is_crouching else (ads_speed if wants_zoom else walk_speed))
	var horiz := Vector3(velocity.x, 0.0, velocity.z).lerp(wish_dir * speed, clampf(14.0 * delta, 0.0, 1.0))
	velocity.x = horiz.x
	velocity.z = horiz.z

	var prev_vy := velocity.y
	move_and_slide()

	if is_on_floor() and not _was_on_floor and prev_vy < -2.6:
		_land_dip = clampf(-prev_vy * 0.022, 0.03, 0.14)
		_trigger_footstep(true, false)
	_was_on_floor = is_on_floor()

	_crouch_blend = lerpf(_crouch_blend, 1.0 if is_crouching else 0.0, delta * 11.0)
	var cap: CapsuleShape3D = _standing_col.shape
	cap.height = lerpf(1.82, 1.18, _crouch_blend)
	_standing_col.position.y = cap.height * 0.5

	var flat_spd := Vector2(velocity.x, velocity.z).length()
	var bob_off := Vector3.ZERO
	if is_on_floor() and flat_spd > 0.35:
		_step_distance += flat_spd * delta
		_bob_time += delta * (11.5 if is_sprinting else 8.2)
		var amp := (0.010 if wants_zoom else (0.032 if is_sprinting else 0.016))
		bob_off.y = sin(_bob_time * 2.0) * amp
		if _step_distance >= (2.0 if is_sprinting else 1.65):
			_step_distance = 0.0
			_trigger_footstep(is_sprinting, is_crouching)

	_land_dip = lerpf(_land_dip, 0.0, delta * 10.0)
	_damage_punch = _damage_punch.lerp(Vector3.ZERO, delta * 9.0)
	_camera_shake = maxf(0.0, _camera_shake - delta * 1.2)
	_camera_recoil_pitch = lerpf(_camera_recoil_pitch, 0.0, delta * 13.0)

	var shake_v := Vector3(
		randf_range(-_camera_shake, _camera_shake),
		randf_range(-_camera_shake, _camera_shake),
		randf_range(-_camera_shake, _camera_shake)
	)
	_head_pivot.position = Vector3(0.0, lerpf(STAND_EYE_HEIGHT, CROUCH_EYE_HEIGHT, _crouch_blend) - _land_dip, 0.0) + bob_off
	_camera.rotation.x = clampf(_pitch + _camera_recoil_pitch + _damage_punch.x + shake_v.x, deg_to_rad(-72.0), deg_to_rad(72.0))
	_camera.rotation.z = _damage_punch.z + shake_v.z

	# Clean Smooth Optical Zoom (80 deg -> 44 deg!)
	var target_fov: float = 44.0 if wants_zoom else (GameManager.base_fov + 5.0 if is_sprinting else GameManager.base_fov)
	_camera.fov = lerpf(_camera.fov, target_fov, delta * 11.0)

	# Weapon update & firing (passes active locked target so shots hit reliably!)
	_weapon.update_weapon(delta, flat_spd, is_sprinting, is_crouching, GameManager.player_bpm)
	_weapon.try_fire(kb_fire_just, kb_fire_held)
	_update_interact_prompt()


func _update_auto_targeting(delta: float, wants_zoom: bool, wants_fire: bool) -> void:
	if not GameManager.auto_aim_enabled:
		_lock_target = null
		_manual_lock_active = false
		GameManager.locked_target = null
		GameManager.soft_target = null
		return

	# Validate current locked target
	if is_instance_valid(_lock_target):
		if _lock_target.get("state") == 4 or not _has_los_to(_lock_target):
			_lock_target = null
			_manual_lock_active = false

	# Throttled 10Hz auto-target scan (saves 6x raycasts while keeping 60Hz smooth tracking!)
	_target_scan_timer -= delta
	if _target_scan_timer <= 0.0 or not is_instance_valid(GameManager.soft_target) or GameManager.soft_target.get("state") == 4:
		_target_scan_timer = 0.10
		GameManager.soft_target = _find_best_target(null)
	var best: Node3D = GameManager.soft_target

	# Auto-acquire when zooming, firing, or manually locked!
	if _lock_target == null and best != null and (wants_zoom or wants_fire or _manual_lock_active):
		_lock_target = best

	# Release temporary lock if neither manually locked, nor zooming, nor firing
	if not _manual_lock_active and not wants_zoom and not wants_fire:
		_lock_target = null

	GameManager.locked_target = _lock_target

	# Smooth GTA San Andreas auto-tracking onto locked enemy chest!
	if is_instance_valid(_lock_target):
		var target_aim := _lock_target.global_position + Vector3(0.0, 1.25, 0.0)
		var cam_pos := _camera.global_position
		var to_t := target_aim - cam_pos
		var horiz_dist := maxf(Vector2(to_t.x, to_t.z).length(), 0.01)
		var desired_yaw := atan2(-to_t.x, -to_t.z)
		var desired_pitch := clampf(atan2(to_t.y, horiz_dist), deg_to_rad(-65.0), deg_to_rad(65.0))
		var track_spd := 14.0 if (wants_fire or wants_zoom) else 10.0
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * track_spd, 0.0, 1.0))
		_pitch = lerpf(_pitch, desired_pitch, clampf(delta * track_spd, 0.0, 1.0))


func _cycle_or_toggle_lock() -> void:
	if not GameManager.auto_aim_enabled:
		return
	var next := _find_best_target(_lock_target)
	if next != null:
		_lock_target = next
		_manual_lock_active = true
		AudioManager.play_2d("ui_hover", -10.0, 0.04)
	else:
		_lock_target = null
		_manual_lock_active = false


func _find_best_target(exclude_node: Node3D) -> Node3D:
	var best: Node3D = null
	var best_score: float = INF
	var cam_pos := _camera.global_position
	var cam_fwd := -_camera.global_transform.basis.z

	for h in get_tree().get_nodes_in_group("hostiles"):
		if not is_instance_valid(h) or h == exclude_node or h.get("state") == 4:
			continue
		var h3 := h as Node3D
		var to_h := (h3.global_position + Vector3(0, 1.25, 0)) - cam_pos
		var dist := to_h.length()
		if dist > 55.0:
			continue
		var ang := rad_to_deg(cam_fwd.angle_to(to_h.normalized()))
		if ang > 62.0 and not _manual_lock_active:
			continue
		if not _has_los_to(h3):
			continue
		# Prefer targets closer to center of view and closer in distance
		var sc := ang * 0.8 + dist * 0.45
		if sc < best_score:
			best_score = sc
			best = h3
	return best


func _has_los_to(target: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(_camera.global_position, target.global_position + Vector3(0, 1.25, 0))
	q.collision_mask = 1 # World walls
	return space.intersect_ray(q).is_empty()


func _trigger_footstep(is_sprint: bool, is_crouch: bool) -> void:
	var surface := "concrete"
	if _floor_ray.is_colliding():
		var col := _floor_ray.get_collider()
		if col is Node and col.has_meta("surface"):
			surface = str(col.get_meta("surface"))
	AudioManager.play_footstep(surface, global_position, is_sprint, is_crouch)


func _update_interact_prompt() -> void:
	var found: Node = null
	if _interact_ray.is_colliding():
		var c := _interact_ray.get_collider()
		if c is Node:
			if c.has_method("interact"):
				found = c
			elif c.get_parent() and c.get_parent().has_method("interact"):
				found = c.get_parent()
	if found != _current_interactable:
		_current_interactable = found
		GameManager.interact_prompt_changed.emit(found.get_prompt() if (found != null and found.has_method("get_prompt")) else "")


func _on_weapon_fired(recoil_p: float, _recoil_y: float) -> void:
	if not is_instance_valid(_lock_target):
		_pitch = clampf(_pitch + recoil_p * 0.45, deg_to_rad(-65.0), deg_to_rad(65.0))
	_camera_recoil_pitch += recoil_p * 0.55


func _on_player_damaged(_hp: float, _max_hp: float, _from_pos: Vector3) -> void:
	_regen_delay = 3.5
	_damage_punch = Vector3(randf_range(-0.04, 0.04), 0.0, randf_range(-0.08, 0.08))


func _on_player_died() -> void:
	_is_dead = true
	GameManager.locked_target = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
