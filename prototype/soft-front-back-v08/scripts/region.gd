extends Node2D

const Geo = preload("res://scripts/geometry.gd")
const Prop = preload("res://scripts/prop.gd")
const TreeProp = preload("res://scripts/tree.gd")
# Candidate geometry, never metre-based or approved production dimensions.
const HOME := Rect2(200, 200, 230, 125)
const COURT := [Vector2(120, 120), Vector2(780, 150), Vector2(835, 420), Vector2(825, 610), Vector2(800, 770), Vector2(670, 815), Vector2(560, 815), Vector2(130, 760), Vector2(90, 550)]
const COURT_SPAWN := Vector2(315, 390)
const COURT_ARRIVAL := Vector2(615, 735)
const COURT_EXIT := Vector2(615, 875)
const COURT_PATH := [COURT_SPAWN, Vector2(340, 480), Vector2(510, 635), COURT_ARRIVAL]
const FARM_ARRIVAL := Vector2(280, 330)
const FARM_EXIT := Vector2(280, 160)
const CAN_POINT := Vector2(355, 380)
const PLOT := Rect2(495, 435, 180, 120)
const TILE_SIZE := 60.0
const COLS := 3
const ROWS := 2
const SHED := Rect2(830, 230, 175, 125)

@export var region_id := "courtyard"
var sorted: Node2D
var props: Array[Node2D] = []
var obstacles: Array[Dictionary] = []
var wall_lines: Array[PackedVector2Array] = []
var player: CharacterBody2D
var session: Node
var font: SystemFont
var portal_rect := Rect2()
var arrival := Vector2.ZERO
var arrival_facing := Vector2.DOWN
var display_name := ""
var show_collisions := false
var bounds := Rect2()
var target_tile := -1

func setup(actor: CharacterBody2D, state: Node) -> void:
	player = actor
	session = state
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
		_building(HOME, "home_building")
		var court := Geo.points(COURT)
		for i in court.size():
			if i != 5:
				_wall(court[i], court[(i + 1) % court.size()], "home_wall")
		_wall(Geo.project(Vector2(-80, 1050)), Geo.project(Vector2(1050, 1050)), "court_boundary")
		_tree(Vector2(55, 140))
		_tree(Vector2(875, 230))
	else:
		display_name = "家旁农场"
		arrival = Geo.project(FARM_ARRIVAL)
		arrival_facing = Vector2.DOWN
		portal_rect = Rect2(Geo.project(FARM_EXIT) - Vector2(65, 28), Vector2(130, 56))
		bounds = Rect2(-30, 60, 1240, 950)
		_building(SHED, "farm_shed")
		for line in [[Vector2(80, 140), Vector2(220, 140)], [Vector2(340, 140), Vector2(1110, 180)], [Vector2(1110, 180), Vector2(1140, 870)], [Vector2(1140, 870), Vector2(90, 900)], [Vector2(90, 900), Vector2(80, 140)]]:
			_wall(Geo.project(line[0]), Geo.project(line[1]), "farm_boundary")
		_tree(Vector2(1020, 710))
		_tree(Vector2(180, 740))
	queue_redraw()

func tile_at(world: Vector2) -> int:
	if region_id != "farm":
		return -1
	var point := Geo.unproject(world)
	if not PLOT.has_point(point):
		return -1
	return floori((point.y - PLOT.position.y) / TILE_SIZE) * COLS + floori((point.x - PLOT.position.x) / TILE_SIZE)

func tile_ground(index: int) -> Vector2:
	return PLOT.position + Vector2((index % COLS + 0.5) * TILE_SIZE, (floori(float(index) / COLS) + 0.5) * TILE_SIZE)

func tile_center(index: int) -> Vector2:
	return Geo.project(tile_ground(index))

func _building(rect: Rect2, id: String) -> void:
	var prop := Prop.new()
	prop.configure(rect, "house", player, Color("959b96"))
	sorted.add_child(prop)
	props.append(prop)
	_polygon(Geo.rect_points(rect), id)

func _tree(point: Vector2) -> void:
	var tree := TreeProp.new()
	tree.player = player
	tree.position = Geo.project(point)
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
		var tangent: Vector2 = (points[mini(points.size() - 1, i + 1)] - points[maxi(0, i - 1)]) * 0.16
		curve.add_point(Geo.project(points[i]), -Geo.project(tangent), Geo.project(tangent))
	draw_polyline(curve.get_baked_points(), Color("d9cba9"), width, true)
	for point in [points[0], points[-1]]:
		draw_circle(Geo.project(point), width * 0.5, Color("d9cba9"))

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(font):
		return
	draw_colored_polygon(Geo.rect_points(bounds.grow(400)), Color("dce0cf"))
	if region_id == "courtyard":
		draw_colored_polygon(Geo.points(COURT), Color("e8e3cf"))
		draw_colored_polygon(Geo.rect_points(Rect2(160, 400, 120, 190)), Color("cbd2b5"))
		_path([Vector2(315, 325), Vector2(340, 480), Vector2(510, 635), COURT_ARRIVAL, COURT_EXIT], 50)
		_text("生活庭院", Vector2(160, 95), 24)
		_text("家旁农场里，家人原先种下了一小块作物。", Vector2(370, 490), 18)
		_text("可以去看看，也可以自由散步。", Vector2(405, 535), 17)
	else:
		_path([FARM_EXIT, FARM_ARRIVAL, CAN_POINT, Vector2(400, 550), Vector2(560, 660), Vector2(810, 700)], 65)
		_text("家旁农场 · 种植部分", Vector2(440, 115), 24)
		_text("家人原先种下的作物（占位）", Vector2(470, 375), 19)
		_text("不用赶着做完，随时可以回家。", Vector2(485, 730), 18)
		if session.can_equipped:
			draw_arc(player.position, session.WATER_RANGE, 0, TAU, 64, Color(0.35, 0.58, 0.61, 0.2), 1)
		for i in COLS * ROWS:
			var rect := Rect2(tile_ground(i) - Vector2.ONE * TILE_SIZE / 2, Vector2.ONE * TILE_SIZE)
			var poly := Geo.rect_points(rect.grow(-2))
			var wet: bool = session.wet_tiles[i]
			draw_colored_polygon(poly, Color("697c70") if wet else Color("bc9b76"))
			draw_polyline(poly + PackedVector2Array([poly[0]]), Color("927859"), 1.5)
			var center := tile_center(i)
			for offset in [Vector2(-10, 5), Vector2(10, -2)]:
				draw_line(center + offset, center + offset + Vector2(0, -14), Color("6b795d"), 3)
				draw_ellipse_leaf(center + offset + Vector2(-5, -10), false)
				draw_ellipse_leaf(center + offset + Vector2(5, -15), true)
			if wet:
				draw_arc(center + Vector2(1, 11), 10, 0.1, 2.4, 10, Color("b0d4ca"), 2)
			if i == target_tile:
				var okay: bool = session.can_equipped and player.position.distance_to(center) <= session.WATER_RANGE
				draw_polyline(poly + PackedVector2Array([poly[0]]), Color("eaf8de") if okay else Color("f1c777"), 4)
				draw_arc(center + Vector2(0, -4), 7, 0, TAU, 18, Color("fff6d2"), 1.5)
		if not session.can_equipped:
			var can := Geo.project(CAN_POINT)
			draw_circle(can, 24, Color(0.37, 0.55, 0.53, 0.12))
			draw_style_box(_can_box(), Rect2(can + Vector2(-11, -21), Vector2(22, 20)))
			draw_arc(can + Vector2(-10, -15), 8, 1.4, 4.8, 15, Color("4b7879"), 3)
			draw_line(can + Vector2(10, -13), can + Vector2(23, -20), Color("4b7879"), 5)
			_text("水壶 · 靠近按 E 拿取装备", CAN_POINT + Vector2(-95, 65), 17, Color("426b69"))
		if session.watering_age >= 0 and session.feedback_tile >= 0:
			var target: Vector2 = tile_center(session.feedback_tile)
			# Fine separated drops accelerate downward into this tile. There is no
			# straight player-to-target beam, projectile or long horizontal jet.
			for i in 28:
				var emitted: float = session.POUR_START + i * 0.014
				var flight := 0.18 + (i % 3) * 0.02
				var progress: float = (session.watering_age - emitted) / flight
				var offset := Vector2(sin(i * 2.4) * 18, cos(i * 1.7) * 16)
				var landing := target + Geo.project(offset)
				if progress >= 0 and progress < 1:
					var start := landing + Vector2(sin(i * 1.3) * 5, -32 - (i % 4) * 4)
					var drop := Vector2(lerpf(start.x, landing.x, progress), lerpf(start.y, landing.y, progress * progress))
					draw_line(drop + Vector2(0, -3), drop, Color("c6e5e0"), 1.6, true)
					draw_circle(drop, 1.4, Color("d6eeea"))
				elif progress >= 1 and progress < 1.4:
					draw_arc(landing, 1.5 + (progress - 1) * 10, 0.1, PI - 0.1, 12, Color(0.72, 0.87, 0.81, (1.4 - progress) * 1.5), 1)
	for line in wall_lines:
		draw_line(line[0], line[1], Geo.INK, 10, true)
		draw_line(line[0] + Vector2(0, -13), line[1] + Vector2(0, -13), Color("bbbba7"), 9, true)
	draw_rect(portal_rect, Color(0.30, 0.56, 0.50, 0.18))
	draw_rect(portal_rect, Color("5d8c7c"), false, 2)
	draw_string(font, portal_rect.get_center() + Vector2(78, 4), "走入 → 家旁农场" if region_id == "courtyard" else "走入 → 回家", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("456b5d"))
	if show_collisions:
		for item in obstacles:
			if item.has("polygon"):
				var poly: PackedVector2Array = item.polygon
				draw_polyline(poly + PackedVector2Array([poly[0]]), Color("c65740"), 2)
			else:
				draw_arc(item.circle, item.radius, 0, TAU, 24, Color("c65740"), 2)

func draw_ellipse_leaf(point: Vector2, right: bool) -> void:
	draw_colored_polygon(PackedVector2Array([point + Vector2(-7, 0), point + Vector2(0, -4 if right else 4), point + Vector2(7, 0), point + Vector2(0, 4 if right else -4)]), Color("859775"))

func _can_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("82aaab")
	box.border_color = Color("4b7879")
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	return box

func _text(text: String, point: Vector2, size: int, color := Color("62665a")) -> void:
	draw_string(font, Geo.project(point), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
