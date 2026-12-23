extends SceneTree
## Packs the people made by tools/blender/people.py into game meshes, bone animation textures and one cloth texture array.
## Godot --headless --path . --script res://tools/build_folk.gd
func _initialize() -> void:
	for who in ["worker", "engineer", "child"]:
		var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://work/people/%s.json" % who)); var f := FileAccess.open("res://work/people/%s.bin" % who, FileAccess.READ)
		for lod in ["hi", "lo"]:
			var n := int(J[lod].v); var ni := int(J[lod].i); var A := []; A.resize(Mesh.ARRAY_MAX)
			var F := func(k: int) -> PackedFloat32Array: return f.get_buffer(n * k * 4).to_float32_array()
			var p: PackedFloat32Array = F.call(3); var nn: PackedFloat32Array = F.call(3); var c: PackedFloat32Array = F.call(4); var m: PackedFloat32Array = F.call(2) if false else PackedFloat32Array(); m = f.get_buffer(n * 8).to_float32_array(); var b := f.get_buffer(n * 4); var w: PackedFloat32Array = F.call(4); var ix := f.get_buffer(ni * 4).to_int32_array()
			var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var W := PackedByteArray(); var I := PackedInt32Array()
			for i in n:
				P.append(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])); N.append(Vector3(nn[i * 3], nn[i * 3 + 1], nn[i * 3 + 2]).normalized()); C.append(Color(sqrt(c[i * 4]), sqrt(c[i * 4 + 1]), sqrt(c[i * 4 + 2]), c[i * 4 + 3])); U.append(Vector2(m[i * 2], m[i * 2 + 1]))
				for k in 4: W.append(clampi(roundi(w[i * 4 + k] * 255.0), 0, 255))
			for i in range(0, ni, 3): I.append_array([ix[i], ix[i + 2], ix[i + 1]])
			A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_CUSTOM0] = b; A[Mesh.ARRAY_CUSTOM1] = W; A[Mesh.ARRAY_INDEX] = I
			var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); ResourceSaver.save(mesh, "res://meshes/%s%s.res" % [who, "" if lod == "hi" else "_lo"], ResourceSaver.FLAG_COMPRESS)
		var bw := int(J.bones) * 3; var fr := int(J.frames); var im := Image.create_from_data(bw, fr, false, Image.FORMAT_RGBAF, f.get_buffer(bw * fr * 16)); ResourceSaver.save(im, "res://meshes/%s_moves.res" % who, ResourceSaver.FLAG_COMPRESS); print("FOLK ", who, " ", J.hi, " ", J.lo, " left over bytes ", f.get_length() - f.get_position())
	var src := ProjectSettings.globalize_path("res://").path_join("../tools/polyhaven_download/textures"); var L: Array[Image] = []
	for s in ["poly_wool_herringbone", "rough_linen", "brown_leather", "curly_teddy_natural", "knitted_fleece", "hessian_230", "rough_wood"]: # one layer each: brightness, normal x, normal y, roughness
		var c := Image.load_from_file(src + "/" + s + "/diffuse.jpg"); var nm := Image.load_from_file(src + "/" + s + "/nor_gl.jpg"); var ar := Image.load_from_file(src + "/" + s + "/arm.jpg"); for q: Image in [c, nm, ar]: q.convert(Image.FORMAT_RGBA8); q.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		var a := c.get_data(); var b := nm.get_data(); var d := ar.get_data(); var sum := 0.0; for i in range(0, a.size(), 4): sum += a[i] * 0.3 + a[i + 1] * 0.59 + a[i + 2] * 0.11
		var mean := sum / (a.size() / 4.0); for i in range(0, a.size(), 4): a[i] = clampi(int((a[i] * 0.3 + a[i + 1] * 0.59 + a[i + 2] * 0.11) / mean * 128.0), 0, 255); a[i + 1] = b[i]; a[i + 2] = b[i + 1]; a[i + 3] = d[i + 1]
		var o := Image.create_from_data(512, 512, false, Image.FORMAT_RGBA8, a); o.generate_mipmaps(); o.compress_from_channels(Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGBA); L.append(o)
	var ta := Texture2DArray.new(); ta.create_from_images(L); for i in L.size(): ResourceSaver.save(L[i], "res://meshes/cloth_%d.res" % i, ResourceSaver.FLAG_COMPRESS)
	print("CLOTH layers ", L.size()); quit()
