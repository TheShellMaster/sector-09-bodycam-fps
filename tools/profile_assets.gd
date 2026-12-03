extends SceneTree
func _init():
	for p in [
		"res://assets/real/fps_combat/enemy/soldier_npc/NPC_soldier.fbx",
		"res://assets/real/fps_combat/weapons/first_person/rifle_01/Rifle_01.fbx",
		"res://assets/real/fps_combat/weapons/first_person/arms/FP_Arms.fbx",
		"res://assets/real/props/concrete_road_barrier_02/concrete_road_barrier_02.gltf",
		"res://assets/real/props/barrel_03/barrel_03.gltf",
		"res://assets/real/props/wooden_crate_01/wooden_crate_01.gltf",
		"res://assets/real/props/ammo_box/ammo_box.gltf",
		"res://assets/real/hdri/dresden_station_night.hdr",
		"res://assets/real/anim_libs/soldier_anims.res",
		"res://assets/real/anim_libs/rifle_anims.res",
		"res://assets/real/anim_libs/arms_anims.res",
	]:
		var t0 = Time.get_ticks_msec()
		var r = load(p)
		var dt = Time.get_ticks_msec() - t0
		var verts = 0
		if r is PackedScene:
			var inst = r.instantiate()
			for mi in inst.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh:
					for s in range(mi.mesh.get_surface_count()):
						var a = mi.mesh.surface_get_arrays(s)
						if a.size() > Mesh.ARRAY_VERTEX and a[Mesh.ARRAY_VERTEX]:
							verts += a[Mesh.ARRAY_VERTEX].size()
			inst.free()
		print("%4dms | %7d verts | %s" % [dt, verts, p.get_file()])
	quit(0)
