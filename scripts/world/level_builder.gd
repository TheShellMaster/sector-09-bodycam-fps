extends Node3D
## Modern Warfare Multi-Map Level Builder (3 Iconic Warzone Operations)
## Engineered for 50-60 FPS on Linux OpenGL (Intel HD & dedicated GPUs):
## Real Poly Haven 512px PBR textures, multi-story ruined urban architecture with
## real window openings, rising battle smoke plumes, explodable red fuel barrels,
## Allied Squadmates fighting beside you, and rigged Mixamo Enemy Soldiers.

const InteractableScript = preload("res://scripts/world/interactable.gd")
const AIScript = preload("res://scripts/ai/tactical_ai.gd")
const BarrelScript = preload("res://scripts/world/explosive_barrel.gd")

var _mats: Dictionary = {}
var _weather: Node3D
var player_spawn: Vector3 = Vector3(0.0, 0.2, 26.0)
var player_spawn_yaw: float = 0.0


func build_level(level_idx: int, weather_node: Node3D) -> void:
	_weather = weather_node
	_init_pbr_materials()

	match level_idx:
		0:
			GameManager.weather_preset = GameManager.WeatherPreset.DAWN_CLEAR
			_build_op1_crossfire()
		1:
			GameManager.weather_preset = GameManager.WeatherPreset.OVERCAST_DUSK
			_build_op2_crash_site()
		_:
			GameManager.weather_preset = GameManager.WeatherPreset.RAIN_STORM
			_build_op3_compound()

	GameManager.notify_settings_changed()


func _init_pbr_materials() -> void:
	_mats["asphalt"] = _load_pbr("asphalt", "asphalt_wet", Vector3(18, 18, 1), Color(0.85, 0.82, 0.78), 0.05)
	var road := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/road_warzone.jpg"):
		road.albedo_texture = load("res://assets/road_warzone.jpg")
	else:
		road.albedo_color = Color(0.24, 0.24, 0.23)
	var road_n := _first_existing(["res://assets/real/textures/asphalt_normal.jpg", "res://assets/textures/asphalt_wet_normal.png"])
	if not road_n.is_empty():
		road.normal_enabled = true
		road.normal_texture = load(road_n)
		road.normal_scale = 0.85
	road.uv1_scale = Vector3(1, 5, 1)
	road.roughness = 0.82
	_mats["road"] = road

	_mats["concrete"] = _load_pbr("concrete", "concrete_wall", Vector3(3, 2, 1), Color(0.96, 0.92, 0.85), 0.0)
	_mats["curb"] = _load_pbr("concrete", "concrete_wall", Vector3(1, 4, 1), Color(0.78, 0.76, 0.72), 0.0)
	_mats["sand_wall"] = _load_pbr("concrete", "concrete_wall", Vector3(4, 2, 1), Color(0.92, 0.83, 0.68), 0.0)
	_mats["brick"] = _load_pbr("brick", "brick_industrial", Vector3(5, 3, 1), Color(0.95, 0.86, 0.78), 0.0)
	_mats["metal"] = _load_pbr("metal", "rusty_metal", Vector3(2, 2, 1), Color(0.75, 0.78, 0.80), 0.65)
	_mats["wood"] = _load_pbr("wood", "wood_crate", Vector3(1, 1, 1), Color(0.90, 0.84, 0.74), 0.0)
	_mats["floor"] = _load_pbr("floor", "warehouse_floor", Vector3(10, 10, 1), Color(0.88, 0.84, 0.78), 0.05)

	var sandbag := StandardMaterial3D.new()
	sandbag.albedo_color = Color(0.62, 0.54, 0.40)
	sandbag.roughness = 0.94
	var sb_n := _first_existing(["res://assets/real/textures/concrete_normal.jpg", "res://assets/textures/concrete_wall_normal.png"])
	if not sb_n.is_empty():
		sandbag.normal_enabled = true
		sandbag.normal_texture = load(sb_n)
		sandbag.normal_scale = 0.55
	sandbag.uv1_scale = Vector3(2, 2, 1)
	_mats["sandbag"] = sandbag

	var dark_steel := StandardMaterial3D.new()
	dark_steel.albedo_color = Color(0.18, 0.19, 0.21)
	dark_steel.metallic = 0.75
	dark_steel.roughness = 0.42
	_mats["dark_steel"] = dark_steel

	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.09, 0.09, 0.10)
	rubber.roughness = 0.92
	_mats["rubber"] = rubber

	var hazard_red := StandardMaterial3D.new()
	hazard_red.albedo_color = Color(0.75, 0.16, 0.12)
	hazard_red.roughness = 0.68
	_mats["hazard_red"] = hazard_red

	var hazard_white := StandardMaterial3D.new()
	hazard_white.albedo_color = Color(0.88, 0.86, 0.82)
	hazard_white.roughness = 0.68
	_mats["hazard_white"] = hazard_white

	var skyline := StandardMaterial3D.new()
	skyline.albedo_color = Color(0.50, 0.47, 0.43)
	skyline.roughness = 0.92
	_mats["skyline"] = skyline

	var skyline_dark := StandardMaterial3D.new()
	skyline_dark.albedo_color = Color(0.36, 0.36, 0.38)
	skyline_dark.roughness = 0.95
	_mats["skyline_dark"] = skyline_dark

	var window_glass := StandardMaterial3D.new()
	window_glass.albedo_color = Color(0.07, 0.10, 0.14)
	window_glass.metallic = 0.55
	window_glass.roughness = 0.14
	_mats["window_glass"] = window_glass

	var mil_olive := StandardMaterial3D.new()
	mil_olive.albedo_color = Color(0.28, 0.34, 0.24)
	mil_olive.metallic = 0.25
	mil_olive.roughness = 0.62
	_mats["mil_olive"] = mil_olive


func _first_existing(paths: Array[String]) -> String:
	for p in paths:
		if ResourceLoader.exists(p):
			return p
	return ""


func _load_pbr(real_key: String, fallback_prefix: String, uv_scale: Vector3, tint: Color, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.uv1_scale = uv_scale
	mat.albedo_color = tint
	mat.metallic = metallic
	mat.roughness = 0.78
	var real_base := "res://assets/real/textures/" + real_key
	var fb_base := "res://assets/textures/" + fallback_prefix
	var alb := _first_existing([real_base + "_albedo.jpg", real_base + "_albedo.png", fb_base + "_albedo.png"])
	if not alb.is_empty():
		mat.albedo_texture = load(alb)
	var nor := _first_existing([real_base + "_normal.jpg", real_base + "_normal.png", fb_base + "_normal.png"])
	if not nor.is_empty():
		mat.normal_enabled = true
		mat.normal_texture = load(nor)
		mat.normal_scale = 1.05
	return mat


# ============================================================================
# OP. 01 // CROSSFIRE — SUNLIT URBAN WARZONE AVENUE (CoD4 Modern Warfare Style)
# ============================================================================
func _build_op1_crossfire() -> void:
	player_spawn = Vector3(0.0, 0.2, 27.0)
	player_spawn_yaw = 0.0

	# Main marked warzone avenue asphalt + raised curbs + flanking sidewalks
	_add_box(Vector3(24, 0.6, 72), Vector3(0, -0.3, 0), _mats["road"], "concrete", 0.0, false)
	_add_box(Vector3(20, 0.18, 72), Vector3(-22, 0.09, 0), _mats["concrete"], "concrete", 0.0, false)
	_add_box(Vector3(20, 0.18, 72), Vector3(22, 0.09, 0), _mats["concrete"], "concrete", 0.0, false)
	_add_box(Vector3(0.35, 0.22, 72), Vector3(-12.0, 0.11, 0), _mats["curb"], "concrete", 0.0, false)
	_add_box(Vector3(0.35, 0.22, 72), Vector3(12.0, 0.11, 0), _mats["curb"], "concrete", 0.0, false)

	# Perimeter walls
	_add_box(Vector3(64, 5.5, 0.8), Vector3(0, 2.75, 35.5), _mats["sand_wall"], "concrete")
	_add_box(Vector3(64, 5.5, 0.8), Vector3(0, 2.75, -35.5), _mats["sand_wall"], "concrete")
	_add_box(Vector3(0.8, 5.5, 72), Vector3(-31.5, 2.75, 0), _mats["sand_wall"], "concrete")
	_add_box(Vector3(0.8, 5.5, 72), Vector3(31.5, 2.75, 0), _mats["sand_wall"], "concrete")

	_add_distant_skyline()
	_add_street_infrastructure()

	# Ruined 2-story Urban Buildings flanking the avenue (real doorway & window silhouettes!)
	_add_warzone_building(Vector3(-21.0, 0.16, 14.0), 10.0, 12.0, 8.2, _mats["sand_wall"])
	_add_warzone_building(Vector3(21.0, 0.16, 12.0), 10.0, 14.0, 7.6, _mats["brick"])
	_add_warzone_building(Vector3(-21.0, 0.16, -6.0), 10.0, 14.0, 9.0, _mats["brick"])
	_add_warzone_building(Vector3(21.0, 0.16, -9.0), 10.0, 13.0, 8.4, _mats["sand_wall"])

	# North Enemy Command Building (Objective ALPHA inside!)
	_add_box(Vector3(18.0, 0.16, 12.0), Vector3(0, 0.08, -26.0), _mats["floor"], "concrete")
	_add_box(Vector3(18.0, 5.2, 0.5), Vector3(0, 2.6, -32.0), _mats["concrete"], "concrete")
	_add_box(Vector3(0.5, 5.2, 12.0), Vector3(-9.0, 2.6, -26.0), _mats["concrete"], "concrete")
	_add_box(Vector3(0.5, 5.2, 12.0), Vector3(9.0, 2.6, -26.0), _mats["concrete"], "concrete")
	_add_box(Vector3(6.0, 5.2, 0.5), Vector3(-6.0, 2.6, -20.0), _mats["concrete"], "concrete")
	_add_box(Vector3(6.0, 5.2, 0.5), Vector3(6.0, 2.6, -20.0), _mats["concrete"], "concrete")
	_add_box(Vector3(18.6, 0.35, 12.6), Vector3(0, 5.3, -26.0), _mats["concrete"], "concrete")

	# Street Cover: Jersey Concrete Barriers, Stacked Sandbag Bunkers, Destroyed Armored Humvee & Wooden Crates
	_add_sandbag_cover(Vector3(-4.5, 0, 19.0), 12.0)
	_add_wooden_crate_prop(Vector3(-6.3, 0, 18.8), 18.0)
	_add_sandbag_cover(Vector3(5.0, 0, 18.0), -10.0)
	_add_wooden_crate_prop(Vector3(6.8, 0, 17.6), -24.0)
	_add_street_barrier(Vector3(-2.5, 0, 9.0), 8.0)
	_add_street_barrier(Vector3(6.5, 0, 6.0), -14.0)
	_add_military_truck_wreck(Vector3(-6.0, 0, -2.5), 24.0)
	_add_street_barrier(Vector3(4.5, 0, -7.0), -8.0)
	_add_sandbag_cover(Vector3(-3.5, 0, -14.5), 5.0)
	_add_sandbag_cover(Vector3(5.5, 0, -15.0), -6.0)

	# Explodable Red Fuel Barrels placed right beside enemy firing positions!
	_add_explosive_barrel(Vector3(6.8, 0, 4.2))
	_add_explosive_barrel(Vector3(-4.2, 0, -4.5))
	_add_explosive_barrel(Vector3(3.8, 0, -13.5))
	_add_explosive_barrel(Vector3(-5.0, 0, -23.0))

	# Rising Battlefield Smoke Plumes in sky for dramatic Modern Warfare atmosphere!
	_add_smoke_plume(Vector3(-6.0, 2.1, -2.5))
	_add_smoke_plume(Vector3(18.0, 7.6, -12.0))

	# Resupply & Objective ALPHA
	_add_ammo_crate(Vector3(-3.5, 0.0, 24.5))
	_add_intel_objective(Vector3(0.0, 0.16, -28.0))

	# 1 Allied Wingman + 4 Active Enemy Soldiers (keeps skinned vertex budget blazing fast on Intel HD!)
	_spawn_soldier(Vector3(-3.0, 0.2, 22.8), [], true)

	_spawn_soldier(Vector3(5.5, 0.2, 4.5), [Vector3(5.5, 0.2, 4.5), Vector3(-2.0, 0.2, 5.5)], false)
	_spawn_soldier(Vector3(-5.0, 0.2, -5.5), [Vector3(-5.0, 0.2, -5.5), Vector3(3.0, 0.2, -6.5)], false)
	_spawn_soldier(Vector3(5.5, 0.2, -13.5), [Vector3(5.5, 0.2, -13.5), Vector3(-2.5, 0.2, -13.5)], false)
	_spawn_soldier(Vector3(0.0, 0.2, -25.0), [Vector3(-4.0, 0.2, -25.0), Vector3(4.0, 0.2, -25.0)], false)


# ============================================================================
# OP. 02 // CRASH SITE — GOLDEN SUNSET DOWNED CHOPPER PLAZA
# ============================================================================
func _build_op2_crash_site() -> void:
	player_spawn = Vector3(0.0, 0.2, 28.0)
	player_spawn_yaw = 0.0

	_add_box(Vector3(70, 0.6, 70), Vector3(0, -0.3, 0), _mats["asphalt"], "concrete", 0.0, false)
	_add_box(Vector3(70, 5.0, 0.8), Vector3(0, 2.5, 34.5), _mats["sand_wall"], "concrete")
	_add_box(Vector3(70, 5.0, 0.8), Vector3(0, 2.5, -34.5), _mats["sand_wall"], "concrete")
	_add_box(Vector3(0.8, 5.0, 70), Vector3(-34.5, 2.5, 0), _mats["sand_wall"], "concrete")
	_add_box(Vector3(0.8, 5.0, 70), Vector3(34.5, 2.5, 0), _mats["sand_wall"], "concrete")
	_add_distant_skyline()
	_add_street_infrastructure()

	# Iconic Downed Helicopter Wreck in center of plaza!
	_add_chopper_wreck(Vector3(0.0, 0.0, 0.0))
	_add_smoke_plume(Vector3(0.0, 2.2, 0.0))

	# Surrounding urban buildings & cover walls
	_add_warzone_building(Vector3(-23.0, 0, 12.0), 11.0, 12.0, 8.0, _mats["sand_wall"])
	_add_warzone_building(Vector3(23.0, 0, 10.0), 11.0, 12.0, 8.5, _mats["brick"])
	_add_warzone_building(Vector3(-22.0, 0, -14.0), 12.0, 13.0, 9.0, _mats["brick"])
	_add_warzone_building(Vector3(22.0, 0, -15.0), 12.0, 13.0, 8.0, _mats["sand_wall"])

	for p in [Vector3(-7, 0, 18), Vector3(7, 0, 16), Vector3(-11, 0, 2), Vector3(11, 0, -2), Vector3(-8, 0, -14), Vector3(8, 0, -16)]:
		_add_sandbag_cover(p, randf_range(-25, 25))
	for bp in [Vector3(-9, 0, 4), Vector3(9.5, 0, -3), Vector3(-5, 0, -15), Vector3(6, 0, -22)]:
		_add_explosive_barrel(bp)

	_add_ammo_crate(Vector3(3.5, 0, 24.5))
	_add_intel_objective(Vector3(0.0, 0.0, -26.0))

	# 1 Allied Wingman + 5 Hostiles
	_spawn_soldier(Vector3(-3.0, 0.2, 24.0), [], true)

	_spawn_soldier(Vector3(-9.5, 0.2, 5.0), [Vector3(-9.5, 0.2, 5.0), Vector3(-12.0, 0.2, -4.0)], false)
	_spawn_soldier(Vector3(10.0, 0.2, 2.0), [Vector3(10.0, 0.2, 2.0), Vector3(12.0, 0.2, -8.0)], false)
	_spawn_soldier(Vector3(-2.0, 0.2, -9.0), [Vector3(-6.0, 0.2, -9.0), Vector3(6.0, 0.2, -9.0)], false)
	_spawn_soldier(Vector3(8.0, 0.2, -17.0), [Vector3(8.0, 0.2, -17.0), Vector3(2.0, 0.2, -21.0)], false)
	_spawn_soldier(Vector3(0.0, 0.2, -26.0), [Vector3(-6.0, 0.2, -26.0), Vector3(6.0, 0.2, -26.0)], false)


# ============================================================================
# OP. 03 // COMPOUND — FORTIFIED MILITARY BASE ASSAULT
# ============================================================================
func _build_op3_compound() -> void:
	player_spawn = Vector3(0.0, 0.2, 28.0)
	player_spawn_yaw = 0.0

	_add_box(Vector3(68, 0.6, 72), Vector3(0, -0.3, 0), _mats["floor"], "concrete", 0.0, false)
	_add_box(Vector3(68, 6.0, 0.8), Vector3(0, 3.0, 35.5), _mats["concrete"], "concrete")
	_add_box(Vector3(68, 6.0, 0.8), Vector3(0, 3.0, -35.5), _mats["concrete"], "concrete")
	_add_box(Vector3(0.8, 6.0, 72), Vector3(-33.5, 3.0, 0), _mats["concrete"], "concrete")
	_add_box(Vector3(0.8, 6.0, 72), Vector3(33.5, 3.0, 0), _mats["concrete"], "concrete")
	_add_distant_skyline()

	# Fortified Outer Perimeter Wall with wide breach gap
	_add_box(Vector3(22, 4.2, 0.8), Vector3(-18, 2.1, 10.0), _mats["concrete"], "concrete")
	_add_box(Vector3(22, 4.2, 0.8), Vector3(18, 2.1, 10.0), _mats["concrete"], "concrete")

	# Military shipping containers & armored truck cover
	_add_box(Vector3(6.2, 2.8, 2.6), Vector3(-11.0, 1.4, -2.0), _mats["mil_olive"], "metal", 8.0)
	_add_box(Vector3(6.2, 2.8, 2.6), Vector3(11.0, 1.4, -3.5), _mats["metal"], "metal", -12.0)
	_add_box(Vector3(6.2, 2.8, 2.6), Vector3(0.0, 1.4, -10.5), _mats["mil_olive"], "metal", 0.0)
	_add_military_truck_wreck(Vector3(7.0, 0, 17.5), -18.0)
	_add_sandbag_cover(Vector3(-5.0, 0, 17.0), 10.0)
	_add_sandbag_cover(Vector3(0.0, 0, 3.0), 0.0)

	# Explodable Fuel Depots
	for bp in [Vector3(-4.0, 0, 7.5), Vector3(4.5, 0, 7.5), Vector3(-9.0, 0, -5.0), Vector3(9.0, 0, -7.0), Vector3(0.0, 0, -18.0)]:
		_add_explosive_barrel(bp)

	_add_smoke_plume(Vector3(7.0, 2.1, 17.5))
	_add_ammo_crate(Vector3(-3.5, 0, 24.5))
	_add_intel_objective(Vector3(0.0, 0.0, -26.5))

	# 1 Allied Wingman + 5 Hostiles
	_spawn_soldier(Vector3(-3.0, 0.2, 24.0), [], true)

	_spawn_soldier(Vector3(-5.0, 0.2, 6.5), [Vector3(-6.0, 0.2, 6.5), Vector3(4.0, 0.2, 6.5)], false)
	_spawn_soldier(Vector3(5.5, 0.2, 5.5), [Vector3(6.5, 0.2, 5.5), Vector3(-2.0, 0.2, 5.5)], false)
	_spawn_soldier(Vector3(-10.0, 0.2, -6.5), [Vector3(-10.0, 0.2, -6.5), Vector3(-4.0, 0.2, -8.0)], false)
	_spawn_soldier(Vector3(8.0, 0.2, -16.5), [Vector3(8.0, 0.2, -16.5), Vector3(-4.0, 0.2, -16.5)], false)
	_spawn_soldier(Vector3(0.0, 0.2, -25.5), [Vector3(-6.0, 0.2, -25.5), Vector3(6.0, 0.2, -25.5)], false)


# ============================================================================
# FAST, CRISP WARZONE ARCHITECTURE & PROPS
# ============================================================================

func _add_box(sz: Vector3, pos: Vector3, mat: Material, surface: String = "concrete", rot_y: float = 0.0, cast_shadows: bool = true) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	sb.rotation_degrees.y = rot_y
	sb.set_meta("surface", surface)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	sb.add_child(col)
	add_child(sb)
	return sb


func _add_visual_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadows: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_distant_skyline() -> void:
	# Distant city silhouette towers, water tank, radio masts & construction crane outside arena!
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var towers := [
		Vector4(-54, -56, 14, 34), Vector4(-36, -64, 16, 40), Vector4(-18, -58, 13, 28),
		Vector4(-2, -68, 18, 44), Vector4(16, -60, 14, 31), Vector4(34, -65, 16, 38), Vector4(54, -55, 15, 29),
		Vector4(-48, -76, 20, 42), Vector4(24, -80, 22, 46), Vector4(-12, -82, 16, 36),
		Vector4(-52, 8, 14, 24), Vector4(-54, -18, 15, 30), Vector4(-50, 32, 13, 22),
		Vector4(52, 10, 14, 26), Vector4(54, -20, 16, 32), Vector4(50, 34, 14, 21),
		Vector4(-24, 58, 16, 28), Vector4(22, 60, 15, 25),
	]
	for i in range(towers.size()):
		var t: Vector4 = towers[i]
		var w: float = t.z + rng.randf_range(-1.5, 2.0)
		var d: float = t.z * 0.85
		var h: float = t.w
		var mat: Material = _mats["skyline"] if (i % 2 == 0) else _mats["skyline_dark"]
		_add_visual_box(self, Vector3(w, h, d), Vector3(t.x, h * 0.5 - 0.5, t.y), mat, Vector3.ZERO, false)
		# Rooftop penthouse / antenna spire on taller towers
		if i % 3 == 0:
			_add_visual_box(self, Vector3(w * 0.45, 3.2, d * 0.45), Vector3(t.x, h + 1.1, t.y), _mats["skyline_dark"], Vector3.ZERO, false)
			_add_visual_box(self, Vector3(0.25, 8.5, 0.25), Vector3(t.x + 1.5, h + 4.5, t.y), _mats["dark_steel"], Vector3.ZERO, false)
	# Silhouette construction crane over northern skyline
	_add_visual_box(self, Vector3(1.1, 44.0, 1.1), Vector3(-28, 22.0, -56), _mats["dark_steel"], Vector3.ZERO, false)
	_add_visual_box(self, Vector3(26.0, 1.0, 1.1), Vector3(-19, 43.2, -56), _mats["dark_steel"], Vector3.ZERO, false)
	_add_visual_box(self, Vector3(0.35, 11.0, 0.35), Vector3(-9, 37.5, -56), _mats["dark_steel"], Vector3.ZERO, false)


func _add_street_infrastructure() -> void:
	# Streetlamps along both curbs + overhead power cables + concrete sidewalk rubble
	for z_pos: float in [16.0, 0.0, -16.0]:
		for sx: float in [-1.0, 1.0]:
			var px: float = sx * 11.7
			_add_visual_box(self, Vector3(0.18, 6.2, 0.18), Vector3(px, 3.1, z_pos), _mats["dark_steel"], Vector3.ZERO, true)
			_add_visual_box(self, Vector3(1.8, 0.14, 0.16), Vector3(px - sx * 0.85, 6.1, z_pos), _mats["dark_steel"], Vector3(0, 0, sx * 10.0), false)
			_add_visual_box(self, Vector3(0.55, 0.12, 0.26), Vector3(px - sx * 1.65, 6.22, z_pos), _mats["concrete"], Vector3.ZERO, false)
		# Overhead sagging-style power cables crossing the street
		_add_visual_box(self, Vector3(23.4, 0.04, 0.04), Vector3(0.0, 5.75, z_pos), _mats["dark_steel"], Vector3.ZERO, false)
		_add_visual_box(self, Vector3(23.4, 0.035, 0.035), Vector3(0.0, 5.50, z_pos + 0.12), _mats["dark_steel"], Vector3.ZERO, false)
	# Scattered rubble & sidewalk debris chunks
	for rp: Vector3 in [
		Vector3(-11.0, 0.12, 12.0), Vector3(10.8, 0.12, 8.5), Vector3(-9.5, 0.12, -8.5),
		Vector3(11.2, 0.12, -13.0), Vector3(-4.8, 0.10, 1.5), Vector3(3.2, 0.10, -11.5),
	]:
		_add_visual_box(self, Vector3(0.55, 0.24, 0.42), rp, _mats["curb"], Vector3(8, 28, -6), true)
		_add_visual_box(self, Vector3(0.32, 0.18, 0.28), rp + Vector3(0.38, -0.02, 0.25), _mats["concrete"], Vector3(-5, -35, 4), false)


func _add_warzone_building(pos: Vector3, w: float, d: float, h: float, mat: Material) -> void:
	# Multi-story urban building with architectural ledges, framed mullioned windows, shop shutters & rooftop gear
	_add_box(Vector3(w, h, d), pos + Vector3(0, h * 0.5, 0), mat, "concrete")
	# Floor divider cornices + rooftop parapet + rooftop AC/antenna units
	_add_box(Vector3(w + 0.35, 0.28, d + 0.35), pos + Vector3(0, 3.9, 0), _mats["concrete"], "concrete")
	_add_box(Vector3(w + 0.4, 0.55, d + 0.4), pos + Vector3(0, h + 0.25, 0), _mats["concrete"], "concrete")
	_add_box(Vector3(1.8, 1.1, 1.6), pos + Vector3(0, h + 0.85, -1.5), _mats["metal"], "metal")
	_add_visual_box(self, Vector3(0.08, 2.8, 0.08), pos + Vector3(1.5, h + 1.8, 1.2), _mats["dark_steel"], Vector3.ZERO, false)

	var sign_x := 1.0 if pos.x < 0.0 else -1.0
	var face_x := pos.x + sign_x * (w * 0.5)
	# Framed windows with protruding concrete sills, lintels & steel cross mullions
	for fy in [2.3, 5.7]:
		if fy + 1.1 < h:
			for fz in [-d * 0.30, 0.0, d * 0.30]:
				_add_visual_box(self, Vector3(0.14, 1.55, 1.75), Vector3(face_x + sign_x * 0.04, pos.y + fy, pos.z + fz), _mats["window_glass"], Vector3.ZERO, false)
				_add_visual_box(self, Vector3(0.18, 1.55, 0.08), Vector3(face_x + sign_x * 0.06, pos.y + fy, pos.z + fz), _mats["dark_steel"], Vector3.ZERO, false)
				_add_visual_box(self, Vector3(0.18, 0.08, 1.75), Vector3(face_x + sign_x * 0.06, pos.y + fy + 0.12, pos.z + fz), _mats["dark_steel"], Vector3.ZERO, false)
				for dy in [-0.82, 0.82]:
					_add_visual_box(self, Vector3(0.32, 0.14, 2.05), Vector3(face_x + sign_x * 0.12, pos.y + fy + dy, pos.z + fz), _mats["concrete"], Vector3.ZERO, false)
	# Ground-level shop shutter doorway + awning + drainpipe + AC unit
	_add_box(Vector3(1.6, 0.22, d * 0.72), Vector3(face_x + sign_x * 0.75, pos.y + 3.6, pos.z), _mats["metal"], "metal")
	_add_visual_box(self, Vector3(0.18, 2.5, 2.2), Vector3(face_x + sign_x * 0.05, pos.y + 1.25, pos.z), _mats["dark_steel"], Vector3.ZERO, false)
	_add_visual_box(self, Vector3(0.14, h - 0.5, 0.14), Vector3(face_x + sign_x * 0.08, pos.y + (h - 0.5) * 0.5, pos.z - d * 0.44), _mats["dark_steel"], Vector3.ZERO, false)
	_add_visual_box(self, Vector3(0.42, 0.55, 0.75), Vector3(face_x + sign_x * 0.21, pos.y + 4.8, pos.z + d * 0.16), _mats["metal"], Vector3.ZERO, false)


func _add_sandbag_cover(pos: Vector3, rot_y: float) -> void:
	# Genuine 3-row staggered bevelled tan burlap sandbag bunker (NOT a wood block!)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	sb.rotation_degrees.y = rot_y
	sb.set_meta("surface", "concrete")
	add_child(sb)

	var bag_mesh := CapsuleMesh.new()
	bag_mesh.radius = 0.19
	bag_mesh.height = 0.84
	bag_mesh.radial_segments = 6
	bag_mesh.rings = 3

	var rows := [
		[-1.08, -0.36, 0.36, 1.08], # 4 bags bottom row
		[-0.72, 0.0, 0.72],          # 3 bags middle row
		[-0.70, 0.0, 0.70],          # 3 bags top row
	]
	for ry_i in range(rows.size()):
		var y_h := 0.18 + float(ry_i) * 0.31
		var x_list: Array = rows[ry_i]
		for bx_i in range(x_list.size()):
			var bx: float = float(x_list[bx_i])
			var mi := MeshInstance3D.new()
			mi.mesh = bag_mesh
			mi.material_override = _mats["sandbag"]
			mi.position = Vector3(bx, y_h, (0.04 if (bx_i + ry_i) % 2 == 0 else -0.04))
			mi.rotation_degrees = Vector3(randf_range(-4.0, 4.0), randf_range(-5.0, 5.0), 90.0 + randf_range(-3.0, 3.0))
			mi.scale = Vector3(0.88, 1.0, 1.25)
			sb.add_child(mi)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.0, 1.05, 0.72)
	col.shape = sh
	col.position = Vector3(0, 0.52, 0)
	sb.add_child(col)


func _add_wooden_crate_prop(pos: Vector3, rot_y: float) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	sb.rotation_degrees.y = rot_y
	sb.set_meta("surface", "wood")
	add_child(sb)

	var loaded := false
	if ResourceLoader.exists("res://assets/real/baked/wooden_crate_01.scn"):
		var scn := load("res://assets/real/baked/wooden_crate_01.scn") as PackedScene
		if scn:
			var inst := scn.instantiate() as Node3D
			if inst:
				inst.scale = Vector3(1.25, 1.25, 1.25)
				sb.add_child(inst)
				loaded = true
	if not loaded:
		_add_visual_box(sb, Vector3(0.95, 0.5, 0.52), Vector3(0, 0.25, 0), _mats["wood"], Vector3.ZERO, true)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.05, 0.55, 0.55)
	col.shape = sh
	col.position = Vector3(0, 0.275, 0)
	sb.add_child(col)


func _add_street_barrier(pos: Vector3, rot_y: float) -> void:
	# Trapezoidal concrete Jersey barrier with red/white warning ends
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	sb.rotation_degrees.y = rot_y
	sb.set_meta("surface", "concrete")
	add_child(sb)

	_add_visual_box(sb, Vector3(2.8, 0.34, 0.64), Vector3(0, 0.17, 0), _mats["curb"], Vector3.ZERO, true)
	_add_visual_box(sb, Vector3(2.8, 0.34, 0.44), Vector3(0, 0.51, 0), _mats["concrete"], Vector3.ZERO, true)
	_add_visual_box(sb, Vector3(2.8, 0.40, 0.28), Vector3(0, 0.88, 0), _mats["concrete"], Vector3.ZERO, true)
	# Hazard stripes on both barrier ends
	for sx in [-1.05, 1.05]:
		_add_visual_box(sb, Vector3(0.32, 0.26, 0.32), Vector3(sx, 0.86, 0), _mats["hazard_red"], Vector3.ZERO, false)
		_add_visual_box(sb, Vector3(0.18, 0.26, 0.325), Vector3(sx * 0.72, 0.86, 0), _mats["hazard_white"], Vector3.ZERO, false)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.8, 1.08, 0.64)
	col.shape = sh
	col.position = Vector3(0, 0.54, 0)
	sb.add_child(col)


func _add_military_truck_wreck(pos: Vector3, rot_y: float) -> void:
	# Detailed Armored Humvee / Tactical Transport Wreck with 4 heavy tires, cab, windshield & roof turret
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.collision_mask = 0
	root.position = pos
	root.rotation_degrees.y = rot_y
	root.set_meta("surface", "metal")
	add_child(root)

	# Lower chassis + bumpers
	_add_visual_box(root, Vector3(2.15, 0.52, 5.4), Vector3(0, 0.68, 0), _mats["dark_steel"], Vector3.ZERO, true)
	_add_visual_box(root, Vector3(2.20, 0.26, 0.28), Vector3(0, 0.58, -2.8), _mats["dark_steel"], Vector3.ZERO, false)
	# Sloped hood + dark grille
	_add_visual_box(root, Vector3(2.05, 0.55, 1.65), Vector3(0, 1.18, -1.9), _mats["mil_olive"], Vector3(7.0, 0, 0), true)
	_add_visual_box(root, Vector3(1.45, 0.42, 0.12), Vector3(0, 1.14, -2.72), _mats["dark_steel"], Vector3.ZERO, false)
	# Armored cabin + tinted windshield + roof cupola & gun barrel
	_add_visual_box(root, Vector3(2.10, 0.92, 1.95), Vector3(0, 1.68, -0.25), _mats["mil_olive"], Vector3.ZERO, true)
	_add_visual_box(root, Vector3(1.82, 0.52, 0.12), Vector3(0, 1.72, -1.20), _mats["window_glass"], Vector3(-16.0, 0, 0), false)
	_add_visual_box(root, Vector3(2.12, 0.86, 1.95), Vector3(0, 1.38, 1.70), _mats["metal"], Vector3.ZERO, true)
	# Roof turret ring + MG barrel
	var ring := MeshInstance3D.new()
	var rcm := CylinderMesh.new()
	rcm.top_radius = 0.45
	rcm.bottom_radius = 0.48
	rcm.height = 0.24
	rcm.radial_segments = 10
	ring.mesh = rcm
	ring.position = Vector3(0, 2.25, -0.15)
	ring.material_override = _mats["dark_steel"]
	root.add_child(ring)
	_add_visual_box(root, Vector3(0.08, 0.08, 1.25), Vector3(0, 2.42, -0.75), _mats["dark_steel"], Vector3(5, 14, 0), false)

	# 4 Heavy Off-Road Wheels with steel hubs
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.48
	tire_mesh.bottom_radius = 0.48
	tire_mesh.height = 0.34
	tire_mesh.radial_segments = 12
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.24
	hub_mesh.bottom_radius = 0.24
	hub_mesh.height = 0.37
	hub_mesh.radial_segments = 8
	for wx in [-1.06, 1.06]:
		for wz in [-1.75, 1.75]:
			var tmi := MeshInstance3D.new()
			tmi.mesh = tire_mesh
			tmi.position = Vector3(wx, 0.48, wz)
			tmi.rotation_degrees.z = 90.0
			tmi.material_override = _mats["rubber"]
			root.add_child(tmi)
			var hmi := MeshInstance3D.new()
			hmi.mesh = hub_mesh
			hmi.position = Vector3(wx, 0.48, wz)
			hmi.rotation_degrees.z = 90.0
			hmi.material_override = _mats["dark_steel"]
			hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(hmi)

	# Unshaded fiery engine glow under smoke plume
	var fire := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(1.4, 1.1)
	fire.mesh = fq
	fire.position = Vector3(0, 1.55, -1.8)
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.55, 0.14, 0.85)
	if ResourceLoader.exists("res://assets/muzzle_flash.png"):
		fmat.albedo_texture = load("res://assets/muzzle_flash.png")
		fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fire.material_override = fmat
	root.add_child(fire)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.4, 2.2, 5.8)
	col.shape = sh
	col.position = Vector3(0, 1.1, 0)
	root.add_child(col)


func _add_chopper_wreck(pos: Vector3) -> void:
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.collision_mask = 0
	root.position = pos
	root.rotation_degrees = Vector3(4.0, 28.0, -14.0)
	root.set_meta("surface", "metal")
	add_child(root)

	# Rounded helicopter fuselage + cockpit nose + tail boom + skids + bent rotor blades
	var body := MeshInstance3D.new()
	var bcm := CapsuleMesh.new()
	bcm.radius = 1.15
	bcm.height = 6.2
	bcm.radial_segments = 10
	body.mesh = bcm
	body.position = Vector3(0, 1.25, 0)
	body.rotation_degrees.x = 90.0
	body.material_override = _mats["mil_olive"]
	root.add_child(body)
	_add_visual_box(root, Vector3(1.8, 1.1, 1.6), Vector3(0, 1.35, -2.6), _mats["window_glass"], Vector3(-22, 0, 0), false)
	_add_visual_box(root, Vector3(0.65, 0.75, 5.6), Vector3(0, 1.45, 5.1), _mats["mil_olive"], Vector3.ZERO, true)
	_add_visual_box(root, Vector3(0.28, 1.9, 1.1), Vector3(0, 2.2, 7.8), _mats["mil_olive"], Vector3(-14, 0, 0), true)
	_add_visual_box(root, Vector3(2.2, 0.14, 0.14), Vector3(0, 0.15, -1.2), _mats["dark_steel"], Vector3.ZERO, false)
	_add_visual_box(root, Vector3(2.2, 0.14, 0.14), Vector3(0, 0.15, 1.4), _mats["dark_steel"], Vector3.ZERO, false)
	_add_visual_box(root, Vector3(7.6, 0.10, 0.34), Vector3(0, 2.45, -0.3), _mats["dark_steel"], Vector3(0, 12, -5), true)
	_add_visual_box(root, Vector3(0.34, 0.10, 7.6), Vector3(0, 2.45, -0.3), _mats["dark_steel"], Vector3(6, 12, 0), true)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.8, 2.4, 6.6)
	col.shape = sh
	col.position = Vector3(0, 1.2, 0)
	root.add_child(col)


func _add_explosive_barrel(pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.set_script(BarrelScript)
	b.position = pos
	add_child(b)


func _add_smoke_plume(pos: Vector3) -> void:
	# Continuous billowing warzone smoke plume (overlapping soft sprites, NOT polka dots!)
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 28
	p.lifetime = 5.5
	p.direction = Vector3(0.25, 1.0, 0.08)
	p.spread = 26.0
	p.initial_velocity_min = 0.85
	p.initial_velocity_max = 1.55
	p.gravity = Vector3(0.45, 0.35, 0.0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.6
	var qm := QuadMesh.new()
	qm.size = Vector2(2.8, 2.8)
	p.mesh = qm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.22, 0.21, 0.20, 0.42)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if ResourceLoader.exists("res://assets/smoke_puff.png"):
		smat.albedo_texture = load("res://assets/smoke_puff.png")
	p.material_override = smat
	add_child(p)


func _add_ammo_crate(pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.set_script(InteractableScript)
	sb.kind = "ammo"
	sb.position = pos
	sb.set_meta("surface", "metal")
	add_child(sb)

	var loaded := false
	if ResourceLoader.exists("res://assets/real/baked/ammo_box.scn"):
		var scn := load("res://assets/real/baked/ammo_box.scn") as PackedScene
		if scn:
			var inst := scn.instantiate() as Node3D
			if inst:
				inst.scale = Vector3(2.5, 2.5, 2.5)
				sb.add_child(inst)
				loaded = true
	if not loaded:
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.8, 0.45, 0.5)
		box.mesh = bm
		box.position = Vector3(0, 0.225, 0)
		box.material_override = _mats["mil_olive"]
		sb.add_child(box)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.95, 0.65, 0.65)
	col.shape = sh
	col.position = Vector3(0, 0.3, 0)
	sb.add_child(col)

	# Clean compact floating badge above Ammo Supply Crate (never blows up across screen!)
	var lbl := Label3D.new()
	lbl.text = "▼ MUNITIONS [E]"
	lbl.font_size = 24
	lbl.pixel_size = 0.0024
	lbl.modulate = Color(0.35, 0.96, 0.45)
	lbl.outline_size = 6
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0, 0.85, 0)
	sb.add_child(lbl)


func _add_intel_objective(pos: Vector3) -> void:
	GameManager.intel_position = pos
	_add_box(Vector3(1.5, 0.82, 0.85), pos + Vector3(0, 0.41, 0), _mats["dark_steel"], "metal")

	var sb := StaticBody3D.new()
	sb.set_script(InteractableScript)
	sb.kind = "intel"
	sb.position = pos + Vector3(0, 0.86, 0)
	sb.set_meta("surface", "metal")
	add_child(sb)

	var base := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(0.48, 0.05, 0.36)
	base.mesh = bbm
	base.material_override = _mats["dark_steel"]
	sb.add_child(base)

	var screen := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.46, 0.32, 0.03)
	screen.mesh = sbm
	screen.position = Vector3(0, 0.17, -0.15)
	screen.rotation_degrees.x = -14.0
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.98, 0.76, 0.15)
	screen.material_override = smat
	sb.add_child(screen)
	sb.linked_emissives.append(screen)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.8, 0.7, 0.7)
	col.shape = sh
	sb.add_child(col)

	# Glowing Golden Tactical Beacon above Objective ALPHA (clear visual landmark!)
	var beacon := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.08
	bcyl.bottom_radius = 0.22
	bcyl.height = 9.0
	bcyl.radial_segments = 8
	beacon.mesh = bcyl
	beacon.position = Vector3(0, 4.7, 0)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.82, 0.18, 0.26)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beacon.material_override = bmat
	sb.add_child(beacon)
	sb.linked_emissives.append(beacon)


func _spawn_soldier(spawn_pos: Vector3, waypoints: Array, ally: bool) -> void:
	var s := CharacterBody3D.new()
	s.set_script(AIScript)
	s.is_ally = ally
	s.position = spawn_pos
	var pts: Array[Vector3] = []
	for w in waypoints:
		pts.append(w)
	s.patrol_points = pts
	add_child(s)
