extends SceneTree
## Bakes the layered noise the ground and cliffs use into one tiling 1024 texture (64 lattice cells across): one lookup instead of sixteen hashes.
## Godot --headless --path . --script res://tools/bake_noise.gd
func _initialize() -> void:
	var N := 1024; var out := PackedFloat32Array(); out.resize(N * N); var r := RandomNumberGenerator.new(); r.seed = 77; var amp := 0.5
	for o in 4:
		var C := 64 << o; var step := N / C; var H := PackedFloat32Array(); H.resize(C * C)
		for i in C * C: H[i] = r.randf()
		var W := PackedFloat32Array(); for k in step: var f := (k + 0.5) / step; W.append(f * f * (3.0 - 2.0 * f))
		for y in N:
			var j := y / step; var wy := W[y % step]; var a := j * C; var b := ((j + 1) % C) * C
			for i in C:
				var n := (i + 1) % C; var p := lerpf(H[a + i], H[b + i], wy); var q := lerpf(H[a + n], H[b + n], wy); var at := y * N + i * step
				for k in step: out[at + k] += amp * (p + (q - p) * W[k])
		amp *= 0.5
	var im := Image.create_from_data(N, N, false, Image.FORMAT_RF, out.to_byte_array()); im.convert(Image.FORMAT_RH); im.generate_mipmaps(); print("BAKED ", ResourceSaver.save(im, "res://tex/noise.res")); quit()
