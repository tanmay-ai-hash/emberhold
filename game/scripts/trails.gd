class_name Trails
extends Node2D
## Paints footprints into a texture that is never cleared. The ground shader presses the snow down where it is bright.

const SIZE := 2048
const EXTENT := 120.0
var pending: Array = []
var dab: GradientTexture2D
var fade := 0.0

func _init() -> void:
	dab = GradientTexture2D.new(); dab.width = 32; dab.height = 32; dab.fill = GradientTexture2D.FILL_RADIAL; dab.fill_from = Vector2(0.5, 0.5); dab.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.55, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)]); dab.gradient = g

func stamp(p: Vector3, size: Vector2, yaw: float, strength: float) -> void:
	pending.append([Vector2(p.x, p.z), size, yaw, strength])

func _process(_d: float) -> void: queue_redraw()

func _draw() -> void:
	if fade > 0.0:
		draw_rect(Rect2(0, 0, SIZE, SIZE), Color(0, 0, 0, fade)); fade = 0.0
	var k := SIZE / EXTENT
	for s in pending:
		draw_set_transform((s[0] / EXTENT + Vector2(0.5, 0.5)) * SIZE, -s[2], Vector2.ONE)
		var z: Vector2 = s[1] * k
		draw_texture_rect(dab, Rect2(-z / 2, z), false, Color(1, 1, 1, s[3]))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	pending.clear()
