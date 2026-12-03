extends StaticBody3D
## Shootable Red Fuel Barrel — Modern Warfare style tactical explosive cover!
## 2 shots (or nearby explosion) detonates it with fiery blast & chain reactions.

const GrenadeScript = preload("res://scripts/weapons/frag_grenade.gd")

var hp: float = 55.0
var _detonated: bool = false
var _chain_timer: Timer


func _ready() -> void:
	add_to_group("explosive_barrels")
	collision_layer = 1 | (1 << 3)
	collision_mask = 0
	set_meta("surface", "metal")

	var loaded := false
	if ResourceLoader.exists("res://assets/real/baked/barrel_03.scn"):
		var scn := load("res://assets/real/baked/barrel_03.scn") as PackedScene
		if scn:
			var inst := scn.instantiate() as Node3D
			if inst:
				inst.scale = Vector3(1.15, 1.15, 1.15)
				var red_mat := StandardMaterial3D.new()
				red_mat.albedo_color = Color(1.35, 0.25, 0.18)
				var btex_p := "res://assets/real/props/barrel_03/textures/barrel_03_diff_1k.jpg"
				if ResourceLoader.exists(btex_p):
					red_mat.albedo_texture = load(btex_p)
				red_mat.metallic = 0.45
				red_mat.roughness = 0.48
				for mi in inst.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).material_override = red_mat
				add_child(inst)
				loaded = true

	if not loaded:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.34
		cm.bottom_radius = 0.34
		cm.height = 1.05
		mi.mesh = cm
		mi.position = Vector3(0, 0.525, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.78, 0.14, 0.10)
		mat.metallic = 0.5
		mat.roughness = 0.42
		mi.material_override = mat
		add_child(mi)

	# Bright yellow hazard stripe ring so player immediately recognizes explosive barrel!
	var band := MeshInstance3D.new()
	var bcm := CylinderMesh.new()
	bcm.top_radius = 0.365
	bcm.bottom_radius = 0.365
	bcm.height = 0.16
	bcm.radial_segments = 14
	band.mesh = bcm
	band.position = Vector3(0, 0.55, 0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.95, 0.78, 0.12)
	bmat.roughness = 0.5
	band.material_override = bmat
	add_child(band)

	var col := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.36
	sh.height = 1.08
	col.shape = sh
	col.position = Vector3(0, 0.54, 0)
	add_child(col)

	_chain_timer = Timer.new()
	_chain_timer.one_shot = true
	_chain_timer.timeout.connect(_detonate)
	add_child(_chain_timer)


func on_shot(_hit_pos: Vector3, _dir: Vector3) -> void:
	if _detonated:
		return
	hp -= 35.0
	if hp <= 0.0:
		_detonate()


func trigger_chain_explosion() -> void:
	if _detonated or not _chain_timer.is_stopped():
		return
	_chain_timer.start(randf_range(0.12, 0.32))


func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	GrenadeScript.spawn_explosion(get_tree().current_scene, global_position + Vector3(0, 0.6, 0), 9.5, 175.0, true)
	queue_free()
