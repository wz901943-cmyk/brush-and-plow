extends Node2D

const Geo = preload("res://scripts/geometry.gd")
var footprint := Rect2()
var kind := "house"
var roof_color := Color("999d96")
var elevation := 86.0 # candidate facade height for the 72px static heroine
var player: Node2D
var ghosted := false
var debug_shapes := false

func configure(rect: Rect2, type: String, target: Node2D, tint: Color) -> void:
	footprint = rect
	kind = type
	player = target
	roof_color = tint
	position = Geo.project(Vector2(rect.get_center().x, rect.end.y))
	if kind == "stall":
		elevation = 34

func local_footprint() -> PackedVector2Array:
	var poly := Geo.rect_points(footprint)
	for i in poly.size():
		poly[i] -= position
	return poly

func _process(_delta: float) -> void:
	var poly := local_footprint()
	var top := PackedVector2Array()
	for p in poly:
		top.append(p + Vector2(0, -elevation - 25))
	var bounds := Rect2(top[0], Vector2.ZERO)
	for p in top + poly:
		bounds = bounds.expand(p)
	var body_bounds: Rect2 = player.get_visual_rect_world()
	body_bounds.position -= global_position
	ghosted = bounds.grow(6).intersects(body_bounds) and player.position.y < position.y + 15
	queue_redraw()

func _draw() -> void:
	var p := local_footprint()
	var raised := PackedVector2Array()
	for v in p:
		raised.append(v + Vector2(0, -elevation))
	var alpha := 0.28 if ghosted else 1.0
	var wall := Color("d7d2bc")
	wall.a = alpha
	var side := Color("bab9aa")
	side.a = alpha
	draw_colored_polygon(p, Color(0.20, 0.23, 0.18, 0.12))
	poly([p[1], p[2], raised[2], raised[1]], side, alpha)
	poly([p[2], p[3], raised[3], raised[2]], wall, alpha)
	if kind == "stall":
		var canopy := roof_color
		canopy.a = alpha
		poly(Array(raised), canopy, alpha)
		for t in [0.25, 0.5, 0.75]:
			draw_line(raised[0].lerp(raised[1], t), raised[3].lerp(raised[2], t), Color(0.4, 0.36, 0.28, alpha * 0.5), 1)
	else:
		var ridge_back := raised[0].lerp(raised[1], 0.5) + Vector2(0, -25)
		var ridge_front := raised[3].lerp(raised[2], 0.5) + Vector2(0, -25)
		var light := roof_color.lightened(0.12)
		light.a = alpha
		var dark := roof_color.darkened(0.10)
		dark.a = alpha
		poly([raised[0], ridge_back, ridge_front, raised[3]], light, alpha)
		poly([ridge_back, raised[1], raised[2], ridge_front], dark, alpha)
		for t in [0.2, 0.4, 0.6, 0.8]:
			draw_line(raised[0].lerp(raised[3], t), ridge_back.lerp(ridge_front, t), Color(0.3, 0.32, 0.30, alpha * 0.4), 1)
			draw_line(ridge_back.lerp(ridge_front, t), raised[1].lerp(raised[2], t), Color(0.3, 0.32, 0.30, alpha * 0.4), 1)
		var door := p[3].lerp(p[2], 0.5)
		poly([door + Vector2(-16, 0), door + Vector2(16, 0), door + Vector2(16, -74), door + Vector2(-16, -74)], Color(0.42, 0.37, 0.29, alpha), alpha)
		for t in [0.20, 0.80]:
			var win := p[3].lerp(p[2], t) + Vector2(0, -49)
			draw_rect(Rect2(win - Vector2(9, 7), Vector2(18, 14)), Color(0.4, 0.47, 0.45, alpha))
			draw_line(win - Vector2(0, 7), win + Vector2(0, 7), Color(0.3, 0.3, 0.27, alpha), 2)
	if debug_shapes:
		draw_polyline(p + PackedVector2Array([p[0]]), Color("ce674f"), 2)

func poly(vertices: Array, color: Color, alpha: float) -> void:
	var points := PackedVector2Array(vertices)
	draw_colored_polygon(points, color)
	draw_polyline(points + PackedVector2Array([points[0]]), Color(Geo.INK, alpha), 2)
