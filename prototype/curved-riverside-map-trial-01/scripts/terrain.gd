extends Node2D

const GROUND_TEXTURE = preload("res://assets/art-r01/ground.png")
const SHORE_TEXTURE = preload("res://assets/art-r01/shore-strip.png")
var bank: Curve2D
var bank_points := PackedVector2Array()
var water_polygon := PackedVector2Array()
var yard_path: Curve2D
var view_time := 0.0
var animate_water := true

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func textured_ground(polygon: PackedVector2Array, tint: Color = Color.WHITE) -> void:
	var uv := PackedVector2Array()
	for p in polygon:
		uv.append(p / 400.0)
	draw_polygon(polygon, PackedColorArray([tint]), uv, GROUND_TEXTURE)

func soft_ground_tint(center: Vector2, radius: Vector2) -> void:
	# The generated ground material remains visible; vertex alpha blends its tint.
	for i in range(48):
		var a0 := TAU * i / 48.0
		var a1 := TAU * (i+1) / 48.0
		var p := center + Vector2(cos(a0),sin(a0)) * radius * (1.0 + .06*sin(a0*5))
		var q := center + Vector2(cos(a1),sin(a1)) * radius * (1.0 + .06*sin(a1*5))
		var triangle := PackedVector2Array([center,p,q])
		var colors := PackedColorArray([Color(.84,.96,.78,.82),Color(.84,.96,.78,0),Color(.84,.96,.78,0)])
		draw_polygon(triangle,colors,PackedVector2Array([center/400,p/400,q/400]),GROUND_TEXTURE)

func textured_path(curve_points: PackedVector2Array, width: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(curve_points.size()):
		var before := curve_points[maxi(i-1,0)]
		var after := curve_points[mini(i+1,curve_points.size()-1)]
		var normal := (after-before).normalized().orthogonal()
		left.append(curve_points[i] + normal * width * 0.5)
		right.append(curve_points[i] - normal * width * 0.5)
	for i in range(right.size()-1,-1,-1):
		left.append(right[i])
	textured_ground(left, Color(0.96,0.94,0.86,1))

func textured_shore() -> void:
	var distance := 0.0
	for i in range(bank_points.size()-1):
		var p := bank_points[i]
		var q := bank_points[i+1]
		var n0 := Vector2(-(q-bank_points[maxi(i-1,0)]).normalized().y, (q-bank_points[maxi(i-1,0)]).normalized().x)
		var n1 := Vector2(-(bank_points[mini(i+2,bank_points.size()-1)]-p).normalized().y, (bank_points[mini(i+2,bank_points.size()-1)]-p).normalized().x)
		var length_value := p.distance_to(q)
		var u0 := distance / 480.0
		var u1 := (distance+length_value) / 480.0
		var quad := PackedVector2Array([p-n0*58,q-n1*58,q+n1*86,p+n0*86])
		var uv := PackedVector2Array([Vector2(u0,0),Vector2(u1,0),Vector2(u1,1),Vector2(u0,1)])
		draw_polygon(quad, PackedColorArray([Color.WHITE]), uv, SHORE_TEXTURE)
		distance += length_value

func _process(delta: float) -> void:
	if animate_water:
		view_time += delta
		queue_redraw()

func patch(center: Vector2, rx: float, ry: float, tint: Color, phase := 0.0) -> void:
	var points := PackedVector2Array()
	for i in range(40):
		var angle := TAU * i / 40.0
		var variation := 1.0 + 0.08 * sin(angle * 5 + phase) + 0.04 * cos(angle * 7)
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry) * variation)
	draw_colored_polygon(points, tint)

func path_points(curve: Curve2D, y_offset := 0.0) -> PackedVector2Array:
	var points := curve.get_baked_points()
	if y_offset != 0:
		for i in range(points.size()):
			points[i].y += y_offset
	return points

func _draw() -> void:
	textured_ground(PackedVector2Array([Vector2(-128,-80),Vector2(1568,-80),Vector2(1568,1040),Vector2(-128,1040)]))
	soft_ground_tint(Vector2(258,290),Vector2(180,240))
	soft_ground_tint(Vector2(1052,280),Vector2(260,220))
	soft_ground_tint(Vector2(838,140),Vector2(400,100))
	# The bank trail and water outline both derive from the exact same Curve2D.
	var trail := path_points(bank, -57)
	draw_polyline(trail, Color(0.72,0.63,0.45,0.18), 62, true)
	textured_path(trail, 58)
	draw_polyline(path_points(yard_path), Color(0.72,0.63,0.45,0.18), 60, true)
	textured_path(path_points(yard_path), 56)
	var east_lane := PackedVector2Array([Vector2(1390, 415), Vector2(1280, 479), Vector2(1205, 580), Vector2(1185, 675)])
	textured_path(east_lane, 43)
	# Soft low riverbank, not a rectangular tiled border.
	draw_colored_polygon(water_polygon, Color("a6cdcb"))
	draw_polyline(path_points(bank, 21), Color(0.46, 0.65, 0.62, 0.20), 10, true)
	textured_shore()
	for i in range(36):
		var distance := 45.0 + i * 40.0
		if distance >= bank.get_baked_length():
			break
		var shore := bank.sample_baked(distance)
		var sway := sin(view_time * 0.65 + i * 1.7) * 3
		var start := shore + Vector2(-12 + sway, 36 + (i % 4) * 22)
		draw_line(start, start + Vector2(21 + i % 3 * 9, 0), Color(0.85, 0.94, 0.88, 0.37), 2, true)
	for i in range(18):
		var center := Vector2(55 + i * 82, 871 + sin(i * 1.4) * 41)
		draw_line(center, center + Vector2(42, 0), Color(0.82, 0.91, 0.87, 0.27), 1.5, true)
	# A few deliberate grass groupings leave the walking route readable.
	for p in [Vector2(294, 323), Vector2(354, 445), Vector2(543, 416), Vector2(1090, 475), Vector2(1135, 538), Vector2(366, 576), Vector2(585, 586), Vector2(1240, 654), Vector2(1315, 609), Vector2(933, 566)]:
		for i in range(3):
			draw_line(p + Vector2(i * 4, 0), p + Vector2(i * 5 - 4, -7 - i % 2 * 3), Color("a7b78d"), 2.8, true)
	# Door paving, subtly oblique rather than a whole-map grid.
	for i in range(3):
		var p := Vector2(601 + i * 21, 320 + i * 2)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(20, 2), p + Vector2(25, 12), p + Vector2(3, 10)]), Color("ded7be"))
		draw_line(p, p + Vector2(20, 2), Color("b8b7a1"), 1, true)
