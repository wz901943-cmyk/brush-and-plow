extends Node2D

const Geo = preload("res://scripts/geometry.gd")
const Prop = preload("res://scripts/prop.gd")
const TreeProp = preload("res://scripts/tree.gd")
const Layout = preload("res://scripts/layout.gd")
const Txt = preload("res://scripts/texts.gd")
const Params = preload("res://scripts/test_config.gd")
const TableProp = preload("res://scripts/table_prop.gd")
const HOME = Layout.HOME
const COURT = Layout.COURT
const COURT_SPAWN = Layout.COURT_SPAWN
const COURT_ARRIVAL = Layout.COURT_ARRIVAL
const COURT_EXIT = Layout.COURT_EXIT
const COURT_PATH = Layout.COURT_PATH
const FARM_ARRIVAL = Layout.FARM_ARRIVAL
const FARM_EXIT = Layout.FARM_EXIT
const CAN_POINT = Layout.CAN_POINT
const PLOT = Layout.PLOT
const TILE_SIZE = Layout.TILE_SIZE
const COLS = Layout.COLS
const ROWS = Layout.ROWS
const SHED = Layout.SHED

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
	display_name = Txt.t("area.home" if region_id == "courtyard" else "area.farm", {}, session.language)
	arrival = Geo.project(COURT_ARRIVAL if region_id == "courtyard" else FARM_ARRIVAL)
	arrival_facing = Vector2.UP if region_id == "courtyard" else Vector2.DOWN
	portal_rect = Rect2(Geo.project(COURT_EXIT if region_id == "courtyard" else FARM_EXIT) - Vector2(65, 28), Vector2(130, 56))
	bounds = Layout.bounds(region_id)
	_building(HOME if region_id == "courtyard" else SHED, "home_building" if region_id == "courtyard" else "farm_shed")
	if region_id == "courtyard":
		var table := TableProp.new()
		table.session = session
		table.position = Geo.project(Vector2(Layout.OLD_TABLE.get_center().x,Layout.OLD_TABLE.end.y))
		sorted.add_child(table)
		var seat := TableProp.new()
		seat.session = session
		seat.front_only = true
		seat.position = Geo.project(Layout.TABLE_SEAT)+Vector2(0,2)
		sorted.add_child(seat)
	for point: Vector2 in Layout.trees(region_id):
		_tree(point)
	for item: Dictionary in Layout.obstacles(region_id):
		if item.has("polygon"):
			_polygon(item.polygon, item.id)
		else:
			var body := StaticBody2D.new()
			body.position = item.circle
			body.set_meta("obstacle_id", item.id)
			var shape := CollisionShape2D.new()
			var circle := CircleShape2D.new()
			circle.radius = item.radius
			shape.shape = circle
			body.add_child(shape)
			add_child(body)
			obstacles.append(item)
	for pair in Layout.wall_lines(region_id):
		wall_lines.append(PackedVector2Array([pair[0], pair[1]]))
	queue_redraw()

func tile_at(world: Vector2) -> int:
	return Layout.tile_at(world) if region_id == "farm" else -1

func tile_ground(index: int) -> Vector2:
	return Layout.tile_ground(index)

func tile_center(index: int) -> Vector2:
	return Layout.tile_center(index)

func _building(rect: Rect2, id: String) -> void:
	var prop := Prop.new()
	prop.configure(rect, "house", player, Color("959b96"))
	sorted.add_child(prop)
	props.append(prop)

func _tree(point: Vector2) -> void:
	var tree := TreeProp.new()
	tree.player = player
	tree.position = Geo.project(point)
	sorted.add_child(tree)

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
		var stage: int = session.world.home_corner.color
		var corner := Geo.rect_points(Layout.TABLE_CORNER)
		draw_colored_polygon(corner,[Color("efeee6"),Color("e5ddc9"),Color("ead1a8")][stage])
		draw_polyline(corner+PackedVector2Array([corner[0]]),Color("a7997c"),1.4)
		draw_circle(Geo.project(Layout.TABLE_SEAT),Params.TABLE_RANGE,Color(0.49,0.48,0.36,0.07))
		_text(Txt.t("table.stage"+str(stage),{},session.language),Vector2(500,350),17)
		_text(Txt.t("table.use" if session.world.home_corner.repaired else "table.repair",{},session.language),Vector2(485,585),16)
		_text(Txt.t("area.home", {}, session.language), Vector2(160, 95), 24)
		draw_circle(Geo.project(Layout.SLEEP_POINT), 19, Color(0.36,0.55,0.49,0.2))
		_text(Txt.t("home.sleep", {}, session.language), Layout.SLEEP_POINT + Vector2(-80, 75), 17)
	else:
		_path([FARM_EXIT, FARM_ARRIVAL, CAN_POINT, Vector2(400, 550), Vector2(560, 660), Vector2(810, 700)], 65)
		_text(Txt.t("area.farm", {}, session.language), Vector2(440, 115), 24)
		_text(Txt.t("farm.note", {}, session.language), Vector2(470, 375), 17)
		_text(Txt.t("farm.free", {}, session.language), Vector2(485, 730), 17)
		if session.can_equipped:
			draw_arc(player.position, session.WATER_RANGE, 0, TAU, 64, Color(0.35, 0.58, 0.61, 0.2), 1)
		for i in COLS * ROWS:
			var rect := Rect2(tile_ground(i) - Vector2.ONE * TILE_SIZE / 2, Vector2.ONE * TILE_SIZE)
			var poly := Geo.rect_points(rect.grow(-2))
			var plot: Dictionary = session.world.plot(i)
			var wet: bool = plot.watered
			draw_colored_polygon(poly, Color("697c70") if wet else (Color("bc9b76") if plot.tilled else Color("cbd2b5")))
			draw_polyline(poly + PackedVector2Array([poly[0]]), Color("927859"), 1.5)
			var center := tile_center(i)
			if plot.tilled:
				for stripe in [-10, 0, 10]:
					draw_line(center + Vector2(-16, stripe), center + Vector2(16, stripe + 5), Color(0.35,0.30,0.22,0.25), 1.2)
			if plot.seed_id != &"":
				var mature: bool = session.world.bridge.farm.is_mature(plot)
				for offset in [Vector2(-10, 5), Vector2(10, -2)]:
					draw_line(center + offset, center + offset + Vector2(0, -18 if mature else -10), Color("6b795d"), 3)
					draw_ellipse_leaf(center + offset + Vector2(-5, -10), false)
					draw_ellipse_leaf(center + offset + Vector2(5, -15 if mature else -8), true)
				if mature:
					draw_arc(center, 22, 0, TAU, 24, Color("e2c779"), 2)
			if wet:
				draw_arc(center + Vector2(1, 11), 10, 0.1, 2.4, 10, Color("b0d4ca"), 2)
			if i == target_tile:
				var okay: bool = player.position.distance_to(center) <= session.WATER_RANGE
				draw_polyline(poly + PackedVector2Array([poly[0]]), Color("eaf8de") if okay else Color("f1c777"), 4)
				draw_arc(center + Vector2(0, -4), 7, 0, TAU, 18, Color("fff6d2"), 1.5)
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
	draw_string(font, portal_rect.get_center() + Vector2(78, 4), Txt.t("portal.farm" if region_id == "courtyard" else "portal.home", {}, session.language), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("456b5d"))
	if show_collisions:
		for item in obstacles:
			if item.has("polygon"):
				var poly: PackedVector2Array = item.polygon
				draw_polyline(poly + PackedVector2Array([poly[0]]), Color("c65740"), 2)
			else:
				draw_arc(item.circle, item.radius, 0, TAU, 24, Color("c65740"), 2)

func draw_ellipse_leaf(point: Vector2, right: bool) -> void:
	draw_colored_polygon(PackedVector2Array([point + Vector2(-7, 0), point + Vector2(0, -4 if right else 4), point + Vector2(7, 0), point + Vector2(0, 4 if right else -4)]), Color("859775"))

func _text(text: String, point: Vector2, size: int, color := Color("62665a")) -> void:
	draw_string(font, Geo.project(point), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
