extends Node3D
## Modern Warfare Ballistic Projectile with visible tracers, swept raycast,
## directional damage reporting, hitmarkers, and explosive barrel ignition.

var velocity: Vector3 = Vector3.ZERO
var damage: float = 38.0
var shooter: Node = null
var shooter_tag: String = "player" # "player", "ally", "enemy"
var shooter_origin: Vector3 = Vector3.ZERO
var drag_coeff: float = 0.0005
var max_life: float = 2.0
var _age: float = 0.0


func setup(start_pos: Vector3, direction: Vector3, speed: float, dmg: float, owner_node: Node, tag: String = "player") -> void:
	global_position = start_pos
	shooter_origin = start_pos
	velocity = direction.normalized() * speed
	damage = dmg
	shooter = owner_node
	shooter_tag = tag


func _ready() -> void:
	var tracer := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.018, 0.018, 1.35)
	tracer.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if shooter_tag == "enemy":
		mat.albedo_color = Color(1.0, 0.35, 0.15, 0.92)
	elif shooter_tag == "ally":
		mat.albedo_color = Color(0.55, 0.85, 1.0, 0.88)
	else:
		mat.albedo_color = Color(1.0, 0.90, 0.48, 0.90)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tracer.material_override = mat
	add_child(tracer)
	if velocity.length_squared() > 0.01:
		look_at(global_position + velocity, Vector3.UP)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= max_life:
		queue_free()
		return

	var prev_pos: Vector3 = global_position
	velocity.y -= 9.81 * delta
	velocity *= maxf(0.0, 1.0 - drag_coeff * velocity.length() * delta)
	var next_pos: Vector3 = prev_pos + velocity * delta

	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = 1 | (1 << 1) | (1 << 2) | (1 << 3)
	if is_instance_valid(shooter) and shooter is CollisionObject3D:
		query.exclude = [shooter.get_rid()]

	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		_handle_impact(hit)
		queue_free()
		return

	global_position = next_pos
	if velocity.length_squared() > 0.1:
		look_at(global_position + velocity, Vector3.UP)


func _handle_impact(hit: Dictionary) -> void:
	var hit_pos: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
	var collider: Object = hit["collider"]

	var surface: String = "concrete"
	if collider is Node:
		if collider.has_meta("surface"):
			surface = str(collider.get_meta("surface"))

		# Hit Player (only enemy bullets hurt player)
		if collider == GameManager.player and shooter_tag == "enemy":
			GameManager.apply_damage_to_player(damage, shooter_origin)
			AudioManager.play_3d("impact_flesh", hit_pos, -4.0, 0.1, 20.0)
			return

		# Hit Soldier (Enemy or Ally)
		var soldier_target: Node = null
		var is_head: bool = false
		if collider.has_method("take_ballistic_hit"):
			soldier_target = collider
		elif collider.get_parent() and collider.get_parent().has_method("take_ballistic_hit"):
			soldier_target = collider.get_parent()
			is_head = collider.has_meta("is_head") and bool(collider.get_meta("is_head"))

		if soldier_target != null:
			var target_is_ally: bool = bool(soldier_target.get("is_ally"))
			# Prevent friendly fire between player/allies and between enemies
			if (shooter_tag == "enemy" and not target_is_ally) or (shooter_tag != "enemy" and target_is_ally):
				return
			var killed: bool = soldier_target.take_ballistic_hit(damage, hit_pos, velocity.normalized(), is_head, false, shooter_tag == "player")
			if shooter_tag == "player":
				GameManager.enemy_hit.emit(is_head, killed)
			_spawn_impact_fx(hit_pos, hit_normal, "flesh")
			return

		# Explosive barrels / shootable objects
		if collider.has_method("on_shot"):
			collider.on_shot(hit_pos, velocity.normalized())

		if collider is RigidBody3D:
			var impulse: Vector3 = velocity.normalized() * clampf(damage * 0.25, 4.0, 16.0)
			collider.apply_impulse(impulse, hit_pos - collider.global_position)

	if shooter_tag == "player":
		GameManager.emit_noise(hit_pos, 22.0, "bullet_impact")

	_spawn_impact_fx(hit_pos, hit_normal, surface)


func _spawn_impact_fx(pos: Vector3, normal: Vector3, surface: String) -> void:
	var root := get_tree().current_scene
	if root == null:
		return

	var sfx_key := "impact_concrete"
	if surface == "metal":
		sfx_key = "impact_metal"
	elif surface == "flesh":
		sfx_key = "impact_flesh"
	AudioManager.play_3d(sfx_key, pos, -9.0, 0.14, 34.0)

	var fx := CPUParticles3D.new()
	fx.one_shot = true
	fx.explosiveness = 0.92
	fx.amount = 8
	fx.lifetime = 0.32 if surface == "metal" else 0.45
	fx.direction = normal
	fx.spread = 45.0
	fx.initial_velocity_min = 1.8
	fx.initial_velocity_max = 5.5
	fx.gravity = Vector3(0, -8.0, 0)

	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.02, 0.02, 0.05) if surface == "metal" else Vector3(0.05, 0.05, 0.05)
	fx.mesh = pmesh

	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if surface == "metal":
		pmat.albedo_color = Color(1.0, 0.80, 0.30)
	elif surface == "flesh":
		pmat.albedo_color = Color(0.55, 0.05, 0.05, 0.88)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		pmat.albedo_color = Color(0.76, 0.70, 0.60, 0.75)
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fx.material_override = pmat

	root.add_child(fx)
	fx.global_position = pos + normal * 0.03
	fx.emitting = true

	var fx_t := Timer.new()
	fx_t.wait_time = 0.85
	fx_t.one_shot = true
	fx_t.autostart = true
	fx_t.timeout.connect(fx.queue_free)
	fx.add_child(fx_t)
