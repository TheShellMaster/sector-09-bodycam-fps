extends RigidBody3D
## Throwable M67 Frag Grenade with physical arc, bouncing clinks, blinking fuse,
## fiery explosion VFX, lethal blast radius, and chain-reaction barrel detonation.

var fuse_time: float = 2.4
var blast_radius: float = 8.5
var max_damage: float = 165.0
var thrower: Node = null
var _exploded: bool = false
var _led_mat: StandardMaterial3D


func _ready() -> void:
	collision_layer = 1 << 3
	collision_mask = 1 | (1 << 2) | (1 << 3)
	mass = 0.45
	contact_monitor = true
	max_contacts_reported = 2
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.38
	pm.friction = 0.65
	physics_material_override = pm

	var body := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.065
	sph.height = 0.14
	sph.radial_segments = 10
	sph.rings = 6
	body.mesh = sph
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.22, 0.27, 0.18)
	bmat.roughness = 0.65
	body.material_override = bmat
	add_child(body)

	var led := MeshInstance3D.new()
	var ls := SphereMesh.new()
	ls.radius = 0.025
	ls.height = 0.05
	led.mesh = ls
	led.position = Vector3(0, 0.08, 0)
	_led_mat = StandardMaterial3D.new()
	_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_led_mat.albedo_color = Color(1.0, 0.2, 0.1)
	led.material_override = _led_mat
	add_child(led)

	var col := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.07
	col.shape = sh
	add_child(col)

	body_entered.connect(_on_bounce)


func _on_bounce(_body: Node) -> void:
	AudioManager.play_3d("shell_casing", global_position, -10.0, 0.2, 18.0)


func _process(delta: float) -> void:
	if _exploded:
		return
	fuse_time -= delta
	var blink_rate := 16.0 if fuse_time < 0.8 else 7.0
	_led_mat.albedo_color = Color(1.0, 0.2, 0.1) if fmod(fuse_time * blink_rate, 1.0) > 0.5 else Color(0.2, 0.05, 0.05)
	if fuse_time <= 0.0:
		_explode()


func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	spawn_explosion(get_tree().current_scene, global_position, blast_radius, max_damage, true)
	queue_free()


static func spawn_explosion(root: Node, pos: Vector3, radius: float, max_dmg: float, by_player: bool) -> void:
	if root == null:
		return

	# Loud punchy explosion audio (layered thunder + gunshot crack)
	AudioManager.play_3d("thunder", pos, 4.0, 0.15, 95.0)
	AudioManager.play_3d("shot_indoor", pos, 3.0, 0.25, 85.0)
	GameManager.emit_noise(pos, 75.0, "gunshot")

	# Shockwave camera shake scaled by distance to player
	if is_instance_valid(GameManager.player):
		var dist_p := GameManager.player.global_position.distance_to(pos)
		if dist_p < 28.0:
			var shake := clampf(1.0 - dist_p / 28.0, 0.1, 1.0)
			if GameManager.player.has_method("add_camera_shake"):
				GameManager.player.add_camera_shake(shake * 0.32)
			if dist_p < radius * 0.85:
				var p_dmg := (1.0 - dist_p / (radius * 0.85)) * 55.0
				GameManager.apply_damage_to_player(p_dmg, pos)

	# Damage all hostiles in blast radius
	for h in root.get_tree().get_nodes_in_group("hostiles"):
		if is_instance_valid(h) and h.has_method("take_ballistic_hit"):
			var d: float = (h as Node3D).global_position.distance_to(pos)
			if d < radius:
				var falloff: float = clampf(1.0 - (d / radius) * 0.75, 0.25, 1.0)
				h.take_ballistic_hit(max_dmg * falloff, (h as Node3D).global_position, ((h as Node3D).global_position - pos).normalized(), false, true)

	# Chain-detonate nearby explosive barrels!
	for b in root.get_tree().get_nodes_in_group("explosive_barrels"):
		if is_instance_valid(b) and b.has_method("trigger_chain_explosion"):
			if b.global_position.distance_to(pos) < radius * 0.9:
				b.trigger_chain_explosion()

	# Fiery fireball & dark smoke VFX (auto-cleaned via child Timer!)
	var vfx_root := Node3D.new()
	root.add_child(vfx_root)
	vfx_root.global_position = pos

	var fire := CPUParticles3D.new()
	fire.one_shot = true
	fire.explosiveness = 0.95
	fire.amount = 28
	fire.lifetime = 0.55
	fire.direction = Vector3.UP
	fire.spread = 85.0
	fire.initial_velocity_min = 4.5
	fire.initial_velocity_max = 11.5
	fire.gravity = Vector3(0, -6.0, 0)
	var fm := SphereMesh.new()
	fm.radius = 0.38
	fm.height = 0.76
	fm.radial_segments = 6
	fm.rings = 4
	fire.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.58, 0.12, 0.92)
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire.material_override = fmat
	vfx_root.add_child(fire)
	fire.emitting = true

	var smoke := CPUParticles3D.new()
	smoke.one_shot = true
	smoke.explosiveness = 0.85
	smoke.amount = 18
	smoke.lifetime = 1.8
	smoke.direction = Vector3.UP
	smoke.spread = 55.0
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 5.5
	smoke.gravity = Vector3(0, 1.8, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.65
	sm.height = 1.3
	sm.radial_segments = 6
	sm.rings = 4
	smoke.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.16, 0.15, 0.14, 0.72)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.material_override = smat
	vfx_root.add_child(smoke)
	smoke.emitting = true

	if GameManager.graphics_preset >= 1:
		var flash := OmniLight3D.new()
		flash.light_color = Color(1.0, 0.62, 0.22)
		flash.light_energy = 12.0
		flash.omni_range = 16.0
		vfx_root.add_child(flash)

		var flash_t := Timer.new()
		flash_t.wait_time = 0.16
		flash_t.one_shot = true
		flash_t.autostart = true
		flash_t.timeout.connect(flash.queue_free)
		vfx_root.add_child(flash_t)

	var clean_t := Timer.new()
	clean_t.wait_time = 2.4
	clean_t.one_shot = true
	clean_t.autostart = true
	clean_t.timeout.connect(vfx_root.queue_free)
	vfx_root.add_child(clean_t)
