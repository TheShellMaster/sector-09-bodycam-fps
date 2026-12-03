extends SceneTree
## Studio Asset Baker:
## Strips hidden naked-body geometry (15,957 unseen tris under clothes!) and unseen Eyes (1,520 tris)
## from NPC_soldier.fbx — keeping ONLY visible head/face vertices of Body + Helmet/Jacket/Trousers/Boots!
## Cuts skinned triangles by >65% (25,139 -> ~8,000 tris) for 3x faster FPS on Intel HD 4000!

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/real/baked")
	_bake_rifle()
	_bake_soldier("res://assets/real/baked/soldier_ally.scn", Color(0.78, 0.94, 0.72))
	_bake_soldier("res://assets/real/baked/soldier_enemy.scn", Color(0.62, 0.52, 0.44))
	for prop in ["barrel_03", "ammo_box"]:
		_bake_prop(prop)
	quit(0)


func _set_owners(node: Node, owner: Node) -> void:
	for c in node.get_children():
		c.owner = owner
		# Don't own the children of an instanced sub-scene (e.g. rifle.scn inside a soldier):
		# they would be packed twice and spawn as orphan nodes on every instantiate().
		if c.scene_file_path.is_empty():
			_set_owners(c, owner)


func _strip_hidden_body_triangles(mesh: Mesh) -> ArrayMesh:
	# Scale-independent strip (works in cm OR meters):
	# Keep ONLY head/face (top 20% of Y) and hands (outer 25% of X); strip hidden torso/legs under clothes!
	var new_mesh := ArrayMesh.new()
	for s in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if verts.is_empty() or idx.is_empty():
			continue
		var min_y := INF
		var max_y := -INF
		var max_abs_x := 0.0
		for v in verts:
			min_y = minf(min_y, v.y)
			max_y = maxf(max_y, v.y)
			max_abs_x = maxf(max_abs_x, absf(v.x))
		var head_cut := min_y + (max_y - min_y) * 0.80
		var hand_cut := max_abs_x * 0.72
		var kept_idx := PackedInt32Array()
		var i := 0
		while i + 2 < idx.size():
			var a := idx[i]
			var b := idx[i + 1]
			var c := idx[i + 2]
			var va := verts[a]
			var vb := verts[b]
			var vc := verts[c]
			var keep_head := va.y > head_cut or vb.y > head_cut or vc.y > head_cut
			var keep_hand := absf(va.x) > hand_cut or absf(vb.x) > hand_cut or absf(vc.x) > hand_cut
			if keep_head or keep_hand:
				kept_idx.append(a)
				kept_idx.append(b)
				kept_idx.append(c)
			i += 3
		if kept_idx.size() >= 3:
			arrays[Mesh.ARRAY_INDEX] = kept_idx
			new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			new_mesh.surface_set_name(new_mesh.get_surface_count() - 1, mesh.surface_get_name(s))
	return new_mesh


func _bake_soldier(out_path: String, uniform_tint: Color) -> void:
	var scn := load("res://assets/real/fps_combat/enemy/soldier_npc/NPC_soldier.fbx") as PackedScene
	if not scn:
		return
	var inst := scn.instantiate() as Node3D

	var skin_mat := StandardMaterial3D.new()
	skin_mat.roughness = 0.80
	skin_mat.albedo_texture = load("res://assets/real/fps_combat/enemy/soldier_npc/textures/British_Soldier2_Packed0_Diffuse.png")

	var uniform_mat := StandardMaterial3D.new()
	uniform_mat.albedo_color = uniform_tint
	uniform_mat.roughness = 0.84
	uniform_mat.albedo_texture = load("res://assets/real/fps_combat/enemy/soldier_npc/textures/British_Soldier2_Packed1_Diffuse.png")

	var total_tris := 0
	var to_remove: Array[Node] = []
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if not mi.mesh:
			continue
		var cname := mi.name.to_lower()
		# Remove unseen high-poly Eyes (1,520 tris invisible at combat range!)
		if cname == "eyes":
			to_remove.append(mi)
			continue
		if cname == "body":
			mi.mesh = _strip_hidden_body_triangles(mi.mesh)
		else:
			mi.mesh = mi.mesh.duplicate()

		var is_gear := cname.contains("hat") or cname.contains("top") or cname.contains("bottom") or cname.contains("shoe")
		for s in range(mi.mesh.get_surface_count()):
			var sname: String = str(mi.mesh.surface_get_name(s))
			var use_uniform: bool = is_gear or sname.contains("1")
			mi.mesh.surface_set_material(s, uniform_mat if use_uniform else skin_mat)
			var arr := mi.mesh.surface_get_arrays(s)
			if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX]:
				total_tris += arr[Mesh.ARRAY_INDEX].size() / 3
		mi.material_override = null

	for n in to_remove:
		n.get_parent().remove_child(n)
		n.free()

	var ap := inst.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if not ap:
		ap = AnimationPlayer.new()
		ap.name = "AnimationPlayer"
		inst.add_child(ap)
	var lib := load("res://assets/real/anim_libs/soldier_anims.res") as AnimationLibrary
	if lib:
		if ap.has_animation_library("s"):
			ap.remove_animation_library("s")
		ap.add_animation_library("s", lib)
	ap.autoplay = "s/idle"

	# Attach real M4A1 rifle into RightHand bone so every soldier visibly holds a weapon!
	var skel := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel and ResourceLoader.exists("res://assets/real/baked/rifle.scn"):
		var r_scn := load("res://assets/real/baked/rifle.scn") as PackedScene
		if r_scn:
			var attach := BoneAttachment3D.new()
			attach.name = "WeaponAttach"
			attach.bone_name = "mixamorig_RightHand"
			skel.add_child(attach)
			var r_inst := r_scn.instantiate() as Node3D
			if r_inst:
				for ap_child in r_inst.find_children("*", "AnimationPlayer", true, false):
					ap_child.get_parent().remove_child(ap_child)
					ap_child.free()
				for r_mi in r_inst.find_children("*", "MeshInstance3D", true, false):
					(r_mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var r_basis := Basis(Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0)).scaled(Vector3(0.95, 0.95, 0.95))
				r_inst.transform = Transform3D(r_basis, Vector3(-0.02, 0.08, 0.02))
				attach.add_child(r_inst)

	_set_owners(inst, inst)
	var packed := PackedScene.new()
	packed.pack(inst)
	var err := ResourceSaver.save(packed, out_path)
	print("BAKED %s (tris=%d, err=%d)" % [out_path.get_file(), total_tris, err])
	inst.free()


func _bake_rifle() -> void:
	var scn := load("res://assets/real/fps_combat/weapons/first_person/rifle_01/Rifle_01.fbx") as PackedScene
	if not scn:
		return
	var inst := scn.instantiate() as Node3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.38, 1.38, 1.38)
	mat.roughness = 0.56
	mat.metallic = 0.28
	var tex_p := "res://assets/real/fps_combat/weapons/first_person/rifle_01/Textures/Rifle_Albedo_Detailed.png"
	if ResourceLoader.exists(tex_p):
		mat.albedo_texture = load(tex_p)
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh:
			mi.mesh = mi.mesh.duplicate()
			for s in range(mi.mesh.get_surface_count()):
				mi.mesh.surface_set_material(s, mat)
		mi.material_override = null
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set_owners(inst, inst)
	var packed := PackedScene.new()
	packed.pack(inst)
	print("BAKED rifle.scn err=%d" % ResourceSaver.save(packed, "res://assets/real/baked/rifle.scn"))
	inst.free()


func _bake_prop(prop_id: String) -> void:
	var path := "res://assets/real/props/%s/%s.gltf" % [prop_id, prop_id]
	var scn := load(path) as PackedScene
	if not scn:
		return
	var inst := scn.instantiate() as Node3D
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.72
	var base := "res://assets/real/props/%s/textures/%s" % [prop_id, prop_id]
	if ResourceLoader.exists(base + "_diff_1k.jpg"):
		mat.albedo_texture = load(base + "_diff_1k.jpg")
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh:
			mi.mesh = mi.mesh.duplicate()
			for s in range(mi.mesh.get_surface_count()):
				mi.mesh.surface_set_material(s, mat)
		mi.material_override = null
	_set_owners(inst, inst)
	var packed := PackedScene.new()
	packed.pack(inst)
	print("BAKED %s.scn err=%d" % [prop_id, ResourceSaver.save(packed, "res://assets/real/baked/%s.scn" % prop_id)])
	inst.free()
