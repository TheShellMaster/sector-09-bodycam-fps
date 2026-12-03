extends Node3D
## Modern Warfare Weapon System:
## [1] M4A1 Carbine (Full-Auto / Semi, real rifle.scn + skeletal fire/reload anims, real gunfire WAV)
## [2] M9 Tactical Sidearm (Fast semi-auto backup, real recorded M9 gunshot OGG)
## [G] M67 Frag Grenades (Physical throwable grenades with blast shockwave)

const ProjectileScript = preload("res://scripts/weapons/ballistic_projectile.gd")
const ShellScript = preload("res://scripts/weapons/shell_casing.gd")
const GrenadeScript = preload("res://scripts/weapons/frag_grenade.gd")

const RIFLE_SCN := "res://assets/real/baked/rifle.scn"
const RIFLE_ANIM_LIB := "res://assets/real/anim_libs/rifle_anims.res"

static var _rifle_lib_cache: AnimationLibrary = null

signal fired(recoil_pitch: float, recoil_yaw: float)

# Active weapon state (0 = M4A1 Rifle, 1 = M9 Pistol)
var weapon_slot: int = 0
var weapons: Array[Dictionary] = [
	{
		"name": "M4A1 CARBINE",
		"mag_cap": 30,
		"in_mag": 30,
		"reserve": 150,
		"fire_rate": 0.095,
		"full_auto": true,
		"damage": 40.0,
		"vel": 320.0,
		"reload_time": 1.65,
		"sfx": "shot_outdoor",
		"recoil": 1.0,
	},
	{
		"name": "M9 TACTICAL",
		"mag_cap": 15,
		"in_mag": 15,
		"reserve": 60,
		"fire_rate": 0.16,
		"full_auto": false,
		"damage": 34.0,
		"vel": 260.0,
		"reload_time": 1.25,
		"sfx": "real_pistol_shot",
		"recoil": 0.65,
	},
]
var grenades_left: int = 3

var is_reloading: bool = false
var is_aiming: bool = false
var flashlight_on: bool = false
var laser_on: bool = false
var crosshair_bloom: float = 0.0

var _fire_cooldown: float = 0.0
var _reload_timer: float = 0.0
var _grenade_cooldown: float = 0.0
var _draw_anim: float = 1.0
var _recoil_offset: Vector3 = Vector3.ZERO
var _recoil_rot: Vector3 = Vector3.ZERO
var _sway_offset: Vector2 = Vector2.ZERO
var _bob_phase: float = 0.0
var _muzzle_flash_timer: float = 0.0

var hip_pos: Vector3 = Vector3(0.22, -0.23, -0.36)
# Clean optical zoom: tuck rifle cleanly down-right so central optical sight has 100% unobstructed view!
var ads_pos: Vector3 = Vector3(0.22, -0.34, -0.28)
var sprint_pos: Vector3 = Vector3(0.16, -0.31, -0.30)

var _weapon_pivot: Node3D
var _rifle_node: Node3D
var _pistol_node: Node3D
var _rifle_ap: AnimationPlayer
var _muzzle_point: Marker3D
var _ejection_port: Marker3D
var _flashlight: SpotLight3D
var _muzzle_light: OmniLight3D
var _muzzle_flash_mesh: MeshInstance3D
var _owner_player: Node3D


func setup(player_node: Node3D) -> void:
	_owner_player = player_node


func _ready() -> void:
	position = hip_pos
	_build_weapons()
	_emit_ammo_hud()


func _build_weapons() -> void:
	_weapon_pivot = Node3D.new()
	add_child(_weapon_pivot)

	# 1. Real baked M4A1 Rifle (cleanly framed in lower-right FPS shoulder pocket)
	_rifle_node = Node3D.new()
	_weapon_pivot.add_child(_rifle_node)
	var vm_basis := Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)).scaled(Vector3(0.74, 0.74, 0.74))
	if ResourceLoader.exists(RIFLE_SCN):
		var r_scn := load(RIFLE_SCN) as PackedScene
		if r_scn:
			var inst := r_scn.instantiate() as Node3D
			if inst:
				inst.transform = Transform3D(vm_basis, Vector3(0.0, 0.02, -0.08))
				_rifle_node.add_child(inst)
				_rifle_ap = inst.get_node_or_null("AnimationPlayer") as AnimationPlayer
				if not _rifle_ap:
					_rifle_ap = AnimationPlayer.new()
					inst.add_child(_rifle_ap)
				if _rifle_lib_cache == null and ResourceLoader.exists(RIFLE_ANIM_LIB):
					_rifle_lib_cache = load(RIFLE_ANIM_LIB) as AnimationLibrary
				if _rifle_lib_cache and not _rifle_lib_cache.get_animation_list().is_empty():
					if _rifle_ap.has_animation_library("w"):
						_rifle_ap.remove_animation_library("w")
					_rifle_ap.add_animation_library("w", _rifle_lib_cache)
					if _rifle_ap.has_animation("w/idle"):
						_rifle_ap.play("w/idle")
	_build_rifle_hands(_rifle_node)

	# 2. Clean Tactical M9 Sidearm (slot 2)
	_pistol_node = Node3D.new()
	_pistol_node.visible = false
	_weapon_pivot.add_child(_pistol_node)
	var gun_mat := StandardMaterial3D.new()
	gun_mat.albedo_color = Color(0.14, 0.15, 0.17)
	gun_mat.metallic = 0.8
	gun_mat.roughness = 0.34
	var grip_mat := StandardMaterial3D.new()
	grip_mat.albedo_color = Color(0.08, 0.09, 0.10)
	grip_mat.roughness = 0.78
	_add_box(_pistol_node, Vector3(0.036, 0.044, 0.24), Vector3(0, 0.04, -0.06), gun_mat)
	var pgrip := _add_box(_pistol_node, Vector3(0.032, 0.11, 0.046), Vector3(0, -0.03, 0.03), grip_mat)
	pgrip.rotation_degrees.x = -18.0
	# Glowing green tritium front sight
	var fsight := _add_box(_pistol_node, Vector3(0.005, 0.008, 0.006), Vector3(0, 0.066, -0.165), StandardMaterial3D.new())
	(fsight.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(fsight.material_override as StandardMaterial3D).albedo_color = Color(0.2, 1.0, 0.35)
	_build_pistol_hands(_pistol_node)

	_muzzle_point = Marker3D.new()
	_muzzle_point.position = Vector3(0.0, 0.05, -0.68)
	_weapon_pivot.add_child(_muzzle_point)

	_ejection_port = Marker3D.new()
	_ejection_port.position = Vector3(0.04, 0.05, -0.10)
	_weapon_pivot.add_child(_ejection_port)

	_flashlight = SpotLight3D.new()
	_flashlight.position = Vector3(-0.04, 0.04, -0.42)
	_flashlight.light_color = Color(0.96, 0.98, 1.0)
	_flashlight.light_energy = 5.5
	_flashlight.spot_range = 34.0
	_flashlight.spot_angle = 32.0
	_flashlight.shadow_enabled = false
	_flashlight.visible = false
	_weapon_pivot.add_child(_flashlight)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.position = _muzzle_point.position + Vector3(0, 0, -0.05)
	_muzzle_light.light_color = Color(1.0, 0.78, 0.38)
	_muzzle_light.light_energy = 2.5
	_muzzle_light.omni_range = 8.0
	_muzzle_light.visible = false # Only enabled during the 40ms shot flash!
	_weapon_pivot.add_child(_muzzle_light)

	_muzzle_flash_mesh = MeshInstance3D.new()
	var fquad := QuadMesh.new()
	fquad.size = Vector2(0.38, 0.38)
	_muzzle_flash_mesh.mesh = fquad
	_muzzle_flash_mesh.position = _muzzle_point.position + Vector3(0, 0, -0.05)
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.92, 0.75, 1.0)
	if ResourceLoader.exists("res://assets/muzzle_flash.png"):
		fmat.albedo_texture = load("res://assets/muzzle_flash.png")
		fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_muzzle_flash_mesh.material_override = fmat
	_muzzle_flash_mesh.visible = false
	_weapon_pivot.add_child(_muzzle_flash_mesh)


func _create_hand_materials() -> Dictionary:
	var glove_mat := StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.14, 0.14, 0.13)
	glove_mat.roughness = 0.76
	var kevlar_mat := StandardMaterial3D.new()
	kevlar_mat.albedo_color = Color(0.22, 0.21, 0.19)
	kevlar_mat.roughness = 0.45
	kevlar_mat.metallic = 0.18
	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color(0.70, 0.54, 0.43)
	skin_mat.roughness = 0.72
	var sleeve_mat := StandardMaterial3D.new()
	sleeve_mat.albedo_color = Color(0.76, 0.88, 0.68)
	sleeve_mat.roughness = 0.86
	var camo_p := "res://assets/real/fps_combat/enemy/soldier_npc/textures/British_Soldier2_Packed1_Diffuse.png"
	if ResourceLoader.exists(camo_p):
		sleeve_mat.albedo_texture = load(camo_p)
	var strap_mat := StandardMaterial3D.new()
	strap_mat.albedo_color = Color(0.19, 0.20, 0.16)
	strap_mat.roughness = 0.85
	return {"glove": glove_mat, "kevlar": kevlar_mat, "skin": skin_mat, "sleeve": sleeve_mat, "strap": strap_mat}


func _add_capsule(parent: Node3D, r: float, h: float, pos: Vector3, rot_deg: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 8
	cm.rings = 2
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, rot_deg: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_rifle_hands(parent: Node3D) -> void:
	var m: Dictionary = _create_hand_materials()
	# Right trigger hand gripping M4A1 pistol grip + camo forearm sleeve
	var rh := Node3D.new()
	rh.position = Vector3(0.012, -0.055, -0.015)
	parent.add_child(rh)
	_add_capsule(rh, 0.024, 0.088, Vector3(0.014, 0.005, 0.018), Vector3(72, -12, 0), m["glove"])
	_add_box(rh, Vector3(0.014, 0.036, 0.052), Vector3(0.025, 0.014, 0.010), m["kevlar"])
	for fi in range(3):
		var yoff := -0.012 * float(fi)
		_add_capsule(rh, 0.0085, 0.044, Vector3(-0.008, yoff, -0.018), Vector3(0, 12, 86), m["glove"])
	_add_capsule(rh, 0.009, 0.046, Vector3(-0.012, 0.026, -0.006), Vector3(58, 22, 0), m["glove"])
	_add_cyl(rh, 0.030, 0.034, 0.045, Vector3(0.028, -0.028, 0.072), Vector3(68, -22, 0), m["strap"])
	_add_cyl(rh, 0.040, 0.052, 0.34, Vector3(0.105, -0.105, 0.225), Vector3(66, -24, 0), m["sleeve"])

	# Left support hand cradling the forward handguard + angled camo forearm
	var lh := Node3D.new()
	lh.position = Vector3(-0.015, -0.018, -0.26)
	parent.add_child(lh)
	_add_capsule(lh, 0.024, 0.085, Vector3(-0.022, -0.012, 0.010), Vector3(78, 32, 0), m["glove"])
	_add_box(lh, Vector3(0.012, 0.034, 0.048), Vector3(-0.034, -0.008, 0.008), m["kevlar"])
	for fi in range(4):
		var zoff := -0.014 * float(fi) + 0.018
		_add_capsule(lh, 0.0082, 0.045, Vector3(0.008, -0.024, zoff), Vector3(0, 0, 82), m["glove"])
	_add_capsule(lh, 0.009, 0.045, Vector3(-0.014, 0.022, -0.005), Vector3(84, -18, 0), m["glove"])
	_add_cyl(lh, 0.030, 0.034, 0.045, Vector3(-0.055, -0.035, 0.068), Vector3(72, 42, 0), m["strap"])
	_add_cyl(lh, 0.040, 0.052, 0.34, Vector3(-0.185, -0.115, 0.195), Vector3(70, 46, 0), m["sleeve"])


func _build_pistol_hands(parent: Node3D) -> void:
	var m: Dictionary = _create_hand_materials()
	var rh := Node3D.new()
	rh.position = Vector3(0.010, -0.025, 0.025)
	parent.add_child(rh)
	_add_capsule(rh, 0.022, 0.082, Vector3(0.012, 0.0, 0.012), Vector3(72, -10, 0), m["glove"])
	for fi in range(3):
		_add_capsule(rh, 0.008, 0.040, Vector3(-0.006, -0.012 * float(fi), -0.014), Vector3(0, 10, 86), m["glove"])
	_add_cyl(rh, 0.036, 0.048, 0.32, Vector3(0.09, -0.095, 0.21), Vector3(68, -22, 0), m["sleeve"])


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func switch_weapon(slot: int) -> void:
	if slot < 0 or slot >= weapons.size() or slot == weapon_slot:
		return
	is_reloading = false
	weapon_slot = slot
	_rifle_node.visible = (slot == 0)
	_pistol_node.visible = (slot == 1)
	_muzzle_point.position = Vector3(0.0, 0.05, -0.68) if slot == 0 else Vector3(0.0, 0.04, -0.22)
	_draw_anim = 1.0
	AudioManager.play_2d("flashlight_click", -8.0, 0.1)
	_emit_ammo_hud()


func throw_grenade() -> void:
	if _grenade_cooldown > 0.0 or grenades_left <= 0:
		return
	var cam := get_viewport().get_camera_3d()
	var root := get_tree().current_scene
	if cam == null or root == null:
		return
	grenades_left -= 1
	_grenade_cooldown = 1.1
	_draw_anim = 0.65

	var g := RigidBody3D.new()
	g.set_script(GrenadeScript)
	root.add_child(g)
	var fwd := -cam.global_transform.basis.z
	g.global_position = cam.global_position + fwd * 0.65 + Vector3(0, -0.1, 0)
	g.linear_velocity = fwd * 17.5 + Vector3(0, 4.2, 0)
	g.angular_velocity = Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))
	AudioManager.play_2d("dry_fire", -6.0, 0.12)
	GameManager.log_event("GRENADE LANCÉE !", "WARN")
	_emit_ammo_hud()


func resupply_all() -> void:
	weapons[0]["reserve"] = 180
	weapons[1]["reserve"] = 75
	grenades_left = 3
	_emit_ammo_hud()


func add_look_sway(mouse_rel: Vector2) -> void:
	var mult := 0.25 if is_aiming else 1.0
	_sway_offset.x = clampf(_sway_offset.x - mouse_rel.x * 0.00045 * mult, -0.045, 0.045)
	_sway_offset.y = clampf(_sway_offset.y + mouse_rel.y * 0.00038 * mult, -0.035, 0.035)


func update_weapon(delta: float, move_speed: float, is_sprinting: bool, is_crouching: bool, _bpm: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	_grenade_cooldown = maxf(0.0, _grenade_cooldown - delta)
	_draw_anim = maxf(0.0, _draw_anim - delta * 3.0)
	crosshair_bloom = lerpf(crosshair_bloom, clampf(move_speed / 5.5, 0.0, 1.0) * (0.4 if is_crouching else 0.8), delta * 10.0)

	if is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			is_reloading = false
			var w: Dictionary = weapons[weapon_slot]
			var need: int = int(w["mag_cap"]) - int(w["in_mag"])
			var take: int = mini(need, int(w["reserve"]))
			w["in_mag"] = int(w["in_mag"]) + take
			w["reserve"] = int(w["reserve"]) - take
			_emit_ammo_hud()

	if _muzzle_flash_timer > 0.0:
		_muzzle_flash_timer -= delta
		if _muzzle_flash_timer <= 0.0:
			_muzzle_light.visible = false
			_muzzle_flash_mesh.visible = false

	_recoil_offset = _recoil_offset.lerp(Vector3.ZERO, delta * 15.0)
	_recoil_rot = _recoil_rot.lerp(Vector3.ZERO, delta * 13.0)
	_sway_offset = _sway_offset.lerp(Vector2.ZERO, delta * 9.5)

	var bob := Vector3.ZERO
	if move_speed > 0.35:
		_bob_phase += delta * (12.0 if is_sprinting else 8.2)
		var bamp := (0.0025 if is_aiming else 0.013) * clampf(move_speed / 4.5, 0.25, 1.35)
		bob = Vector3(cos(_bob_phase) * bamp, absf(sin(_bob_phase)) * bamp * 1.1, 0.0)

	var target_pos: Vector3 = hip_pos if weapon_slot == 0 else Vector3(0.18, -0.18, -0.36)
	var target_rot: Vector3 = Vector3(0.0, 0.0, -_sway_offset.x * 1.5)
	if is_reloading:
		target_pos = Vector3(0.12, -0.34, -0.34)
		target_rot = Vector3(0.28, 0.35, -0.52)
	elif is_sprinting and not is_aiming:
		target_pos = sprint_pos
		target_rot = Vector3(-0.20, 0.45, 0.25)
	elif is_aiming:
		target_pos = ads_pos if weapon_slot == 0 else Vector3(0.0, -0.105, -0.26)
		target_rot = Vector3(0.0, 0.0, -_sway_offset.x * 0.4)

	if _draw_anim > 0.0:
		var d := _draw_anim * _draw_anim
		target_pos += Vector3(0.0, -0.26 * d, 0.10 * d)
		target_rot += Vector3(-0.48 * d, 0.18 * d, 0.0)

	position = position.lerp(target_pos + _recoil_offset + bob + Vector3(_sway_offset.x, _sway_offset.y, 0.0), delta * 16.0)
	rotation = rotation.lerp(target_rot + _recoil_rot, delta * 16.0)
	_flashlight.visible = flashlight_on


func try_fire(wants_fire_just_pressed: bool, wants_fire_held: bool) -> void:
	if is_reloading or _draw_anim > 0.35 or _fire_cooldown > 0.0:
		return
	var w: Dictionary = weapons[weapon_slot]
	var should_shoot: bool = wants_fire_held if bool(w["full_auto"]) else wants_fire_just_pressed
	if not should_shoot:
		return
	if int(w["in_mag"]) <= 0:
		if int(w["reserve"]) > 0:
			start_reload()
		elif wants_fire_just_pressed:
			AudioManager.play_2d("dry_fire", -6.0, 0.06, &"SFX_Outdoor")
			_fire_cooldown = 0.22
		return
	_execute_shot(w)


func _execute_shot(w: Dictionary) -> void:
	w["in_mag"] = int(w["in_mag"]) - 1
	_fire_cooldown = float(w["fire_rate"])
	crosshair_bloom = minf(1.8, crosshair_bloom + 0.42)

	if weapon_slot == 0 and _rifle_ap and _rifle_ap.has_animation("w/fire"):
		_rifle_ap.stop()
		_rifle_ap.play("w/fire", 0.02)

	var cam := get_viewport().get_camera_3d()
	var dir: Vector3 = -_muzzle_point.global_transform.basis.z
	if is_instance_valid(GameManager.locked_target) and GameManager.auto_aim_enabled:
		# GTA San Andreas Auto-Aim: bullets converge cleanly onto the locked enemy!
		var aim_pt := GameManager.locked_target.global_position + Vector3(0.0, 1.25, 0.0)
		dir = (aim_pt - _muzzle_point.global_position).normalized()
	elif cam != null:
		var cam_from: Vector3 = cam.global_position
		var cam_fwd: Vector3 = -cam.global_transform.basis.z
		var aim_target: Vector3 = cam_from + cam_fwd * 120.0
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(cam_from + cam_fwd * 0.35, aim_target)
		q.collision_mask = 1 | (1 << 2) | (1 << 3)
		q.collide_with_areas = true
		var h := space.intersect_ray(q)
		if not h.is_empty():
			aim_target = h["position"]
		dir = (aim_target - _muzzle_point.global_position).normalized()
	var spread := 0.001 if (is_aiming or is_instance_valid(GameManager.locked_target)) else 0.006
	dir = (dir + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()

	var root := get_tree().current_scene
	if root:
		var proj := Node3D.new()
		proj.set_script(ProjectileScript)
		root.add_child(proj)
		proj.setup(_muzzle_point.global_position, dir, float(w["vel"]), float(w["damage"]), _owner_player, "player")

		var shell := RigidBody3D.new()
		shell.set_script(ShellScript)
		root.add_child(shell)
		shell.global_position = _ejection_port.global_position
		shell.linear_velocity = _ejection_port.global_transform.basis.x * randf_range(1.6, 2.4) + Vector3.UP * randf_range(0.8, 1.3)
		shell.angular_velocity = Vector3(randf_range(-16, 16), randf_range(-16, 16), randf_range(-16, 16))

	var rm := (0.55 if is_aiming else 1.0) * float(w["recoil"])
	_recoil_offset += Vector3(randf_range(-0.004, 0.004), 0.005, 0.042) * rm
	_recoil_rot += Vector3(randf_range(0.045, 0.075), randf_range(-0.015, 0.015), randf_range(-0.02, 0.02)) * rm

	if GameManager.graphics_preset >= 1:
		_muzzle_light.visible = true
	_muzzle_flash_mesh.visible = true
	_muzzle_flash_mesh.rotation.z = randf() * TAU
	_muzzle_flash_timer = 0.045

	var sfx_key: String = str(w["sfx"])
	if weapon_slot == 0 and GameManager.player_indoors:
		sfx_key = "shot_indoor"
	AudioManager.play_3d(sfx_key, _muzzle_point.global_position, -2.0, 0.05, 90.0)
	GameManager.emit_noise(global_position, 55.0, "gunshot")

	if GameManager.hud and GameManager.hud.has_method("trigger_shutter_flash"):
		GameManager.hud.trigger_shutter_flash(0.35)

	fired.emit(randf_range(0.011, 0.019) * rm, randf_range(-0.007, 0.007) * rm)
	_emit_ammo_hud()


func start_reload() -> void:
	var w: Dictionary = weapons[weapon_slot]
	if is_reloading or int(w["in_mag"]) >= int(w["mag_cap"]) or int(w["reserve"]) <= 0:
		return
	is_reloading = true
	_reload_timer = float(w["reload_time"])
	if weapon_slot == 0 and _rifle_ap and _rifle_ap.has_animation("w/reload"):
		var anim_r := _rifle_ap.get_animation("w/reload")
		if anim_r:
			_rifle_ap.speed_scale = maxf(anim_r.length / _reload_timer, 0.5)
		_rifle_ap.play("w/reload", 0.08)
	AudioManager.play_2d("weapon_reload", -5.0, 0.03, &"SFX_Outdoor")
	GameManager.mag_status_displayed.emit("RECHARGEMENT...")


func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	GameManager.player_flashlight_on = flashlight_on
	AudioManager.play_2d("flashlight_click", -8.0, 0.05)


func toggle_laser() -> void:
	laser_on = not laser_on
	GameManager.player_laser_on = laser_on
	AudioManager.play_2d("flashlight_click", -10.0, 0.08)


func toggle_fire_mode() -> void:
	var w: Dictionary = weapons[weapon_slot]
	if weapon_slot == 0:
		w["full_auto"] = not bool(w["full_auto"])
		AudioManager.play_2d("dry_fire", -10.0, 0.08)
		_emit_ammo_hud()


func get_reload_progress() -> float:
	if not is_reloading:
		return 0.0
	var dur: float = maxf(float(weapons[weapon_slot]["reload_time"]), 0.1)
	return clampf(1.0 - (_reload_timer / dur), 0.0, 1.0)


func check_magazine() -> void:
	_emit_ammo_hud()


func _emit_ammo_hud() -> void:
	var w: Dictionary = weapons[weapon_slot]
	var mode := "AUTO" if bool(w["full_auto"]) else "SEMI"
	GameManager.ammo_updated.emit(int(w["in_mag"]), int(w["mag_cap"]), int(w["reserve"]), str(w["name"]), mode, grenades_left)
