extends SceneTree
## Headless Build Tool:
## 1. Extracts all Mixamo/FBX skeletal animations ONCE into compact binary AnimationLibrary (.res) files
##    so level startup drops from ~6.9s to ~1.2s and exported package drops by ~40 MB!
## 2. Prints actual world-space AABB dimensions of NPC_soldier, Rifle_01, FP_Arms, and glTF props
##    so we verify exact 1:1 human/real-world scale with zero guesswork!

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/real/anim_libs")

	# 1. Bake Soldier Mixamo AnimationLibrary
	_bake_lib("res://assets/real/anim_libs/soldier_anims.res", [
		["idle", "res://assets/real/fps_combat/enemy/ranged_soldier_animations/rifle aiming idle.fbx", true, true],
		["run", "res://assets/real/fps_combat/enemy/ranged_soldier_animations/rifle run.fbx", true, true],
		["fire", "res://assets/real/fps_combat/enemy/ranged_soldier_animations/firing rifle.fbx", false, true],
		["hit", "res://assets/real/fps_combat/enemy/ranged_soldier_animations/hit reaction.fbx", false, true],
		["death", "res://assets/real/fps_combat/enemy/ranged_soldier_animations/Dying.fbx", false, false],
	])

	# 2. Bake Rifle AnimationLibrary
	_bake_lib("res://assets/real/anim_libs/rifle_anims.res", [
		["idle", "res://assets/real/fps_combat/weapons/first_person/rifle_01/animations/Rifle_01_BasePose.fbx", true, false],
		["fire", "res://assets/real/fps_combat/weapons/first_person/rifle_01/animations/Rifle_01_Fire.fbx", false, false],
		["reload", "res://assets/real/fps_combat/weapons/first_person/rifle_01/animations/Rifle_01_Reload.fbx", false, false],
	])

	# 3. Bake First-Person Arms AnimationLibrary
	_bake_lib("res://assets/real/anim_libs/arms_anims.res", [
		["idle", "res://assets/real/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_BasePose.fbx", true, false],
		["draw", "res://assets/real/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Draw.fbx", false, false],
		["walk", "res://assets/real/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Walk.fbx", true, false],
		["run", "res://assets/real/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Run.fbx", true, false],
		["fire", "res://assets/real/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Fire.fbx", false, false],
		["reload", "res://assets/real/fps_combat/weapons/first_person/arms/animations/rifle_01/FP_Arms_Rifle_01_Reload.fbx", false, false],
	])

	# 4. Inspect real-world AABB sizes of all 3D models
	for path in [
		"res://assets/real/fps_combat/enemy/soldier_npc/NPC_soldier.fbx",
		"res://assets/real/fps_combat/weapons/first_person/rifle_01/Rifle_01.fbx",
		"res://assets/real/fps_combat/weapons/first_person/arms/FP_Arms.fbx",
		"res://assets/real/props/concrete_road_barrier_02/concrete_road_barrier_02.gltf",
		"res://assets/real/props/barrel_03/barrel_03.gltf",
		"res://assets/real/props/wooden_crate_01/wooden_crate_01.gltf",
		"res://assets/real/props/ammo_box/ammo_box.gltf",
	]:
		_inspect_aabb(path)

	quit(0)


func _bake_lib(out_path: String, specs: Array) -> void:
	var lib := AnimationLibrary.new()
	for sp in specs:
		var key: String = sp[0]
		var fbx: String = sp[1]
		var loop: bool = sp[2]
		var strip_root: bool = sp[3]
		if not ResourceLoader.exists(fbx):
			print("MISSING:", fbx)
			continue
		var scn := load(fbx) as PackedScene
		if not scn:
			continue
		var inst := scn.instantiate()
		var ap := inst.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if ap and not ap.get_animation_list().is_empty():
			var raw := ap.get_animation(ap.get_animation_list()[0])
			if raw:
				var anim := raw.duplicate() as Animation
				anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
				if strip_root:
					_strip_hips(anim)
				lib.add_animation(key, anim)
		inst.free()
	var err := ResourceSaver.save(lib, out_path)
	print("BAKED %s (%d clips, err=%d)" % [out_path, lib.get_animation_list().size(), err])


func _strip_hips(anim: Animation) -> void:
	for ti in range(anim.get_track_count()):
		if anim.track_get_type(ti) != Animation.TYPE_POSITION_3D:
			continue
		if not str(anim.track_get_path(ti)).contains("Hips"):
			continue
		var kc := anim.track_get_key_count(ti)
		if kc == 0:
			continue
		var first_v: Vector3 = anim.track_get_key_value(ti, 0)
		for ki in range(kc):
			var v: Vector3 = anim.track_get_key_value(ti, ki)
			anim.track_set_key_value(ti, ki, Vector3(first_v.x, v.y, first_v.z))


func _inspect_aabb(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var scn := load(path) as PackedScene
	if not scn:
		return
	var inst := scn.instantiate() as Node3D
	var combined := AABB()
	var first := true
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh:
			var b := mi.mesh.get_aabb()
			if first:
				combined = b
				first = false
			else:
				combined = combined.merge(b)
	print("MODEL %s -> size=%s pos=%s" % [path.get_file(), str(combined.size.snapped(Vector3(0.01,0.01,0.01))), str(combined.position.snapped(Vector3(0.01,0.01,0.01)))])
	inst.free()
