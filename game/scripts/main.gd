extends Node3D
## Emberhold: a 3D test scene. Everything you see and hear is generated here or by tools/synth.ps1.

const LOOK := { # sun angle, sun colour + energy, ambient, fog, sky top, sky low, fog density, lamp strength, exposure
	"dusk": [Vector3(-16, 78, 0), Color(0.62, 0.72, 0.92), 1.1, Color(0.27, 0.36, 0.5), 0.62, Color(0.2, 0.26, 0.34), Color(0.04, 0.06, 0.1), Color(0.3, 0.34, 0.4), 0.0085, 1.0, 1.0],
	"day": [Vector3(-23, 62, 0), Color(1.0, 0.89, 0.77), 2.35, Color(0.40, 0.53, 0.72), 0.82, Color(0.47, 0.56, 0.66), Color(0.17, 0.25, 0.36), Color(0.56, 0.64, 0.73), 0.0034, 0.42, 1.0],
	"night": [Vector3(-40, 85, 0), Color(0.5, 0.63, 0.92), 0.85, Color(0.17, 0.24, 0.37), 0.72, Color(0.08, 0.11, 0.2), Color(0.008, 0.012, 0.035), Color(0.06, 0.085, 0.16), 0.009, 1.15, 1.1],
}
const MOUTH := [Vector3(0, 1.56, 0.17), Vector3(0, 1.48, 0.17), Vector3(0, 0.96, 0.15)]
const LANES := [ # the only streets. The first is the main one, from the gorge mouth to the far bend
	[Vector2(12, 74), Vector2(10, 62), Vector2(5, 50), Vector2(6, 38), Vector2(15, 27), Vector2(26, 17), Vector2(30, 3), Vector2(25, -12), Vector2(13, -22), Vector2(3, -34), Vector2(8, -48), Vector2(18, -60)],
	[Vector2(15, 27), Vector2(1, 25), Vector2(-14, 21), Vector2(-24, 9), Vector2(-24, -8), Vector2(-14, -20), Vector2(3, -34)],
	[Vector2(30, 3), Vector2(37, -1), Vector2(44, -5), Vector2(47, -13)], [Vector2(26, 17), Vector2(37, 22), Vector2(43, 29), Vector2(43, 37)],
	[Vector2(6, 41), Vector2(1, 42.5), Vector2(-2.6, 42)], [Vector2(1, 25), Vector2(0, 16.6)], [Vector2(43, 37), Vector2(39, 40.5), Vector2(36, 42)]]
const HEAP := Vector3(-12.5, 0, 41); const YARD := Vector3(29.5, 0, 43); const SCRAP := Vector3(44, 0, -21); const FIRES := [Vector3(20.5, 0, 31.5), Vector3(-11, 0, 28.5), Vector3(34, 0, 8.5), Vector3(18, 0, -28)]
var plots: Array = []; var spurs: Array = []; var spur_ids: Array = []; var town: Town; var game: Node; var hearth := {}; var flame_nodes: Array = []; var smoke_nodes: Array = []; var ground_mat: ShaderMaterial; var icy_mat: ShaderMaterial; var prop_cache := {}
var walks: Array = []; var homes: Array = []; var crowds: Array = []; var shades: Array = []; var boards := PackedFloat32Array(); var net := AStar3D.new(); var spinners: Array = []; var distant: Array = []; var noise_tex: ImageTexture; var breath: MultiMesh; var breath_mat: ShaderMaterial; var scans := {}; var hung: Array = []

var storm := 0.0; var storm_goal := 0.0; var look: Array; var look_goal: Array; var look_name := "day"
var trails: Trails; var env: Environment; var sun: DirectionalLight3D; var sky_mat: ShaderMaterial; var frost: ShaderMaterial; var cam: Camera3D; var lens: CameraAttributesPractical
var mats := {}; var lamps: Array = []; var fires: Array = []; var doors: Array = []; var crowd: MultiMesh; var folk: Array = []; var walker: Automaton
var snowfall: GPUParticles3D; var blizzard: GPUParticles3D; var drift: GPUParticles3D; var smokes: Array = []; var smoke_mats: Array = []; var t := 0.0; var rng := RandomNumberGenerator.new()
var focus := Vector3(0, 5, 0); var yaw := 0.35; var pitch := -0.42; var dist := 58.0; var focus_g := focus; var yaw_g := yaw; var pitch_g := pitch; var dist_g := dist; var tour := true; var shake := 0.0
var snd := {}; var play := {}; var hint: Label; var shots: Array = []; var shot_t := 0.0; var clang := 3.0; var burst := 0; var sheet: Image

func ground_base(x: float, z: float) -> float: return 0.35 * sin(x * 0.09 + 1.3) * cos(z * 0.075) + 0.18 * sin(x * 0.21 - z * 0.17)
func floor_at(p: Vector3) -> float: return ground_base(p.x, p.z) + 0.21 + 0.24 * on_boards(p)
func on_boards(p: Vector3) -> float: # 1 on a walkway, 0 on snow; read from a half-metre grid
	var i := int((p.x + 64) * 2); var j := int((p.z + 80) * 2); return boards[j * 256 + i] if i >= 0 and i < 256 and j >= 0 and j < 320 and not boards.is_empty() else 0.0
func tex(n: String) -> ImageTexture: var im := Image.load_from_file(ProjectSettings.globalize_path("res://tex/%s.png" % n)); im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func polar(deg: float, r: float) -> Vector3: var a := deg_to_rad(deg); return Vector3(sin(a) * r, 0, cos(a) * r)

func _sm(path: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % path)
	if path == "photo": m.set_shader_parameter("linen_c", scan("linen_c")); m.set_shader_parameter("linen_d", scan("linen_d"))
	if path in ["surface", "snowcap", "ground", "gorge", "coal", "photo"]:
		m.set_shader_parameter("noise_tex", noise_tex)
		for k in ["drift", "crust", "setts", "strata", "strata2"]: m.set_shader_parameter(k + "_c", scan(k + "_c")); m.set_shader_parameter(k + "_d", scan(k + "_d"))
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m

## Scanned skins: scan, tiles per metre, brightness, how far the paint colour takes over, paint colour, mean brightness of the scan, metal, polish, rust, snow, relief, turned
const SKINS := {
	brick = ["brick", Vector2(0.42, 0.42), 1.05, 0.0, Color.WHITE, 0.1, 0.0, 0.0, 0.0, 0.8, 1.2, false], timber = ["beam", Vector2(0.95, 0.95), 0.72, 0.25, Color(0.3, 0.23, 0.18), 0.16, 0.0, 0.0, 0.0, 1.0, 1.15, true],
	plankphoto = ["beam", Vector2(0.8, 0.8), 0.9, 0.3, Color(0.36, 0.3, 0.25), 0.16, 0.0, 0.0, 0.0, 0.45, 1.2, true], bark = ["rind", Vector2(0.8, 0.8), 0.7, 0.5, Color(0.22, 0.19, 0.17), 0.1, 0.0, 0.0, 0.0, 0.9, 1.3, false],
	slate = ["rubble", Vector2(0.5, 0.5), 1.15, 0.35, Color(0.2, 0.22, 0.25), 0.09, 0.0, 0.0, 0.0, 1.0, 1.4, false], roof = ["shingle", Vector2(0.16, -0.16), 0.75, 0.3, Color(0.16, 0.17, 0.2), 0.15, 0.0, 0.0, 0.0, 1.0, 1.4, false],
	iron = ["flake", Vector2(0.6, 0.6), 0.6, 0.86, Color(0.085, 0.09, 0.105), 0.12, 0.85, 0.3, 0.2, 1.0, 0.8, false], plate = ["panel", Vector2(0.42, 0.42), 0.85, 0.8, Color(0.088, 0.093, 0.108), 0.11, 0.82, 0.35, 0.1, 0.75, 1.3, false],
	steel = ["panel", Vector2(0.7, 0.7), 1.2, 0.5, Color(0.27, 0.28, 0.3), 0.11, 0.85, 0.35, 0.4, 0.8, 0.8, false], bronze = ["panel", Vector2(0.55, 0.55), 1.2, 0.85, Color(0.30, 0.205, 0.105), 0.11, 0.92, 0.5, 0.05, 0.6, 0.6, false],
	brass = ["panel", Vector2(0.9, 0.9), 1.2, 0.88, Color(0.5, 0.33, 0.14), 0.11, 0.95, 0.65, 0.15, 0.6, 0.45, false], copper = ["rustskin", Vector2(0.8, 0.8), 1.1, 0.6, Color(0.42, 0.2, 0.12), 0.16, 0.95, 0.6, 0.15, 0.5, 0.5, false],
	rustphoto = ["rustskin", Vector2(0.7, 0.7), 0.7, 0.2, Color(0.24, 0.11, 0.06), 0.16, 0.35, 0.0, 0.8, 0.45, 1.2, false], tin = ["tin", Vector2(0.6, 0.6), 0.9, 0.1, Color(0.25, 0.12, 0.08), 0.07, 0.5, 0.0, 0.5, 0.6, 1.4, false],
	door = ["flake", Vector2(0.45, 0.45), 0.8, 0.6, Color(0.24, 0.05, 0.028), 0.12, 0.45, 0.0, 0.4, 0.3, 1.2, false], cloth = ["sack", Vector2(1.6, 1.6), 0.8, 0.4, Color(0.3, 0.26, 0.21), 0.2, 0.0, 0.0, 0.0, 0.9, 1.0, false] }

func scan(n: String) -> ImageTexture: # colour is <n>_c, relief is <n>_d
	if not scans.has(n): scans[n] = ImageTexture.create_from_image(load("res://tex/scan/%s.res" % n))
	return scans[n]
func _skin(k: String) -> ShaderMaterial:
	var q: Array = SKINS[k]; return _sm("surface", { scan_c = scan(q[0] + "_c"), scan_d = scan(q[0] + "_d"), scan_scale = q[1], gain = q[2], keep = q[3], tint = q[4], mean = q[5], metal = q[6], polish = q[7], rusty = q[8], snow = q[9], relief = q[10], turn = q[11] })

func _ready() -> void:
	rng.seed = 11; look = LOOK.day.duplicate(); look_goal = LOOK.day
	var S := func(kind: int, c: Color, snow := 1.0) -> ShaderMaterial: return _sm("surface", { kind = kind, tint = c, snow = snow })
	noise_tex = ImageTexture.create_from_image(load("res://tex/noise.res"))
	mats = { coal = _sm("coal"), glow = _sm("glow"), snow = _sm("snowcap"), snowflat = _sm("snowcap"), rock = _sm("rock"), crag = _sm("rock", { carve = 1.0 }), body = _sm("people") }
	for k: String in SKINS: mats[k] = _skin(k)
	mats.timberv = mats.timber; var rl := StandardMaterial3D.new(); rl.albedo_color = Color(0.3, 0.3, 0.32); rl.metallic = 0.9; rl.roughness = 0.32; mats.rail = rl; var bl := StandardMaterial3D.new(); bl.albedo_color = Color(0.75, 0.5, 0.2); bl.metallic = 0.9; bl.roughness = 0.3; mats.bell = bl
	var ice := StandardMaterial3D.new(); ice.albedo_color = Color(0.62, 0.76, 0.88); ice.roughness = 0.12; ice.metallic_specular = 0.7; mats.ice = ice
	var horn := StandardMaterial3D.new(); horn.albedo_color = Color(0.5, 0.45, 0.36); horn.roughness = 0.4; mats.horn = horn
	mats.coalphoto = _sm("coal")
	for n in ["crate_label", "crate_cross", "log_end", "gauge", "tent_front", "tent_side", "tent_back", "med_front", "med_side"]: mats[n] = _sm("photo", { pic = tex(n), weave = 1.0 if n.begins_with("tent") or n.begins_with("med") else 0.0, gain = 0.8 if n.begins_with("tent") or n.begins_with("med") else 1.1 })
	mats.grate = _sm("photo", { pic = tex("grate"), lamp = 1.6, relief = 0.0 }); var tl := StandardMaterial3D.new(); tl.albedo_color = Color(0.1, 0.5, 0.45); tl.roughness = 0.9; mats.teal = tl
	var cb := StandardMaterial3D.new(); cb.albedo_color = Color(0.05, 0.05, 0.055); cb.roughness = 0.7; cb.metallic = 0.3; mats.cable = cb; var ce := StandardMaterial3D.new(); ce.albedo_color = Color(0.62, 0.66, 0.64); ce.roughness = 0.25; mats.ceramic = ce; mats.coalbed = _sm("coal", { bed = 1.0 }); mats.coalrock = _sm("coal")
	var gt := { noise_tex = noise_tex, cliff_tex = tex("cliff"), rock_tex = tex("rock"), ice_tex = tex("ice"), snow_tex = tex("snow") }; mats.gorge = _sm("gorge", gt); mats.scree = _sm("gorge", gt); mats.scree.set_shader_parameter("loose", 1.0); mats.outcrop = _sm("gorge", gt); mats.outcrop.set_shader_parameter("loose", 0.75)
	mats.timberv = mats.timber; walks = _plan_walks()
	_sky(); _ground(); _gorge(); _city(); _people(); _weather(); _screen(); _audio()
	town = Town.new(); town.setup(self); game = Game.new(); game.main = self; game.town = town; add_child(game)
	if "shot" in OS.get_cmdline_user_args(): _plan_shots()
	if "paths" in OS.get_cmdline_user_args(): _check_paths()

func _sky() -> void:
	env = Environment.new(); env.background_mode = Environment.BG_SKY; sky_mat = _sm("sky"); env.sky = Sky.new(); env.sky.sky_material = sky_mat; env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true; env.ssao_radius = 1.6; env.ssao_intensity = 2.6; env.ssao_light_affect = 0.25
	env.glow_enabled = true; env.glow_intensity = 0.75; env.glow_strength = 1.05; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.1; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 150; env.volumetric_fog_anisotropy = 0.35; env.volumetric_fog_ambient_inject = 0.35; env.volumetric_fog_detail_spread = 1.6
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_depth_begin = 60; env.fog_depth_end = 260; env.fog_sky_affect = 0.4; env.fog_density = 0.88; env.fog_depth_curve = 0.8
	env.adjustment_enabled = true; env.adjustment_contrast = 1.2; env.adjustment_saturation = 0.88
	var w := WorldEnvironment.new(); w.environment = env; add_child(w)
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 105; sun.light_angular_distance = 1.2; sun.shadow_blur = 2.4; add_child(sun)
	cam = Camera3D.new(); cam.fov = 38; cam.near = 0.3; cam.far = 950; add_child(cam); cam.make_current(); lens = CameraAttributesPractical.new(); lens.dof_blur_far_transition = 30; lens.dof_blur_amount = 0.05; cam.attributes = lens

func _ground() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(Trails.SIZE, Trails.SIZE); vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_hdr_2d = true; vp.disable_3d = true; add_child(vp); trails = Trails.new(); vp.add_child(trails)
	var bd := Image.create_from_data(256, 320, false, Image.FORMAT_RF, boards.to_byte_array()); bd.resize(64, 80, Image.INTERPOLATE_TRILINEAR)
	var p := PlaneMesh.new(); p.size = Vector2(120, 120); p.subdivide_width = 300; p.subdivide_depth = 300; var m := MeshInstance3D.new(); m.mesh = p; m.material_override = _sm("ground", { noise_tex = noise_tex, trails = vp.get_texture(), snow_tex = tex("snow"), coal_at = Vector2(HEAP.x, HEAP.z), planks = ImageTexture.create_from_image(bd) }); m.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 5, 120)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	ground_mat = m.material_override; var ap := PlaneMesh.new(); ap.size = Vector2(150, 280); ap.subdivide_width = 120; ap.subdivide_depth = 220; var am := MeshInstance3D.new(); am.mesh = ap; am.position.y = -0.1; am.material_override = m.material_override; am.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; am.custom_aabb = AABB(Vector3(-75, -3, -140), Vector3(150, 6, 280)); add_child(am)
	var far := PlaneMesh.new(); far.size = Vector2(700, 700); var f := MeshInstance3D.new(); f.mesh = far; f.position.y = -1.4; f.material_override = mats.snowflat; add_child(f)

func _gorge() -> void: # a natural ravine: two broken cliff walls, frozen falls, fallen rock
	for q in [[Gorge.WEST, false, 5], [Gorge.EAST, true, 23]]:
		var m := MeshInstance3D.new(); m.mesh = Gorge.wall(q[0], q[1], q[2]); m.material_override = mats.gorge; add_child(m)
	var kinds := []; for i in 5: kinds.append([] as Array[Transform3D])
	for q in [[Gorge.WEST, 1.0], [Gorge.EAST, -1.0]]:
		var L := Gorge.line(q[0])
		for i in range(12, L.size() - 12, 2):
			if absf(L[i].z) > 100 or rng.randf() < 0.45: continue
			var t := (L[i + 6] - L[i - 6]).normalized(); var inn: Vector3 = Vector3.UP.cross(t) * -q[1]; var s := 0.25 + pow(rng.randf(), 4.0) * 2.6; var p: Vector3 = L[i] + inn * (rng.randf_range(-3.5, 5.0) - s * 0.5); p.y = ground_base(p.x, p.z) + maxf(0.0, -(p - L[i]).dot(inn)) * 0.45 + s * 0.2
			if on_boards(p + Vector3(inn.x, 0, inn.z)) > 0 or on_boards(p) > 0 or on_plot(p, 5.2): continue
			kinds[rng.randi() % 5].append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * 6, rng.randf() * 0.6)).scaled(Vector3(s, s * rng.randf_range(0.7, 1.3), s)), p))
	for i in 5: # fallen rock: scanned boulders, each brought to about two metres across
		var slug: String = ["namaqualand_boulder_02", "namaqualand_boulder_03", "namaqualand_boulder_04", "boulder_01", "namaqualand_boulder_06"][i]; var b: Mesh = load("res://meshes/props/%s.res" % slug); var k := 2.0 / maxf(b.get_aabb().size.x, b.get_aabb().size.z)
		var X: Array = kinds[i].map(func(x: Transform3D) -> Transform3D: return x.translated_local(Vector3(0, -0.35, 0)) * Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO)); _scatter(load("res://meshes/props/%s_lo.res" % slug), mats.scree, X.filter(func(x: Transform3D) -> bool: return x.basis.get_scale().x < 0.75 * k)); _rocks(slug, mats.scree, X.filter(func(x: Transform3D) -> bool: return x.basis.get_scale().x >= 0.75 * k), 45.0)
	var face := []; for i in 5: face.append([]) # scanned cliff sections stand proud of the walls wherever the rock is bare
	for q in [[Gorge.WEST, 1.0, 5], [Gorge.EAST, -1.0, 23]]:
		var L := Gorge.line(q[0]); var ice := FastNoiseLite.new(); ice.seed = q[2]; ice.frequency = 0.03; ice.fractal_octaves = 4; var last := -99
		for i in range(14, L.size() - 14):
			if absf(L[i].z) > 125 or i - last < 13 or ice.get_noise_2d(i * 0.46 * 1.5, 200) > 0.02: continue
			var k := rng.randi() % 5; var t := (L[i + 8] - L[i - 8]).normalized(); var inn: Vector3 = Vector3.UP.cross(t) * -q[1]; var s: float = [1.75, 2.0, 1.35, 2.5, 3.6][k] * rng.randf_range(0.8, 1.35); s *= 0.85; var p: Vector3 = L[i] - inn * s * [5.25, 4.4, 6.6, 3.8, 2.1][k] * rng.randf_range(0.30, 0.40); p.y = ground_base(p.x, p.z) - 0.10 * s * 5.0; last = i
			face[k].append(Transform3D(Basis(Vector3.UP, atan2(inn.x, inn.z) + rng.randf_range(-0.35, 0.35)).scaled(Vector3(s * (-1.0 if rng.randf() < 0.0 else 1.0), s * rng.randf_range(0.9, 1.35), s)), p))
	for i in 5: _rocks(["mountainside", "namaqualand_cliff_01", "namaqualand_cliff_02", "rock_face_01", "rock_face_02"][i], mats.outcrop, face[i], 75.0)
	for q in [[Vector3(-29, 0, 39), 0.9], [Vector3(33, 0, -44), PI + 0.5]]: _place(Models.scaffold(int(q[1] * 10) + 300, 4), q[0], q[1])

var into: Node3D = self
func _rocks(slug: String, mat: Material, xs: Array, far: float) -> void: # full scan close by, light stand-in beyond "far" and for every shadow; sorted into 40 m cells so each can switch on its own
	var cells := {}; for x: Transform3D in xs: var c := Vector2i(roundi(x.origin.x / 40.0), roundi(x.origin.z / 40.0)); if not cells.has(c): cells[c] = []
	for x: Transform3D in xs: cells[Vector2i(roundi(x.origin.x / 40.0), roundi(x.origin.z / 40.0))].append(x)
	var hi: Mesh = load("res://meshes/props/%s.res" % slug); var lo: Mesh = load("res://meshes/props/%s_lo.res" % slug)
	for c in cells: _scatter(hi, mat, cells[c], false, false, 0.0, far); _scatter(lo, mat, cells[c], true, true, 0.0, far); _scatter(lo, mat, cells[c], true, false, far)

func _scatter(mesh: Mesh, mat: Material, xs: Array, shadows := true, only := false, from := 0.0, to := 0.0) -> void: # only: a plain stand-in that casts the shadow for a detailed twin
	if xs.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = xs.size(); for i in xs.size(): mm.set_instance_transform(i, xs[i])
	var m := MultiMeshInstance3D.new(); m.multimesh = mm; if mat: m.material_override = mat
	m.visibility_range_begin = from; m.visibility_range_end = to; into.add_child(m); if only: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if not shadows: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _many(g: Geo, xs: Array[Transform3D], shadows := true) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = g.mesh(mats); mm.instance_count = xs.size()
	for i in xs.size(): mm.set_instance_transform(i, xs[i])
	var m := MultiMeshInstance3D.new(); m.multimesh = mm; add_child(m)
	if not shadows: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _place(g: Geo, pos: Vector3, yw := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = g.mesh(mats); m.position = pos + Vector3(0, ground_base(pos.x, pos.z), 0); m.rotation.y = yw; add_child(m)
	for l in Models.lamps: hung.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.3), m.transform * l - Vector3(0, 0.13, 0))); _light(m.transform * l, 9.5, 2.1, Color(1.0, 0.6, 0.27)); lamps[-1].fog = 1.2
	Models.lamps.clear()
	return m

func _light(p: Vector3, r: float, e: float, c: Color, shadow := false) -> OmniLight3D:
	var o := OmniLight3D.new(); o.position = p; o.omni_range = r; o.light_color = c; o.omni_attenuation = 1.3; o.shadow_enabled = shadow; o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID; o.light_volumetric_fog_energy = 1.0; o.distance_fade_enabled = not shadow; o.distance_fade_begin = 130; o.distance_fade_length = 30; add_child(o); lamps.append({ n = o, e = e, s = rng.randf() * 50, fog = 1.0 }); return o

func _city() -> void:
	var tw := _place(Tower.build(), Vector3.ZERO); tw.layers = 2; for q in [[-52.0, 7.4], [52.0, 7.4], [128.0, 7.4]]: var n := _place(Tower.governor(), Tower.P(q[0], q[1], 12.9)); n.position.y = 12.9 + ground_base(0, 0); spinners.append(n)
	var up := ground_base(0, 0); _light(Vector3(0, 2.6, 11.4), 19, 6.5, Color(1.0, 0.47, 0.15), true); lamps[-1].fire = 1; lamps[-1].n.shadow_caster_mask = 1 # stands in front of the tower, so the tower never needs drawing into its shadow
	for q in [Vector3(-11, 3, 7), Vector3(11, 3, 7), Vector3(-9, 3, -10), Vector3(9, 3, -10)]: _light(q, 14, 1.5, Color(1.0, 0.58, 0.26)); lamps[-1].fire = 1
	for i in 6: _light(Tower.P(i * 60.0, 7.6, 13.2), 8, 1.7, Color(1.0, 0.6, 0.28))
	_light(Vector3(0, 31.5, 0), 40, 9, Color(1.0, 0.45, 0.14)); lamps[-1].fire = 1; _light(Vector3(0, 25.6, 0), 11, 3.0, Color(1.0, 0.5, 0.2)); lamps[-1].fire = 1
	_flame(Vector3(0, 30.6, 0), 3.6); _flame(Vector3(0.9, 29.9, 0.6), 2.3); _flame(Vector3(-0.9, 29.8, -0.5), 2.4); _flame(Vector3(0.2, 29.7, -1.0), 2.0); _embers(Vector3(0, 29.6, 0)); smoke(self, Vector3(0, 32.4 + up, 0), 70, 1.7, 6.5, 5.0, Color(0.62, 0.6, 0.6, 0.5), 1.4)
	for i in Tower.STACKS: var p := Tower.P(i * 45.0 + 22.5, 6.75, Tower.TOP); _flame(p + Vector3(0, 0.75, 0), 1.15); smoke(self, p + Vector3(0, 1.3 + up, 0), 46, 0.95, 7.0, 4.6, Color(0.82, 0.81, 0.82, 0.55), 0.5); if i % 2: _flame(Tower.P(i * 45.0 + 45.0, 5.6, 26.6), 0.6)
	for q in [Tower.P(-78, 11.3, 7.4), Tower.P(78, 11.3, 7.4), Tower.P(52, 13.6, 0.4), Tower.P(-97, 15.6, 0.4), Tower.P(146, 11.8, 0.4)]: smoke(self, q + Vector3(0, up, 0), 18, 0.5, 2.4, 2.4, Color(0.88, 0.9, 0.95, 0.3), 0.0)
	for l in lamps: l.full = l.e
	hearth = { flames = flame_nodes.duplicate(), smokes = smoke_nodes.duplicate(), lamps = lamps.duplicate() }
	for i in walks.size(): _place(Camp.boardwalk(walks[i].fine, 61 + i, self, walks[i].half, i), Vector3(0, -ground_base(0, 0), 0))
	for w in walks: # lamps keep to alternate sides, clear of the planks
		if w.half < 1.3: continue
		for k in range(8, w.fine.size() - 6, 42):
			var d: Vector3 = (w.fine[k + 1] - w.fine[k - 1]).normalized(); var sd := 1.0 if (k / 42) % 2 else -1.0; var p: Vector3 = w.fine[k] + d.cross(Vector3.UP) * sd * 2.15
			if on_boards(p) == 0.0: _place(Models.lamp_post(), p, atan2(d.x, d.z) + (PI if sd > 0 else 0.0))
	_dress(); _landmarks(); _props()
	for p: Vector3 in FIRES: _place(Models.brazier(), p); fires.append(p); _light(p + Vector3(0, 1.5, 0), 9, 3.2, Color(1.0, 0.52, 0.18)); lamps[-1].fire = 1; _flame(p + Vector3(0, 1.62, 0), 1.0)

func _coal(holder: Node3D, heaps: Array, sd: int) -> void: # three grades: chipped lumps you can walk up to, middling blocks, and slack
	var shapes := 6; var B := Camp.coal_blocks(sd, shapes, heaps); if not mats.has("coalhi"): mats.coalhi = _sm("coal", { facet = 0.12 }); mats.coalmid = _sm("coal", { facet = 0.35 }); for i in shapes: prop_cache["c%d" % i] = [Gorge.rock(400 + i, 12, 18, 0.13), Gorge.rock(420 + i, 11, 9, 0.1), Gorge.rock(400 + i, 12, 5), Gorge.rock(400 + i, 12, 6), Gorge.rock(420 + i, 11, 5), Gorge.rock(440 + i, 10, 6)]
	into = holder
	for i in shapes:
		var big := []; var med := []; var low := []; var R: Array = prop_cache["c%d" % i]
		for x: Transform3D in B[i]: var k := x.basis.get_scale().x; (big if k > 0.21 else (med if k > 0.125 else low)).append(x)
		_scatter(R[0], mats.coalhi, big, false, false, 0.0, 44.0); _scatter(R[1], mats.coalmid, med, false, false, 0.0, 44.0); _scatter(R[2], mats.coalrock, big, true, true, 0.0, 44.0); _scatter(R[3], mats.coalrock, big, true, false, 44.0); _scatter(R[4], mats.coalrock, med, false, false, 44.0); _scatter(R[5], mats.coalrock, low, false)
	into = self

func _landmarks() -> void: # detail across the whole gorge
	var M: PackedVector3Array = walks[0].fine; var at := func(k: int) -> Array: var d := (M[k + 2] - M[k - 2]).normalized(); return [M[k], atan2(d.x, d.z), d.cross(Vector3.UP)]
	for z in [51.0, -42.0]: # timber bridges over the main street
		var k := 10; for i in range(10, M.size() - 10): if absf(M[i].z - z) < absf(M[k].z - z): k = i
		var q: Array = at.call(k); _place(Dress.gantry(int(z) + 100), q[0], q[1] + (PI if z < 0 else 0.0))
	for q in [[Vector3(33.5, 0, 14.2), 0.4], [Vector3(38, 0, -12), 1.9], [Vector3(-26, 0, 41), -0.6]]: if not on_plot(q[0], 5.0): _place(Dress.winch(310), q[0], q[1])
	var prev := Vector3.INF # telegraph line follows the main street
	for k in range(12, M.size() - 6, 52):
		var q: Array = at.call(k); var p: Vector3 = q[0] + q[2] * 4.6; if on_boards(p) > 0 or not _open(p, 2.0): p = q[0] - q[2] * 4.6
		if on_boards(p) > 0 or not _open(p, 2.0): continue
		p.y = ground_base(p.x, p.z); _place(Dress.pole(320), Vector3(p.x, 0, p.z), q[1]); if prev != Vector3.INF: _place(Dress.wires(prev, p), Vector3(0, -ground_base(0, 0), 0))
		prev = p
	for q in [[Vector3(-3, 0, 62), 0.5], [Vector3(20, 0, 58), 2.3], [Vector3(27, 0, -56), 1.1], [Vector3(-20, 0, -36), 2.8]]: if not on_plot(q[0], 5.6): _place(Dress.wreck(330 + int(q[0].x)), q[0], q[1])
	for k in range(16, 120, 46): var q: Array = at.call(k); for sd: float in [-1.0, 1.0]: var p: Vector3 = q[0] + q[2] * sd * 6.6; if _open(p, 3.0): _place(Dress.fence(340 + k), p, q[1])
	var tr := [[], [], []]; var ice := [[], [], []]; var tries := 0
	while tr[0].size() + tr[1].size() + tr[2].size() < 46 and tries < 1500: # bare trees keep to the edges
		tries += 1; var L := Gorge.line([Gorge.WEST, Gorge.EAST][tries % 2]); var i := rng.randi_range(20, L.size() - 20); if absf(L[i].z) > 95: continue
		var t := (L[i + 8] - L[i - 8]).normalized(); var inn := Vector3.UP.cross(t) * (-1.0 if tries % 2 == 0 else 1.0); var p := L[i] + inn * rng.randf_range(2.5, 8.0); if _open(p, 2.5): p.y = ground_base(p.x, p.z) + 0.1; tr[tries % 3].append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)), p))
	for i in 3: _many_of(Dress.tree(350 + i * 7), tr[i])
	for q in [[Gorge.WEST, 1.0, 5], [Gorge.EAST, -1.0, 23]]: # broken ice below the frozen falls
		var L := Gorge.line(q[0]); var big := FastNoiseLite.new(); big.seed = q[2]; big.frequency = 0.03; big.fractal_octaves = 4
		for i in range(20, L.size() - 20): if absf(L[i].z) < 100 and big.get_noise_2d(i * 0.46 * 1.5, 200) > 0.13 and rng.randf() < 0.5:
			var t := (L[i + 8] - L[i - 8]).normalized(); var inn: Vector3 = Vector3.UP.cross(t) * -q[1]; var s := 0.2 + pow(rng.randf(), 3.0) * 1.5; var p := L[i] + inn * rng.randf_range(-2.5, 5.0); p.y = ground_base(p.x, p.z) + maxf(0.0, 2.2 - (p - L[i]).dot(inn) * 0.45) * 0.5; if on_boards(p) == 0 and not on_plot(p, 5.0): ice[i % 3].append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 6, rng.randf() * 6, rng.randf() * 6)).scaled(Vector3(s * 0.7, s, s * 0.8)), p))
	var im: ShaderMaterial = mats.scree.duplicate(); im.set_shader_parameter("icy", 1.0); icy_mat = im; for i in 3: _scatter(Gorge.rock(480 + i, 9, 9), im, ice[i])
	var pk := MeshInstance3D.new(); pk.mesh = Dress.peaks(8); pk.material_override = mats.gorge; pk.position.y = -8; pk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(pk)

func _open(p: Vector3, m: float) -> bool: return not on_plot(p, m + 4.6) and clear_of(p, m) if absf(p.z) < 58 else on_boards(p) == 0.0

func _many_of(g: Geo, xs: Array) -> void: var t: Array[Transform3D] = []; t.assign(xs); if not t.is_empty(): _many(g, t)

func prop(slug: String, xs: Array, snow := 0.7, gain := 0.8) -> void: # a scanned object, any number of times
	if not xs.is_empty(): _scatter(prop_mesh(slug, snow, gain), null, xs)
func prop_mesh(slug: String, snow := 0.7, gain := 0.8) -> Mesh:
	if prop_cache.has(slug): return prop_cache[slug]
	var m: Mesh = load("res://meshes/props/%s.res" % slug).duplicate(); m.surface_set_material(0, _sm("surface", { scan_c = scan(slug + "_c"), scan_d = scan(slug + "_d"), scan_scale = Vector2.ONE, gain = gain, relief = 1.2, snow = snow, metal = 0.0 })); if m.get_surface_count() > 1: m.surface_set_material(1, mats.glow)
	prop_cache[slug] = m; return m

func _props() -> void: # the clutter of people living here, all scanned from real objects
	prop("Lantern_01", hung.map(func(x: Transform3D) -> Transform3D: x.basis = x.basis.scaled(Vector3.ONE * 1.25); return x), 0.5, 1.6)
	var S := {}; for k in ["wine_barrel_01", "wooden_bucket_01", "wooden_bucket_02", "wooden_crate_01", "wooden_crate_02", "barrel_stove", "tree_stump_01", "wooden_axe_02", "dead_tree_trunk", "dead_tree_trunk_02"]: S[k] = []
	var put := func(k: String, p: Vector3, yw: float, s := 1.0, up := 0.0, tip := Basis()) -> void: p.y = ground_base(p.x, p.z) + 0.2 + up; S[k].append(Transform3D((Basis(Vector3.UP, yw) * tip).scaled(Vector3.ONE * s), p))
	for h in homes:
		var u := Vector3(sin(h.yaw), 0, cos(h.yaw)); var v := Vector3(u.z, 0, -u.x); var hw := 7.6 if h.front > 8 else 3.3
		for sd: float in [-1.0, 1.0]:
			var o: Vector3 = h.pos + v * sd * (hw + 0.55) + u * (h.front - 1.6 if h.front < 8 else h.front - 3.0); if on_boards(o) > 0 or on_boards(o + v * sd * 0.8) > 0: continue
			match rng.randi() % 4:
				0: put.call("wine_barrel_01", o, rng.randf() * 6); put.call("wine_barrel_01", o + u * -0.95, rng.randf() * 6); put.call("wooden_bucket_01", o + v * sd * 0.65, rng.randf() * 6)
				1: put.call("wooden_crate_02", o, h.yaw + 0.1); put.call("wooden_crate_01", o + Vector3(0, 0, 0), h.yaw + 0.4, 1.0, 0.46); put.call("wooden_bucket_02", o + u * -1.3, 1.0)
				2: put.call("wine_barrel_01", o, 0.0, 1.0, 0.36, Basis(Vector3.BACK, PI / 2)); put.call("wooden_crate_01", o + u * -1.1, h.yaw + 1.4); put.call("wooden_crate_01", o + u * -1.15, h.yaw + 1.2, 0.95, 0.35)
				3: put.call("tree_stump_01", o + v * sd * 0.7, rng.randf() * 6, 0.55); put.call("wooden_axe_02", o + v * sd * 0.7, 1.0, 1.0, 0.62, Basis(Vector3.BACK, 2.7)); put.call("wooden_bucket_02", o + u * -1.2, 2.0)
	for f: Vector3 in FIRES: # a stove-drum and somewhere to sit by each fire
		var a := rng.randf() * TAU; for k in 3: var p := f + Vector3(sin(a + k * 2.1), 0, cos(a + k * 2.1)) * 2.5; if on_boards(p) == 0.0: put.call(["dead_tree_trunk", "wooden_crate_02", "tree_stump_01"][k], p, a + k * 2.1 + PI / 2, [0.75, 1.0, 0.5][k])
	var n := 0; var tries := 0
	while n < 16 and tries < 900: # driftwood and dead trunks half under the snow
		tries += 1; var p := Vector3(rng.randf_range(-48, 48), 0, rng.randf_range(-75, 75)); if not _open(p, 2.6): continue
		put.call(["dead_tree_trunk_02", "dead_tree_trunk", "tree_stump_01"][n % 3], p, rng.randf() * 6, rng.randf_range(0.9, 1.4), -0.12); n += 1
	for k: String in S: prop(k, S[k])

func on_plot(p: Vector3, m: float) -> bool:
	for q in plots: if Vector2(q.pos.x - p.x, q.pos.z - p.z).length_squared() < m * m: return true
	return false
func clear_of(p: Vector3, m: float) -> bool: # nothing important within m metres
	for k in 8: if on_boards(p + polar(k * 45, m)) > 0.0: return false
	if on_plot(p, m + 4.6): return false
	for q: Vector3 in FIRES: if q.distance_to(p) < m + 2.4: return false
	return p.distance_to(HEAP) > m + 10 and p.distance_to(YARD) > m + 7 and p.distance_to(SCRAP) > m + 5 and Vector2(p.x * 0.72, p.z).length() > m + 16

func _dress() -> void: # what people have left lying about, always off the walkways
	var n := 0; var tries := 0
	while n < 15 and tries < 900:
		tries += 1; var w: Dictionary = walks[rng.randi() % walks.size()]; var p: Vector3 = w.fine[rng.randi() % w.fine.size()] + polar(rng.randf() * 360, rng.randf_range(2.8, 6.5))
		if absf(p.z) < 56 and clear_of(p, 1.5): _place(Models.clutter([0, 1, 3, 4, 5, 0][n % 6], 70 + n), p, rng.randf() * 6); n += 1
	var banks: Array[Transform3D] = []
	for h in homes: # snow shovelled off the paths, heaped against the walls
		var u := Vector3(sin(h.yaw), 0, cos(h.yaw)); var v := Vector3(u.z, 0, -u.x); var hw := 8.4 if h.front > 8 else 3.6
		for i in 10: var p: Vector3 = h.pos + v * (-1.0 if i % 2 else 1.0) * (hw + rng.randf_range(0.0, 1.0)) + u * rng.randf_range(-3.6, 2.2); if on_boards(p) == 0.0: banks.append(Transform3D(Basis(Vector3.UP, rng.randf() * 6).scaled(Vector3(rng.randf_range(0.9, 1.9), rng.randf_range(0.3, 0.75), rng.randf_range(0.8, 1.5))), p))
	for w in walks: # and thrown up along the walkway edges
		for k in range(4, w.fine.size() - 4, 5):
			var d: Vector3 = (w.fine[k + 1] - w.fine[k - 1]).normalized(); for sd: float in [-1.0, 1.0]: var p: Vector3 = w.fine[k] + d.cross(Vector3.UP) * sd * (w.half + rng.randf_range(1.0, 1.7)); if rng.randf() < 0.42 and on_boards(p + d.cross(Vector3.UP) * sd * -0.35) == 0.0 and Vector2(p.x * 0.72, p.z).length() > 18: banks.append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.z) + PI / 2).scaled(Vector3(rng.randf_range(0.8, 1.9), rng.randf_range(0.12, 0.36), rng.randf_range(0.4, 0.75))), p))
	for i in banks.size(): banks[i].origin.y = ground_base(banks[i].origin.x, banks[i].origin.z) + 0.1
	_many(Models.mound(), banks, false)

func _flame(p: Vector3, s: float) -> void:
	var q := QuadMesh.new(); q.size = Vector2(1.25, 1.6) * s; q.material = _sm("flame"); var m := MeshInstance3D.new(); m.mesh = q; m.position = p + Vector3(0, ground_base(p.x, p.z), 0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); flame_nodes.append(m)

func _plan_walks() -> Array: # lanes, then a spur of planks from every door to the nearest lane; people walk this network and nothing else
	var out := []; var trace := func(P: Array, half: float) -> void:
		var c := Curve3D.new(); for k in P.size(): var tn: Vector3 = ((P[mini(k + 1, P.size() - 1)] - P[maxi(k - 1, 0)]) as Vector3) * 0.17; c.add_point(P[k], -tn, tn)
		var fine := PackedVector3Array(); var n := maxi(3, int(c.get_baked_length() / 0.3)); for k in n + 1: fine.append(c.sample_baked(c.get_baked_length() * k / n))
		out.append({ fine = fine, half = half })
	for L: Array in LANES: trace.call(L.map(func(v: Vector2) -> Vector3: return Vector3(v.x, 0, v.y)), 1.42)
	var lanes := out.size()
	plots = Plots.lay(out); Sim.load_rules(); Story.load_text(); Sim.map = Plots.rules_map(plots); var only := out.size()
	for p in plots: trace.call([p.door, p.door.lerp(p.way, 0.5), p.way], 0.95)
	spurs = out.slice(only); boards.resize(256 * 320); boards.fill(0.0); for w in out.slice(0, only): raise_boards(w)
	var id := 0; var own := []
	for wi in out.size():
		var last := -1; var F: PackedVector3Array = out[wi].fine
		for k in range(0, F.size(), 3):
			net.add_point(id, F[k]); own.append(wi)
			if last >= 0: net.connect_points(last, id)
			last = id; id += 1
		net.add_point(id, F[-1]); own.append(wi); net.connect_points(last, id); id += 1
	for a in id: for b in range(a + 1, id): if own[a] != own[b] and net.get_point_position(a).distance_squared_to(net.get_point_position(b)) < 1.7: net.connect_points(a, b)
	for k in spurs.size(): spur_ids.append([])
	for k in own.size(): if own[k] >= only: spur_ids[own[k] - only].append(k); net.set_point_disabled(k, true)
	out = out.slice(0, only)
	for p in [Vector3(-2.6, 0, 42), Vector3(0, 0, 16.6), Vector3(36, 0, 42), Vector3(47, 0, -13), Vector3(10, 0, 62), Vector3(18, 0, -60)]: doors.append(net.get_closest_point(p))
	return out

func raise_boards(w: Dictionary) -> void:
	for p: Vector3 in w.fine:
		for a in range(-5, 6): for b in range(-5, 6):
			var i := int((p.x + 64) * 2) + a; var j := int((p.z + 80) * 2) + b; if i < 0 or i > 255 or j < 0 or j > 319: continue
			var e := 1.0 - smoothstep(w.half + 0.05, w.half + 0.5, Vector2(i / 2.0 - 63.75 - p.x, j / 2.0 - 79.75 - p.z).length()); boards[j * 256 + i] = maxf(boards[j * 256 + i], e)
func reset_boards() -> void: # bare lanes again, for a new game
	boards.fill(0.0); for w in walks: raise_boards(w)
	for L in spur_ids: for id in L: net.set_point_disabled(id, true)
	show_boards()
func show_boards() -> void: var bd := Image.create_from_data(256, 320, false, Image.FORMAT_RF, boards.to_byte_array()); bd.resize(64, 80, Image.INTERPOLATE_TRILINEAR); ground_mat.set_shader_parameter("planks", ImageTexture.create_from_image(bd))

func route(a: int, b: int) -> PackedVector3Array: return net.get_point_path(a, b)

func _people() -> void:
	var L: Array[Image] = []; for i in 7: L.append(load("res://meshes/cloth_%d.res" % i))
	var cl := Texture2DArray.new(); cl.create_from_images(L); crowds.clear()
	for w in [["worker", 170], ["engineer", 60], ["child", 70]]:
		var sm := _sm("folk", { cloth = cl, moves = ImageTexture.create_from_image(load("res://meshes/%s_moves.res" % w[0])) }); crowds.append(_crowd(load("res://meshes/%s.res" % w[0]), sm, w[1], 0)); shades.append(_crowd(load("res://meshes/%s_lo.res" % w[0]), sm, w[1], 1)); distant.append(_crowd(load("res://meshes/%s_lo.res" % w[0]), sm, w[1], 0))
	var bq := QuadMesh.new(); bq.size = Vector2(2, 2); breath_mat = _sm("breath"); breath = _crowd(bq, breath_mat, 300, 0)
	for k in 260: # a few stray tracks where someone cut across the snow
		var w: Dictionary = walks[k % walks.size()]; var p: Vector3 = w.fine[rng.randi() % w.fine.size()]; var a := rng.randf() * TAU
		for q in range(5, 5 + rng.randi() % 14): var c := p + Vector3(sin(a), 0, cos(a)) * q * 0.62 + Vector3(cos(a), 0, -sin(a)) * 0.13 * (1 if q % 2 else -1); if on_boards(c) == 0.0: trails.stamp(c, Vector2(0.2, 0.36), a, 0.6)

func _crowd(m: Mesh, mat: Material, n: int, shade := 2) -> MultiMesh: # shade: 0 none, 1 shadow only, 2 both
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = n; var i := MultiMeshInstance3D.new(); i.multimesh = mm; if mat: i.material_override = mat
	i.cast_shadow = [GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, GeometryInstance3D.SHADOW_CASTING_SETTING_ON][shade]; i.custom_aabb = AABB(Vector3(-65, -3, -80), Vector3(130, 10, 160)); add_child(i); return mm

func _walk(dt: float) -> void:
	var used := [[0, 0, 0], [0, 0, 0], [0, 0, 0], 0]
	for i in folk.size():
		var f: Dictionary = folk[i]
		town.step(f, dt); if f.hide: continue
		f.pos.y = floor_at(f.pos); var X := Transform3D(Basis(Vector3.UP, f.yaw).scaled(Vector3.ONE * f.size), f.pos); var D := Color(f.ph, f.act, f.item, f.seed); var away: float = cam.position.distance_squared_to(f.pos); var inview: bool = away < 9.0 or cam.is_position_in_frustum(f.pos + Vector3(0, 1, 0)) or cam.is_position_in_frustum(f.pos) or cam.is_position_in_frustum(f.pos + Vector3(0, 1.8, 0))
		var near := away < 28.0 * 28.0; if inview: var L: MultiMesh = crowds[f.type] if near else distant[f.type]; var c: int = used[f.type][0 if near else 1]; L.set_instance_transform(c, X); L.set_instance_custom_data(c, D); used[f.type][0 if near else 1] = c + 1
		if away < 95.0 * 95.0: var c: int = used[f.type][2]; shades[f.type].set_instance_transform(c, X); shades[f.type].set_instance_custom_data(c, D); used[f.type][2] = c + 1
		if near and inview and f.act != 1: breath.set_instance_transform(used[3], X * Transform3D(Basis(), MOUTH[f.type])); breath.set_instance_custom_data(used[3], Color(0, 0, 1, f.seed)); used[3] += 1
	for k in 3: crowds[k].visible_instance_count = used[k][0]; distant[k].visible_instance_count = used[k][1]; shades[k].visible_instance_count = used[k][2]
	breath.visible_instance_count = used[3]

func smoke(parent: Node, pos: Vector3, n: int, size: float, life: float, rise: float, c: Color, warm: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.position = pos; p.amount = n; p.lifetime = life; p.preprocess = life; p.visibility_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 60, 80)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = size * 0.35; m.direction = Vector3.UP; m.spread = 9; m.initial_velocity_min = rise * 0.8; m.initial_velocity_max = rise * 1.25; m.gravity = Vector3(0.35, 0.05, 0.1); m.damping_min = 0.1; m.damping_max = 0.3; m.angular_velocity_min = -14; m.angular_velocity_max = 14; m.scale_min = size * 0.8; m.scale_max = size * 1.3
	var sc := Curve.new(); sc.max_value = 5; sc.add_point(Vector2(0, 0.7)); sc.add_point(Vector2(1, 4.2)); var sct := CurveTexture.new(); sct.curve = sc; m.scale_curve = sct
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0, 0.08, 0.5, 1]); gr.colors = PackedColorArray([Color(c, 0), c, Color(c, c.a * 0.5), Color(c, 0)]); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var sm := _sm("smoke", { warm_amount = warm }); q.material = sm; p.draw_pass_1 = q; parent.add_child(p); smokes.append(m); smoke_mats.append(sm); if parent == self: smoke_nodes.append(p)
	return p

func _embers(pos: Vector3) -> void:
	var p := GPUParticles3D.new(); p.position = pos; p.amount = 90; p.lifetime = 4; p.visibility_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 50, 60)); var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 1.6; m.direction = Vector3.UP; m.spread = 16; m.initial_velocity_min = 4; m.initial_velocity_max = 9; m.gravity = Vector3(0.6, -0.5, 0.2); m.turbulence_enabled = true; m.turbulence_noise_strength = 2.0; m.scale_min = 0.5; m.scale_max = 1.2; p.process_material = m; smokes.append(m)
	var q := QuadMesh.new(); q.size = Vector2(0.09, 0.09); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(1, 0.45, 0.12); s.emission_enabled = true; s.emission = Color(1, 0.35, 0.08); s.emission_energy_multiplier = 7; s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = s; p.draw_pass_1 = q; add_child(p)

func _weather() -> void:
	var make := func(n: int, box: Vector3, quad: Vector2, a: float, life: float) -> GPUParticles3D:
		var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.preprocess = life; p.visibility_aabb = AABB(Vector3(-70, -40, -70), Vector3(140, 80, 140)); p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.direction = Vector3(0, -1, 0); m.spread = 12; m.initial_velocity_min = 1.2; m.initial_velocity_max = 2.4; m.gravity = Vector3.ZERO; m.scale_min = 0.5; m.scale_max = 1.4; m.turbulence_enabled = true; m.turbulence_noise_strength = 0.8; m.turbulence_noise_scale = 4.0; m.turbulence_influence_min = 0.03; m.turbulence_influence_max = 0.1; p.process_material = m
		var q := QuadMesh.new(); q.size = quad; var s := StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(0.85, 0.9, 1.0, a); var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1, 0.5); var gr := Gradient.new(); gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)]); g.gradient = gr; s.albedo_texture = g; s.roughness = 1.0; q.material = s; p.draw_pass_1 = q; add_child(p); return p
	snowfall = make.call(15000, Vector3(45, 22, 45), Vector2(0.075, 0.075), 0.85, 7.0); drift = make.call(420, Vector3(50, 0.6, 50), Vector2(3.0, 7.0), 0.1, 3.5); drift.process_material.turbulence_enabled = false
	blizzard = make.call(15000, Vector3(42, 16, 42), Vector2(0.035, 0.75), 0.6, 1.3); blizzard.process_material.turbulence_enabled = false; blizzard.process_material.spread = 4.0
	for p: GPUParticles3D in [snowfall, blizzard]: p.draw_pass_1.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; p.draw_pass_1.material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; p.draw_pass_1.material.distance_fade_min_distance = 3.0; p.draw_pass_1.material.distance_fade_max_distance = 14.0

func _screen() -> void:
	var l := CanvasLayer.new(); add_child(l); var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; frost = _sm("frost"); r.material = frost; l.add_child(r)
	hint = Label.new(); hint.text = "WASD move   Q E or right-drag turn   Wheel zoom   T storm   N time of day   C camera tour   M sound   Esc quit"; hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 22); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hint.add_theme_font_size_override("font_size", 20); hint.add_theme_color_override("font_color", Color(0.93, 0.9, 0.82)); hint.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.1, 0.8)); hint.add_theme_constant_override("outline_size", 6); l.add_child(hint)

# ---------- sound ----------
func _audio() -> void:
	for f in ["wind", "gale", "kiln", "calm", "dread", "crunch1", "crunch2", "crunch3", "thud", "clang", "shovel", "hiss", "whistle"]:
		var path := ProjectSettings.globalize_path("res://audio/%s.wav" % f); if not FileAccess.file_exists(path): continue
		var s := AudioStreamWAV.load_from_file(path); if f in ["wind", "gale", "kiln", "calm", "dread"]: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
		snd[f] = s
	for f in ["wind", "gale", "calm", "dread"]: if snd.has(f): var a := AudioStreamPlayer.new(); a.stream = snd[f]; a.volume_db = -60; add_child(a); a.play(); play[f] = a
	if snd.has("kiln"): play.kiln = at_sound("kiln", Vector3(0, 6, 0), 2, 1, 26, true)

func at_sound(n: String, p: Vector3, db := 0.0, pit := 1.0, unit := 12.0, keep := false) -> AudioStreamPlayer3D:
	if not snd.has(n): return null
	var a := AudioStreamPlayer3D.new(); a.stream = snd[n]; a.volume_db = db; a.pitch_scale = pit; a.unit_size = unit; a.max_distance = 160; a.attenuation_filter_cutoff_hz = 7000; add_child(a); a.global_position = p; a.play()
	if not keep: a.finished.connect(a.queue_free)
	return a

func ui_sound(n: String) -> void: # flat sounds for the panels, borrowed from the city's own
	var q: Array = { click = ["clang", -22.0, 2.1], no = ["thud", -9.0, 0.8], thud = ["thud", -5.0, 1.1], hiss = ["hiss", -12.0, 1.0], whistle = ["whistle", -9.0, 1.0] }[n]; if not snd.has(q[0]): return
	var a := AudioStreamPlayer.new(); a.stream = snd[q[0]]; a.volume_db = q[1]; a.pitch_scale = q[2]; add_child(a); a.finished.connect(a.queue_free); a.play()

func _walker_step(p: Vector3) -> void:
	at_sound("thud", p, 0, rng.randf_range(0.95, 1.15), 13); if rng.randf() < 0.2: at_sound("hiss", p, -11, rng.randf_range(0.9, 1.2), 9)
	shake = maxf(shake, clampf(1.0 - cam.global_position.distance_to(p) / 26.0, 0, 1) * 0.035)

func _sounds(dt: float) -> void:
	var lv := func(n: String, v: float) -> void: if play.has(n): play[n].volume_db = lerpf(play[n].volume_db, linear_to_db(maxf(v, 0.0005)), minf(1.0, dt * 1.2))
	lv.call("wind", 0.42 + 0.1 * sin(t * 0.31)); lv.call("gale", storm * 0.95); lv.call("calm", 0.5 * (1.0 - storm)); lv.call("dread", 0.62 * storm)
	clang -= dt; if clang < 0 and town.forge != Vector3.ZERO and town.pace > 0: clang = rng.randf_range(0.7, 5.0); at_sound("clang", town.forge + Vector3(0, 2, 0), -4, rng.randf_range(0.92, 1.1), 14)
	for i in folk.size():
		var f: Dictionary = folk[i]; if f.pos.distance_to(cam.global_position) > 34: continue
		if f.act == 1 and f.ph < dt * f.v: at_sound("shovel", f.pos, -7, rng.randf_range(0.85, 1.15), 7)
		elif f.act == 0 and f.foot == 0.0 and i % 2 == 0: at_sound("crunch%d" % (rng.randi() % 3 + 1), f.pos, -10, rng.randf_range(0.85, 1.2), 5)

# ---------- frame ----------
var slow := 0.0; var res := 0
func _pace(dt: float) -> void: # a hot laptop slows its graphics chip: draw a little smaller until it keeps up again
	slow = lerpf(slow, dt, 0.02); res_t += dt; if res_t < 4.0 or t < 6.0: return
	var r := clampi(res + (1 if slow > 0.0235 else (-1 if slow < 0.0172 and res_up < 3 else 0)), 0, 3); res_t = 0.0; if r == res: return
	if r < res: res_up += 1
	res = r; var vp := get_viewport(); vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if r == 0 else Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = [1.0, 0.87, 0.77, 0.67][r]
var res_t := 0.0; var res_up := 0

func _process(dt: float) -> void:
	if shots.is_empty(): _pace(dt)
	t += dt; storm = move_toward(storm, storm_goal, dt * 0.11); RenderingServer.global_shader_parameter_set("storm", storm)
	for i in look.size(): look[i] = look[i].lerp(look_goal[i], minf(1, dt * 0.7)) if not look[i] is float else lerpf(look[i], look_goal[i], minf(1, dt * 0.7))
	var g := storm; var grey := Color(0.40, 0.46, 0.55) if look_name != "night" else Color(0.17, 0.22, 0.31); env.adjustment_contrast = lerpf(1.2 if look_name == "day" else 1.06, 1.04, g); env.adjustment_brightness = lerpf(1.0 if look_name == "day" else 1.08, 1.12, g)
	sun.rotation_degrees = look[0]; sun.light_color = look[1]; sun.light_energy = look[2] * (1 - 0.8 * g); env.ambient_light_color = look[3].lerp(grey, g * 0.6); env.ambient_light_energy = look[4] * (1 + 0.7 * g)
	var fog: Color = look[5].lerp(grey, g * 0.75); env.fog_light_color = fog; env.fog_depth_begin = lerpf(60, 14, g); env.fog_depth_end = lerpf(230, 120, g); env.volumetric_fog_albedo = Color(0.75, 0.82, 0.95); env.volumetric_fog_emission = fog * 0.12; env.volumetric_fog_density = look[8] * (1 + 1.7 * g + 0.4 * g * sin(t * 0.8)); sky_mat.set_shader_parameter("top", look[6].lerp(fog * 0.6, g)); sky_mat.set_shader_parameter("low", look[7].lerp(fog, g)); env.tonemap_exposure = look[10]
	var lit := smoothstep(0.44, 0.6, look[9] + g) # lanterns stop lighting the snow in full sun; fires always do
	for l in lamps:
		var fire: bool = l.has("fire"); var fl := 0.86 + 0.14 * sin(t * (7.3 if fire else 2.1) + l.s) * sin(t * (4.1 if fire else 1.3) + l.s * 2) + (0.1 * sin(t * 17 + l.s) * g); l.n.light_energy = l.e * fl * (look[9] if not fire else lerpf(0.75, 1.0, look[9])); l.n.light_volumetric_fog_energy = l.fog; if not fire: l.n.light_energy *= lit; l.n.visible = lit > 0.01
	mats.glow.set_shader_parameter("power", lerpf(0.6, 1.0, look[9]))
	var gust := g * (0.75 + 0.35 * sin(t * 0.9) * sin(t * 0.37 + 1)); var wind := Vector3(0.5 + 15 * gust, 0, 0.2 + 5 * gust)
	for m in smokes: m.gravity = Vector3(0.35 + wind.x * 0.42, 0.05 - 0.6 * g, 0.1 + wind.z * 0.42)
	var sd := sun.global_basis.z; breath_mat.set_shader_parameter("lit", Color(0.75, 0.8, 0.88) * (0.12 + 1.15 * look[5].get_luminance()))
	for m in smoke_mats: m.set_shader_parameter("sun_dir", sd); m.set_shader_parameter("lit", Color(0.45, 0.46, 0.48) * (0.35 + 1.5 * look[5].get_luminance() + 0.5 * look[3].get_luminance()))
	var sp: ParticleProcessMaterial = snowfall.process_material; sp.direction = (Vector3(0, -1.6, 0) + wind * 0.25).normalized(); sp.initial_velocity_min = 1.2 + 3 * g; sp.initial_velocity_max = 2.4 + 5 * g; snowfall.amount_ratio = 0.4
	var bp: ParticleProcessMaterial = blizzard.process_material; bp.direction = (Vector3(0, -5.5, 0) + wind).normalized(); bp.initial_velocity_min = 16 + 8 * gust; bp.initial_velocity_max = 24 + 12 * gust; blizzard.amount_ratio = clampf(g, 0.01, 1); blizzard.visible = g > 0.03
	var flake: Color = Color(0.8, 0.86, 0.95) * (0.3 + 0.9 * look[5].get_luminance() + 0.35 * g); snowfall.draw_pass_1.material.albedo_color = Color(flake, 0.85); blizzard.draw_pass_1.material.albedo_color = Color(flake, 0.55 * g)
	var dp: ParticleProcessMaterial = drift.process_material; dp.direction = Vector3(wind.x, 0.1, wind.z).normalized(); dp.spread = 5; dp.initial_velocity_min = 3 + 10 * g; dp.initial_velocity_max = 5 + 15 * g; drift.amount_ratio = 0.05 + 0.95 * g
	var home := focus.lerp(cam.global_position, 0.45); snowfall.position = home + Vector3(0, 6, 0); blizzard.position = home + Vector3(0, 5, 0) - wind * 0.8; drift.position = Vector3(home.x, 0.9, home.z) - wind
	if g > 0.3 and Engine.get_process_frames() % 20 == 0: trails.fade = 0.012 * g
	for n in spinners: n.rotation.y += dt * 2.4
	_walk(dt); _camera(dt); _sounds(dt); frost.set_shader_parameter("amount", g); hint.visible = false
	if not shots.is_empty(): _shoot(dt)

func _camera(dt: float) -> void:
	if tour and shots.is_empty(): yaw_g += dt * 0.035; dist_g = 50 + 14 * sin(t * 0.07); pitch_g = -0.36 - 0.1 * sin(t * 0.05); focus_g = Vector3(0, 5.5, 0)
	else:
		var mv := Vector3(Input.get_axis("ui_left", "ui_right") + float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0, Input.get_axis("ui_up", "ui_down") + float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))); focus_g += Basis(Vector3.UP, yaw_g) * mv * dt * dist_g * 0.55; yaw_g += (float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_Q))) * dt * 1.2; var k := Vector2(focus_g.x, focus_g.z); k = Vector2(clampf(k.x, -36, 52), clampf(k.y, -62, 66)); focus_g = Vector3(k.x, clampf(dist_g * 0.09, 1.2, 5.5), k.y)
	var s := 1.0 - exp(-dt * 3.2); focus = focus.lerp(focus_g, s); yaw = lerpf(yaw, yaw_g, s); pitch = lerpf(pitch, pitch_g, s); dist = lerpf(dist, dist_g, s); shake = move_toward(shake, 0, dt * 0.12)
	lens.dof_blur_far_enabled = dist < 30; lens.dof_blur_far_distance = dist * 1.7 + 6; lens.dof_blur_amount = 0.028 * clampf((30 - dist) / 14, 0, 1)
	var sw := storm * 0.0035; var b := Basis(Vector3.UP, yaw + sw * sin(t * 1.7)) * Basis(Vector3.RIGHT, pitch + sw * sin(t * 2.3) + shake * sin(t * 38) * 0.05); cam.transform = Transform3D(b, focus + b.z * dist); cam.position.y = maxf(cam.position.y + shake * sin(t * 31), 1.6)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE): tour = false; yaw_g -= e.relative.x * 0.005; pitch_g = clampf(pitch_g - e.relative.y * 0.004, -1.3, -0.06)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: tour = false; dist_g = clampf(dist_g * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11), 7, 95)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT: tour = false

# ---------- captures: Godot --path . -- shot ----------
func _check_paths() -> void: # Godot --headless --path . -- paths : simulates four minutes of walking and counts steps taken off the planks
	var hit := 0; var start: float = walker.run; var on := 0; var off := 0; var worst := {}; var routes := 0; town.pace = 1.0
	for n in 2400:
		if n % 300 == 0: town.S.k += 20; town.sync(); routes += town.todo.size() # let the hours pass, so people change what they are doing
		while town.todo.size(): var f: Dictionary = town.todo.pop_front(); f.queued = false; f.goal = f.next; town._go(f)
		_walk(0.1); walker._process(0.1); var wb: Vector3 = walker.body.position * Automaton.S
		for f in folk: if not f.hide and Vector2(f.pos.x - wb.x, f.pos.z - wb.z).length() < 1.7: hit += 1
		if n % 5: continue
		for i in folk.size():
			var f: Dictionary = folk[i]; if not f.going or f.at < 2 or f.at >= f.path.size() - 1: continue # stepping off a doorstep or up to a pile is allowed
			if on_boards(f.pos) > 0.4: on += 1
			else: off += 1; worst[i] = worst.get(i, 0) + 1
	print("walkers on planks: %.2f%%  (%d of %d checks), people ever off: %d, journeys: %d" % [100.0 * on / maxi(1, on + off), on, on + off, worst.size(), routes])
	print("automaton: walked %.0f m in four minutes, one lap is %.0f m, times it overlapped a person: %d" % [walker.run - start, TAU * 17.6, hit])
	var near := [99.0, "", Vector3.ZERO]; var say := func(p: Vector3, n: String) -> void: for d in 120: var q: Vector3 = walker.path.call(d * 0.93); var g := Vector2(q.x - p.x, q.z - p.z).length(); if g < near[0]: near[0] = g; near[1] = n; near[2] = p
	for f in folk: if not f.going and not f.hide: say.call(f.pos, "standing person")
	for n in get_children(): if n is MeshInstance3D and n.position.length() > 1.0 and n.mesh and Vector2(n.mesh.get_aabb().size.x, n.mesh.get_aabb().size.z).length() < 9.0: say.call(n.position, "prop")
	print("automaton path: nearest thing is a %s at %s, %.1f m from its centre line (it needs 2.2 m)" % [near[1], near[2].round(), near[0]]); get_tree().quit()

func _plan_shots() -> void: # name, time of day, storm, focus, yaw, pitch, distance
	shots = [["1_dusk_wide", "dusk", 0.0, Vector3(2, 6, 6), 0.3, -0.42, 96.0], ["2_street", "day", 0.0, Vector3(4, 1.6, 27), -0.75, -0.2, 17.0], ["3_walker", "day", 0.0, null, 0.75, -0.14, 11.5], ["4_night", "night", 0.0, Vector3(-10, 4, 14), 0.35, -0.2, 40.0], ["5_day", "day", 0.0, Vector3(4, 4, 6), -0.5, -0.55, 92.0], ["6_storm", "dusk", 1.0, Vector3(0, 6, 4), 0.2, -0.26, 50.0], ["7_storm_street", "night", 1.0, Vector3(16, 1.6, 28), 0.7, -0.14, 15.0],
		["8_motion", "day", 0.0, null, 1.35, -0.1, 11.0], ["9_walk", "day", 0.0, null, 1.5, -0.12, 6.0], ["0_faces", "day", 0.0, null, 0.0, -0.1, 5.0], ["a_tents", "day", 0.0, Vector3(-27, 1.8, 21), 0.9, -0.24, 21.0], ["b_coal", "day", 0.0, HEAP + Vector3(0.5, 0.8, 1), 0.25, -0.36, 16.0], ["d_yard", "day", 0.0, YARD + Vector3(0, 0.8, 0), 0.5, -0.33, 14.0], ["e_steel", "day", 0.0, SCRAP + Vector3(0, 1, 0), 0.2, -0.3, 13.0], ["f_tower", "day", 0.0, Vector3(0, 15.5, 0), 0.22, -0.02, 62.0], ["g_gorge", "day", 0.0, Vector3(2, 12, -10), 0.05, -0.16, 74.0], ["i_mouth", "day", 0.0, Vector3(6, 4, 40), 0.12, -0.2, 34.0], ["h_person", "day", 0.0, null, 0.0, -0.06, 3.6]]
	var pick := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("only="): pick = a.substr(5)
	if pick != "": shots = shots.filter(func(s: Array) -> bool: return s[0].substr(0, 1) in pick)
	tour = false; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots"))

var w_ := {}
func _shoot(dt: float) -> void:
	var s: Array = shots[0]
	if shot_t == 0.0: look_name = s[1]; look_goal = LOOK[s[1]]; look = LOOK[s[1]].duplicate(); storm = s[2]; storm_goal = s[2]
	var seen: Array = folk.filter(func(f: Dictionary) -> bool: return f.going and not f.hide and on_boards(f.pos) > 0.5); var pickt := func(ty: int) -> Dictionary: var L: Array = seen.filter(func(f: Dictionary) -> bool: return f.type == ty); return L[0] if L.size() else (seen[0] if seen.size() else folk[0])
	if w_.is_empty() or shot_t == 0.0: w_ = pickt.call(0)
	var w: Dictionary = w_; if s[0][0] == "h": var e: Dictionary = pickt.call([0, 1, 2][int(shot_t * 1.1) % 3]); s[3] = e.pos + Vector3(0, 1.0 * e.H, 0); s[4] = e.yaw + 0.5
	if s[0][0] == "9": s[3] = w.pos + Vector3(0, 0.95, 0); s[4] = w.yaw + 1.4
	if s[0][0] == "0": s[3] = fires[0] + Vector3(0, 1.1, 0); s[4] = 0.7
	var wp := walker.body.position; if s[0][0] in "38": s[4] = atan2(wp.x, wp.z) + (0.55 if s[0][0] == "3" else 0.0) - walker.body.rotation.y
	focus_g = s[3] if s[3] != null else walker.body.position * Automaton.S + Vector3(0, 2.3, 0); focus = focus_g; yaw = s[4] + (walker.body.rotation.y if s[3] == null else 0.0); yaw_g = yaw; pitch = s[5]; pitch_g = pitch; dist = s[6]; dist_g = dist; hint.visible = false; shot_t += dt
	if s[0][0] in "89" and shot_t > 1.6 + 0.16 * burst and burst < 8: # contact sheet, to judge motion
		if burst == 0: sheet = Image.create(1920, 1080, false, Image.FORMAT_RGB8)
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(im.get_width() / 2 - 240, im.get_height() / 2 - 270, 480, 540), Vector2i(burst % 4 * 480, burst / 4 * 540)); burst += 1
	if shot_t > 3.2 and burst == 8:
		sheet.save_png(ProjectSettings.globalize_path("res://shots/%s.png" % s[0])); burst = 0; shot_t = 0.0; shots.pop_front()
		if shots.is_empty(): get_tree().quit()
		return
	if shot_t > 2.6 and not s[0][0] in "89":
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/%s.png" % s[0])); print(s[0], "  fps ", Engine.get_frames_per_second(), "  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); shots.pop_front(); shot_t = 0.0
		if shots.is_empty(): get_tree().quit()
