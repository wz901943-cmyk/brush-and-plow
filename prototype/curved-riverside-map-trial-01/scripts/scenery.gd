extends Node2D

const WALL_TEXTURE = preload("res://assets/art-r01/wall-strip.png")
var kind := "wall"
var a := Vector2.ZERO
var b := Vector2.ZERO
var seed_value := 0
var uv_start := 0.0
var uv_end := 1.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _draw() -> void:
	if kind == "wall":
		var top := Vector2(0,-48)
		var polygon := PackedVector2Array([a,b,b+top,a+top])
		var uv := PackedVector2Array([Vector2(uv_start,.681),Vector2(uv_end,.681),Vector2(uv_end,.355),Vector2(uv_start,.355)])
		draw_polygon(polygon,PackedColorArray([Color.WHITE]),uv,WALL_TEXTURE)
	elif kind == "gate_post":
		draw_rect(Rect2(-10, -56, 20, 56), Color("efe2c2"))
		draw_rect(Rect2(-10, -56, 20, 56), Color("887151"), false, 1.7)
		draw_rect(Rect2(-14, -62, 28, 8), Color("87939b"))
		draw_line(Vector2(-15, -62), Vector2(15, -62), Color("66503c"), 2, true)
	elif kind == "shrub":
		var colors := [Color("a6bd8b"), Color("b8cb98"), Color("9bb58a")]
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.52))
		draw_circle(Vector2(0, 3), 33, Color(0.4, 0.46, 0.32, 0.08))
		draw_set_transform(Vector2.ZERO)
		var outline := PackedVector2Array()
		for i in range(48):
			var angle := TAU * i / 48.0
			var radius := 1 + 0.10 * sin(angle * 7 + seed_value)
			outline.append(Vector2(0,-17) + Vector2(cos(angle) * 31, sin(angle) * 23) * radius)
		draw_colored_polygon(outline, colors[seed_value % 3])
		outline.append(outline[0])
		draw_polyline(outline, Color("889e76"), 1.5, true)
		draw_arc(Vector2(-7,-16), 13, PI + 0.1, TAU - 0.5, 15, Color("cbd9a7"), 5, true)
	elif kind == "stone":
		draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-22, -9), Vector2(-12, -20), Vector2(6, -23), Vector2(20, -13), Vector2(17, 0)]), Color("bfc5b0"))
		draw_polyline(PackedVector2Array([Vector2(-18, 0), Vector2(17, 0), Vector2(20, -13), Vector2(6, -23)]), Color("99a38f"), 1.5, true)
	elif kind == "reeds":
		for i in range(6):
			var x := (i - 3) * 4.0
			draw_polyline(PackedVector2Array([Vector2(x, 0), Vector2(x - 3, -13), Vector2(x + sin(i * 2.0) * 10, -28 - i % 3 * 3)]), Color("91ab88"), 2, true)
