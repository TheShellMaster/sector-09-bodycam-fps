extends CharacterBody3D
## Modern Warfare Tactical Soldier AI — supports BOTH Allied Squadmates & Enemy Soldiers!
## Uses ultra-fast baked rigged soldier.scn (1.2MB) + 5 Mixamo skeletal animations
## (Idle Aim, Rifle Run, Firing Rifle, Hit Reaction, Dying) + Squad Firefights.

const ProjectileScript = preload("res://scripts/weapons/ballistic_projectile.gd")

const SOLDIER_ALLY := "res://assets/real/baked/soldier_ally.scn"
const SOLDIER_ENEMY := "res://assets/real/baked/soldier_enemy.scn"
const SOLDIER_ANIM_LIB := "res://assets/real/anim_libs/soldier_anims.res"

static var _ally_scene_cache: PackedScene = null
static var _enemy_scene_cache: PackedScene = null
static var _anim_lib_cache: AnimationLibrary = null

enum State {
	ADVANCE,
	COMBAT,
	HIT_STAGGER,
	RELOAD,
	DEAD,
}

@export var is_ally: bool = false
var state: State = State.ADVANCE
var health: float = 100.0
var patrol_points: Array[Vector3] = []
var _patrol_idx: int = 0
var _state_timer: float = 0.0
var _burst_remaining: int = 0
var _fire_timer: float = 0.4
var _mag_ammo: int = 24
var _strafe_dir: float = 1.0
var _strafe_timer: float = 1.8
var _current_anim: String = ""
var _muzzle_timer: float = 0.0
var _los_timer: float = 0.0
var _target_node: Node3D = null

var _soldier_model: Node3D
var _anim_player: AnimationPlayer
var _muzzle_point: Marker3D
var _muzzle_flash: MeshInstance3D
var _body_col: CollisionShape3D
var _ally_marker: Label3D


func _ready() -> void:
	if is_ally:
		add_to_group("allies")
		health = 240.0
	else:
		add_to_group("hostiles")
		health = 95.0
		GameManager.register_hostile()

	collision_layer = 1 << 2
	collision_mask = 1 | (1 << 1) | (1 << 2) | (1 << 3)

	_body_col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.80
	_body_col.shape = cap
	_body_col.position = Vector3(0, 0.90, 0)
	add_child(_body_col)

	# Dedicated Headshot Hitbox
	var head_hit := Area3D.new()
	head_hit.collision_layer = 1 << 2
	head_hit.collision_mask = 0
	head_hit.set_meta("is_head", true)
	var hs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.20
	hs.shape = sph
	hs.position = Vector3(0, 1.62, 0)
	head_hit.add_child(hs)
	add_child(head_hit)

	_muzzle_point = Marker3D.new()
	_muzzle_point.position = Vector3(0.18, 1.36, -0.78)
	add_child(_muzzle_point)

	# Lightweight unshaded starburst billboard muzzle flash (zero dynamic OmniLight shader overhead!)
	_muzzle_flash = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.46, 0.46)
	_muzzle_flash.mesh = fq
	_muzzle_flash.position = _muzzle_point.position
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.92, 0.72, 1.0)
	if ResourceLoader.exists("res://assets/muzzle_flash.png"):
		fm.albedo_texture = load("res://assets/muzzle_flash.png")
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_muzzle_flash.material_override = fm
	_muzzle_flash.visible = false
	add_child(_muzzle_flash)

	_load_real_soldier_model()

	# Sleek Modern Warfare blue friendly tag above Allied Squadmates (properly scaled!)
	if is_ally:
		_ally_marker = Label3D.new()
		_ally_marker.text = "▼ ALLIÉ"
		_ally_marker.font_size = 24
		_ally_marker.pixel_size = 0.0028
		_ally_marker.modulate = Color(0.32, 0.78, 1.0)
		_ally_marker.outline_size = 6
		_ally_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_ally_marker.position = Vector3(0, 2.08, 0)
		add_child(_ally_marker)

	if patrol_points.is_empty():
		patrol_points.append(global_position)
	_play_anim("idle", 0.0)
	if _anim_player:
		_anim_player.advance(randf_range(0.05, 1.4))


func _load_real_soldier_model() -> void:
	var target_scn: PackedScene = null
	if is_ally:
		if _ally_scene_cache == null and ResourceLoader.exists(SOLDIER_ALLY):
			_ally_scene_cache = load(SOLDIER_ALLY) as PackedScene
		target_scn = _ally_scene_cache
	else:
		if _enemy_scene_cache == null and ResourceLoader.exists(SOLDIER_ENEMY):
			_enemy_scene_cache = load(SOLDIER_ENEMY) as PackedScene
		target_scn = _enemy_scene_cache
	if target_scn == null:
		return
	_soldier_model = target_scn.instantiate() as Node3D
	if not _soldier_model:
		return
	_soldier_model.name = "SoldierModel"
	_soldier_model.rotation_degrees.y = 180.0
	add_child(_soldier_model)

	_anim_player = _soldier_model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if not _anim_player:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "AnimationPlayer"
		_soldier_model.add_child(_anim_player)

	if not _anim_player.has_animation_library("s"):
		if _anim_lib_cache == null and ResourceLoader.exists(SOLDIER_ANIM_LIB):
			_anim_lib_cache = load(SOLDIER_ANIM_LIB) as AnimationLibrary
		if _anim_lib_cache and not _anim_lib_cache.get_animation_list().is_empty():
			_anim_player.add_animation_library("s", _anim_lib_cache)


func _play_anim(name_key: String, blend: float = 0.14, force_restart: bool = false) -> void:
	if not _anim_player:
		return
	var full := "s/" + name_key
	if not _anim_player.has_animation(full):
		return
	if not force_restart and _current_anim == name_key and _anim_player.is_playing():
		return
	if force_restart:
		_anim_player.stop(true)
	_anim_player.play(full, blend)
	_current_anim = name_key


func _physics_process(delta: float) -> void:
	if _muzzle_timer > 0.0:
		_muzzle_timer -= delta
		if _muzzle_timer <= 0.0:
			_muzzle_flash.visible = false

	if state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= 11.0 * delta

	if state == State.HIT_STAGGER:
		_state_timer -= delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
		move_and_slide()
		if _state_timer <= 0.0:
			state = State.COMBAT
		return

	# Throttled target LOS scan (every 0.24s instead of 60Hz — huge CPU win!)
	_los_timer -= delta
	if _los_timer <= 0.0 or not is_instance_valid(_target_node) or _target_node.get("state") == State.DEAD:
		_los_timer = randf_range(0.20, 0.30)
		_target_node = _acquire_best_target()

	if state == State.RELOAD:
		_state_timer -= delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)
		_play_anim("idle", 0.2)
		if _state_timer <= 0.0:
			_mag_ammo = 24
			state = State.COMBAT if _target_node != null else State.ADVANCE
	elif _target_node != null:
		state = State.COMBAT
		_process_combat(delta, _target_node)
	else:
		state = State.ADVANCE
		_process_advance(delta)

	move_and_slide()
	_update_locomotion_anim()


func _acquire_best_target() -> Node3D:
	var best: Node3D = null
	var best_dist: float = 48.0
	var eye := global_position + Vector3(0, 1.55, 0)
	var space := get_world_3d().direct_space_state

	var candidates: Array[Node3D] = []
	if is_ally:
		for h in get_tree().get_nodes_in_group("hostiles"):
			if is_instance_valid(h) and h.get("state") != State.DEAD:
				candidates.append(h)
	else:
		if is_instance_valid(GameManager.player) and GameManager.player_health > 0.0:
			candidates.append(GameManager.player)
		for a in get_tree().get_nodes_in_group("allies"):
			if is_instance_valid(a) and a.get("state") != State.DEAD:
				candidates.append(a)

	for c in candidates:
		var d := global_position.distance_to(c.global_position)
		if d < best_dist:
			var q := PhysicsRayQueryParameters3D.create(eye, c.global_position + Vector3(0, 1.25, 0))
			q.collision_mask = 1 # World walls block LOS
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				best_dist = d
				best = c
	return best


func _process_advance(delta: float) -> void:
	if is_ally and is_instance_valid(GameManager.player):
		# Allied squadmates advance smoothly alongside the player!
		var follow_pt := GameManager.player.global_position + GameManager.player.global_transform.basis.x * (2.6 if (get_instance_id() % 2 == 0) else -2.6) - GameManager.player.global_transform.basis.z * 2.2
		var d := global_position.distance_to(follow_pt)
		if d > 3.2:
			_steer_towards(follow_pt, 4.2, delta)
		else:
			velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)
		return

	if patrol_points.size() <= 1:
		velocity.x = lerpf(velocity.x, 0.0, delta * 5.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 5.0)
		return
	var wp := patrol_points[_patrol_idx]
	if global_position.distance_to(wp) < 1.8:
		_patrol_idx = (_patrol_idx + 1) % patrol_points.size()
	else:
		_steer_towards(wp, 2.7, delta)


func _process_combat(delta: float, target: Node3D) -> void:
	var t_pos := target.global_position
	_face_point(t_pos, delta * 9.0)

	var dist := global_position.distance_to(t_pos)
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_dir = -1.0 if randf() < 0.5 else 1.0
		_strafe_timer = randf_range(1.2, 2.5)

	var right := global_transform.basis.x
	var fwd := -global_transform.basis.z
	var move_dir := Vector3.ZERO
	if dist > 22.0:
		move_dir = fwd + right * _strafe_dir * 0.45
	elif dist < 8.0:
		move_dir = -fwd * 0.6 + right * _strafe_dir * 0.8
	else:
		move_dir = right * _strafe_dir * 0.72
	move_dir = move_dir.normalized()
	velocity.x = lerpf(velocity.x, move_dir.x * 2.5, delta * 5.5)
	velocity.z = lerpf(velocity.z, move_dir.z * 2.5, delta * 5.5)

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		if _mag_ammo <= 0:
			state = State.RELOAD
			_state_timer = 1.9
			return
		if _burst_remaining <= 0:
			_burst_remaining = randi_range(2, 4)
		_fire_at(target)
		_burst_remaining -= 1
		_fire_timer = 0.13 if _burst_remaining > 0 else randf_range(0.65, 1.35)


func _fire_at(target: Node3D) -> void:
	_mag_ammo -= 1
	_play_anim("fire", 0.04, true)
	var aim_pt := target.global_position + Vector3(0, 1.28, 0)
	var dir := (aim_pt - _muzzle_point.global_position).normalized()
	var spread := 0.055 if not is_ally else 0.065
	dir = (dir + Vector3(randf_range(-spread, spread), randf_range(-spread * 0.7, spread * 0.7), randf_range(-spread, spread))).normalized()

	var root := get_tree().current_scene
	if root:
		var proj := Node3D.new()
		proj.set_script(ProjectileScript)
		root.add_child(proj)
		var dmg := 16.0 if is_ally else 11.0
		proj.setup(_muzzle_point.global_position, dir, 210.0, dmg, self, "ally" if is_ally else "enemy")

	_muzzle_flash.visible = true
	_muzzle_flash.rotation.z = randf() * TAU
	_muzzle_timer = 0.055
	AudioManager.play_3d("shot_outdoor", _muzzle_point.global_position, -7.0, 0.12, 70.0)


func take_ballistic_hit(damage: float, _hit_pos: Vector3, _hit_dir: Vector3, is_headshot: bool = false, is_explosion: bool = false, by_player: bool = true) -> bool:
	if state == State.DEAD:
		return false
	var mult := 2.6 if is_headshot else 1.0
	health -= damage * mult
	if health <= 0.0:
		_die(by_player, is_headshot, is_explosion)
		return true
	state = State.HIT_STAGGER
	_state_timer = 0.28
	_play_anim("hit", 0.05, true)
	return false


func _die(by_player: bool, is_headshot: bool, is_explosion: bool) -> void:
	state = State.DEAD
	velocity = Vector3.ZERO
	_body_col.set_deferred("disabled", true)
	collision_layer = 0
	collision_mask = 0
	if is_instance_valid(_ally_marker):
		_ally_marker.visible = false
	_play_anim("death", 0.08, true)
	if not is_ally:
		GameManager.on_hostile_eliminated(by_player, is_headshot, is_explosion)
	else:
		GameManager.log_event("ALLIÉ À TERRE !", "CRIT")


func _steer_towards(pt: Vector3, speed: float, delta: float) -> void:
	var dir := pt - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.04:
		return
	dir = dir.normalized()
	# 2-whisker forward obstacle avoidance so soldiers NEVER get stuck walking into barriers/walls!
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0, 0.75, 0)
	var q_fwd := PhysicsRayQueryParameters3D.create(origin, origin + dir * 1.45)
	q_fwd.collision_mask = 1
	if not space.intersect_ray(q_fwd).is_empty():
		var right_v := Vector3(-dir.z, 0.0, dir.x)
		var q_r := PhysicsRayQueryParameters3D.create(origin, origin + (dir + right_v).normalized() * 1.6)
		q_r.collision_mask = 1
		dir = right_v if space.intersect_ray(q_r).is_empty() else -right_v
	velocity.x = lerpf(velocity.x, dir.x * speed, delta * 6.5)
	velocity.z = lerpf(velocity.z, dir.z * speed, delta * 6.5)
	_face_point(global_position + dir, delta * 7.0)


func _face_point(world_pt: Vector3, weight: float) -> void:
	var dir := world_pt - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(weight, 0.0, 1.0))


func _update_locomotion_anim() -> void:
	if state == State.DEAD or state == State.HIT_STAGGER:
		return
	if _current_anim == "fire" and _anim_player and _anim_player.is_playing():
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd > 0.45:
		_play_anim("run", 0.14)
	else:
		_play_anim("idle", 0.18)
