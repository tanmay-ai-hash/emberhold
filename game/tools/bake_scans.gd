extends SceneTree
## Turns the CC0 scans in ../tools/polyhaven_download/textures into compressed game textures: <name>_c (colour), <name>_d (normal xy, roughness, occlusion).
## Godot --headless --path . --script res://tools/bake_scans.gd        run again only after changing the list
const PICK := { brick = "castle_brick_07", beam = "rough_wood", siding = "weathered_brown_planks", board = "weathered_planks", greywood = "wood_planks_grey", shingle = "grey_roof_01", rubble = "rock_wall_08", panel = "metal_plate_02", rustskin = "rust_coarse_01", flake = "rusty_metal_04", tin = "rusty_corrugated_iron", drift = "snow_02", crust = "snow_01", linen = "rough_linen", sack = "hessian_230", wool = "poly_wool_herringbone", knit = "knitted_fleece", fleece = "curly_teddy_natural", hide = "brown_leather", hide2 = "fabric_leather_01", strata = "dark_rock", strata2 = "dark_rock_02", crag = "rock_face_03", rind = "bark_brown_02", setts = "cobblestone_floor_08" }
func _initialize() -> void:
	var src := ProjectSettings.globalize_path("res://").path_join("../tools/polyhaven_download/textures"); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tex/scan")); var bytes := 0
	var part := OS.get_cmdline_user_args(); var names := PICK.keys(); var n := int(part[1]) if part.size() > 1 else 1; var k := int(part[0]) if part.size() > 1 else 0
	for i in names.size():
		if i % n != k: continue
		var d := src.path_join(PICK[names[i]]); var c := Image.load_from_file(d + "/diffuse.jpg"); var nm := Image.load_from_file(d + "/nor_gl.jpg"); var arm := Image.load_from_file(d + "/arm.jpg")
		var S := 2048 if names[i] in ["drift", "strata", "strata2", "panel", "brick"] else 1024
		for im: Image in [c, nm, arm]: im.convert(Image.FORMAT_RGBA8); im.resize(S, S, Image.INTERPOLATE_LANCZOS)
		var a := nm.get_data(); var b := arm.get_data()
		for p in range(0, a.size(), 4): a[p + 2] = b[p + 1]; a[p + 3] = b[p] # nx, ny, roughness, occlusion
		var dt := Image.create_from_data(S, S, false, Image.FORMAT_RGBA8, a)
		c.generate_mipmaps(); dt.generate_mipmaps(); c.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGB); dt.compress_from_channels(Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGBA)
		bytes += c.get_data().size() + dt.get_data().size(); ResourceSaver.save(c, "res://tex/scan/%s_c.res" % names[i], ResourceSaver.FLAG_COMPRESS); ResourceSaver.save(dt, "res://tex/scan/%s_d.res" % names[i], ResourceSaver.FLAG_COMPRESS)
	print("SCANS part ", k, " on card: ", bytes / 1048576, " MB"); quit()
