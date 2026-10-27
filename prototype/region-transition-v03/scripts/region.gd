extends Node2D

const Geo = preload("res://scripts/geometry.gd")
const Prop = preload("res://scripts/prop.gd")
const TreeProp = preload("res://scripts/tree.gd")
const HOME := Rect2(200, 200, 230, 125)
const COURT := [Vector2(120, 120), Vector2(780, 150), Vector2(835, 420), Vector2(825, 460), Vector2(825, 610), Vector2(800, 770), Vector2(670, 815), Vector2(560, 815), Vector2(130, 760), Vector2(90, 550), Vector2(100, 440)]
const VILLAGE_HOUSE := Rect2(650, 280, 230, 125)
const BANK := [Vector2(-100, 1000), Vector2(400, 980), Vector2(800, 940), Vector2(1150, 970), Vector2(1600, 1020)]
const COURT_SPAWN := Vector2(315, 390)
const COURT_ARRIVAL := Vector2(615, 735)
const COURT_EXIT := Vector2(615, 875)
const VILLAGE_ARRIVAL := Vector2(300, 350)
const VILLAGE_EXIT := Vector2(300, 180)
const COURT_EXIT_PATH := [COURT_SPAWN, Vector2(340, 480), Vector2(510, 635), COURT_ARRIVAL]
const VILLAGE_WALK_PATH := [VILLAGE_ARRIVAL, Vector2(500, 500), Vector2(800, 600), Vector2(1200, 700)]

@export var region_id := "courtyard"
var sorted: Node2D
var props: Array[Node2D] = []
var obstacles: Array[Dictionary] = []
var wall_lines: Array[PackedVector2Array] = []
var player: CharacterBody2D
var font: SystemFont
var portal_rect := Rect2()
var arrival := Vector2.ZERO
var arrival_facing := Vector2.DOWN
var display_name := ""
var show_collisions := false
var bounds := Rect2()

func setup(actor: CharacterBody2D) -> void:
	player = actor
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	sorted = Node2D.new()
	sorted.y_sort_enabled = true
	add_child(sorted)
	if region_id == "courtyard":
		display_name = "生活庭院"
		arrival = Geo.project(COURT_ARRIVAL)
		arrival_facing = Vector2.UP
		portal_rect = Rect2(Geo.project(COURT_EXIT) - Vector2(65, 28), Vector2(130, 56))
		bounds = Rect2(-100, 20, 1100, 1110)
		_building(HOME, Color("959b96"), "home_building")
		var court := Geo.points(COURT)
		for i in court.size():
			if i != 6:
				_wall(court[i], court[(i + 1) % court.size()], "home_wall")
		# The small exterior approach ends at the portal, not an extra region.
		_wall(Geo.project(Vector2(-80, 1050)), Geo.project(Vector2(1050, 1050)), "local_boundary")
		_tree(Vector2(50, 140))
		_tree(Vector2(875, 230))
	else:
		display_name = "村庄"
		arrival = Geo.project(VILLAGE_ARRIVAL)
		arrival_facing = Vector2.DOWN
		portal_rect = Rect2(Geo.project(VILLAGE_EXIT) - Vector2(65, 28), Vector2(130, 56))
		bounds = Rect2(-130, 60, 1770, 1180)
		_building(VILLAGE_HOUSE, Color("a6a89c"), "village_building")
		_wall(Geo.project(Vector2(100, 160)), Geo.project(Vector2(240, 160)), "village_wall")
		_wall(Geo.project(Vector2(360, 160)), Geo.project(Vector2(1400, 200)), "village_wall")
		_wall(Geo.project(Vector2(100, 160)), Geo.project(Vector2(80, 1000)), "village_wall")
		_wall(Geo.project(Vector2(1400, 200)), Geo.project(Vector2(1500, 1050)), "village_wall")
		_wall(Geo.project(Vector2(1010, 450)), Geo.project(Vector2(1230, 470)), "short_wall")
		var water := BANK.duplicate()
		water.append_array([Vector2(1700, 1700), Vector2(-200, 1700)])
		_polygon(Geo.points(water), "river")
		_tree(Vector2(520, 260))
		_tree(Vector2(1300, 730))
	queue_redraw()

func _building(rect: Rect2, tint: Color, id: String) -> void:
	var prop := Prop.new()
	prop.configure(rect, "house", player, tint)
	sorted.add_child(prop)
	props.append(prop)
	_polygon(Geo.rect_points(rect), id)

func _tree(ground: Vector2) -> void:
	var tree := TreeProp.new()
	tree.player = player
	tree.position = Geo.project(ground)
	sorted.add_child(tree)
	var body := StaticBody2D.new()
	body.position = tree.position
	body.set_meta("obstacle_id", "tree")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10
	shape.shape = circle
	body.add_child(shape)
	add_child(body)
	obstacles.append({"id": "tree", "circle": tree.position, "radius": 10.0})

func _polygon(poly: PackedVector2Array, id: String) -> void:
	var body := StaticBody2D.new()
	body.set_meta("obstacle_id", id)
	var shape := CollisionPolygon2D.new()
	shape.polygon = poly
	body.add_child(shape)
	add_child(body)
	obstacles.append({"id": id, "polygon": poly})

func _wall(a: Vector2, b: Vector2, id: String) -> void:
	var normal := (b - a).normalized().orthogonal() * 5
	_polygon(PackedVector2Array([a - normal, b - normal, b + normal, a + normal]), id)
	wall_lines.append(PackedVector2Array([a, b]))

func _path(points: Array, width: float) -> void:
	var curve := Curve2D.new()
	for i in points.size():
		var before: Vector2 = points[maxi(0, i - 1)]
		var after: Vector2 = points[mini(points.size() - 1, i + 1)]
		var tangent: Vector2 = (after - before) * 0.16
		curve.add_point(Geo.project(points[i]), -Geo.project(tangent), Geo.project(tangent))
	draw_polyline(curve.get_baked_points(), Color("d9cba9"), width, true)
	for endpoint in [points[0], points[-1]]:
		draw_circle(Geo.project(endpoint), width * 0.5, Color("d9cba9"))

func _draw() -> void:
	if not is_instance_valid(font):
		return
	draw_colored_polygon(Geo.rect_points(bounds.grow(400)), Color("dce0cf") if region_id == "courtyard" else Color("d5dfd4"))
	if region_id == "courtyard":
		draw_colored_polygon(Geo.points(COURT), Color("e8e3cf"))
		draw_colored_polygon(Geo.rect_points(Rect2(160, 400, 120, 190)), Color("cbd2b5"))
		draw_colored_polygon(Geo.rect_points(Rect2(540, 380, 205, 240)), Color("e2dec7"))
		_path([Vector2(315, 325), Vector2(340, 480), Vector2(510, 635), COURT_ARRIVAL, COURT_EXIT], 50)
		_text("生活庭院 · 独立区域", Vector2(160, 95), 24)
		_text("院内生活空地", Vector2(515, 470), 19)
		_text("初始点", COURT_SPAWN + Vector2(-70, 30), 14)
		_text("返回落点（不同于初始点）", COURT_ARRIVAL + Vector2(-165, -20), 16, Color("4d7a70"))
	else:
		var water := BANK.duplicate()
		water.append_array([Vector2(1700, 1700), Vector2(-200, 1700)])
		draw_colored_polygon(Geo.points(water), Color("acc9cc"))
		draw_polyline(Geo.points(BANK), Color("8dada4"), 14, true)
		draw_polyline(Geo.points(BANK), Color("f2efdf"), 4, true)
		_path([VILLAGE_EXIT, VILLAGE_ARRIVAL, Vector2(500, 500), Vector2(800, 600), Vector2(1200, 700)], 75)
		_text("村庄 · 独立区域", Vector2(620, 200), 24)
		_text("占位建筑 · 不进入室内", Vector2(620, 245), 17)
		_text("到达落点", VILLAGE_ARRIVAL + Vector2(45, 20), 17, Color("4d7a70"))
		_text("测试街道 · 可自由步行", Vector2(670, 655), 21)
		_text("河岸阻挡 · 没有水域场景", Vector2(730, 1090), 19, Color("547d86"))
	for line in wall_lines:
		draw_line(line[0], line[1], Geo.INK, 10, true)
		draw_line(line[0] + Vector2(0, -13), line[1] + Vector2(0, -13), Color("bbbba7"), 9, true)
		draw_line(line[0] + Vector2(0, -17), line[1] + Vector2(0, -17), Color("e5e1d0"), 2, true)
	draw_rect(portal_rect, Color(0.30, 0.56, 0.50, 0.18))
	draw_rect(portal_rect, Color("5d8c7c"), false, 2)
	var center := portal_rect.get_center()
	var direction := Vector2.DOWN if region_id == "courtyard" else Vector2.UP
	draw_line(center - direction * 15, center + direction * 16, Color("55796b"), 3)
	draw_polyline(PackedVector2Array([center + direction * 9 + Vector2(-7, 0), center + direction * 16, center + direction * 9 + Vector2(7, 0)]), Color("55796b"), 3)
	draw_string(font, center + Vector2(80, 4), "走入出口 → 村庄" if region_id == "courtyard" else "走入出口 → 庭院", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("456b5d"))
	if show_collisions:
		for item in obstacles:
			if item.has("polygon"):
				var poly: PackedVector2Array = item.polygon
				draw_polyline(poly + PackedVector2Array([poly[0]]), Color("c65740"), 2)
			else:
				draw_arc(item.circle, item.radius, 0, TAU, 24, Color("c65740"), 2)

func _text(text: String, point: Vector2, size: int, color := Color("62665a")) -> void:
	draw_string(font, Geo.project(point), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
