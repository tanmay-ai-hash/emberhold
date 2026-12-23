extends SceneTree
## Packs the scans reduced by tools/blender/props.py: meshes/props/<slug>.res plus tex/scan/<slug>_c and _d for the ones that keep their photo skin.
## Godot --headless --path . --script res://tools/build_props.gd
const SKINNED := ["Lantern_01", "wine_barrel_01", "wooden_bucket_01", "wooden_bucket_02", "picke_dirty_01", "rusted_spade_01", "wooden_axe_02", "wooden_crate_01", "wooden_crate_02", "barrel_stove", "dead_tree_trunk", "dead_tree_trunk_02", "tree_stump_01"]
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://meshes/props")); var root_ := ProjectSettings.globalize_path("res://").path_join("../tools/polyhaven_download/models/")
	for fn in DirAccess.get_files_at("res://work/props"):
		if not fn.ends_with(".bin"): continue
		if "--lo" in OS.get_cmdline_user_args(): break
		var slug := fn.get_basename(); var f := FileAccess.open("res://work/props/" + fn, FileAccess.READ); var n := f.get_32(); var ni := f.get_32(); var v := f.get_buffer(n * 36).to_float32_array(); var ix := f.get_buffer(ni * 4).to_int32_array(); var mesh := ArrayMesh.new()
		for part in 2: # 0 body, 1 glass
			var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var map := {}
			for t in range(0, ni, 3):
				if int(v[ix[t] * 9 + 8]) != part: continue
				for k: int in [t, t + 2, t + 1]:
					var q := ix[k]
					if not map.has(q): map[q] = P.size(); var o := q * 9; P.append(Vector3(v[o], v[o + 1], v[o + 2])); N.append(Vector3(v[o + 3], v[o + 4], v[o + 5]).normalized()); U.append(Vector2(v[o + 6], v[o + 7])); C.append(Color(1, 1, 1) if part == 0 else Color(1, 0.55, 0.2))
					I.append(map[q])
			if P.is_empty(): continue
			var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_INDEX] = I; mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
		ResourceSaver.save(mesh, "res://meshes/props/%s.res" % slug, ResourceSaver.FLAG_COMPRESS)
		if slug in SKINNED:
			var d := root_ + slug + "/textures/"; var g := {}
			for t in DirAccess.get_files_at(d): for k in ["diff", "nor_gl", "arm"]: if ("_" + k + "_") in t and not g.has(k): g[k] = Image.load_from_file(d + t)
			if g.size() < 3: print("PROP missing maps ", slug, " ", g.keys(), " ", DirAccess.get_files_at(d)); continue
			for im: Image in g.values(): im.convert(Image.FORMAT_RGBA8); im.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
			var a: PackedByteArray = g.nor_gl.get_data(); var b: PackedByteArray = g.arm.get_data(); for p in range(0, a.size(), 4): a[p + 2] = b[p + 1]; a[p + 3] = b[p]
			var dt := Image.create_from_data(1024, 1024, false, Image.FORMAT_RGBA8, a); var c: Image = g.diff; c.generate_mipmaps(); dt.generate_mipmaps(); c.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGB); dt.compress_from_channels(Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGBA); ResourceSaver.save(c, "res://tex/scan/%s_c.res" % slug, ResourceSaver.FLAG_COMPRESS); ResourceSaver.save(dt, "res://tex/scan/%s_d.res" % slug, ResourceSaver.FLAG_COMPRESS)
		print("PROP ", slug, " surfaces ", mesh.get_surface_count())
	for fn in DirAccess.get_files_at("res://work/props_lo"): # stand-ins for distance and shadows
		var f := FileAccess.open("res://work/props_lo/" + fn, FileAccess.READ); var n := f.get_32(); var ni := f.get_32(); var v := f.get_buffer(n * 36).to_float32_array(); var ix := f.get_buffer(ni * 4).to_int32_array(); var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array()
		for q in n: var o := q * 9; P.append(Vector3(v[o], v[o + 1], v[o + 2])); N.append(Vector3(v[o + 3], v[o + 4], v[o + 5]).normalized()); C.append(Color.WHITE); U.append(Vector2(v[o + 6], v[o + 7]))
		for q in range(0, ni, 3): I.append_array([ix[q], ix[q + 2], ix[q + 1]])
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = I; var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); ResourceSaver.save(mesh, "res://meshes/props/%s_lo.res" % fn.get_basename(), ResourceSaver.FLAG_COMPRESS)
	quit()
