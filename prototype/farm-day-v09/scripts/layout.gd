extends RefCounted
const Geo = preload("res://scripts/geometry.gd")
const Params = preload("res://scripts/test_config.gd")
# V08 candidate layout retained. No production area/view specification is frozen.
const HOME := Rect2(200, 200, 230, 125)
const SHED := Rect2(830, 230, 175, 125)
const COURT := [Vector2(120, 120), Vector2(780, 150), Vector2(835, 420), Vector2(825, 610), Vector2(800, 770), Vector2(670, 815), Vector2(560, 815), Vector2(130, 760), Vector2(90, 550)]
const COURT_SPAWN := Vector2(315, 390)
const COURT_ARRIVAL := Vector2(615, 735)
const COURT_EXIT := Vector2(615, 875)
const COURT_PATH := [COURT_SPAWN, Vector2(340, 480), Vector2(510, 635), COURT_ARRIVAL]
const FARM_ARRIVAL := Vector2(280, 330)
const FARM_EXIT := Vector2(280, 160)
const CAN_POINT := Vector2(355, 380)
const SLEEP_POINT := Vector2(315, 365)
const TABLE_CORNER := Rect2(490, 365, 190, 180)
const OLD_TABLE := Rect2(525, 405, 110, 46)
const TABLE_SEAT := Vector2(580, 494)
const TABLE_APPROACH := Vector2(580, 535)
const PLOT := Rect2(495, 435, 180, 120)
const TILE_SIZE := 60.0
const COLS := 3
const ROWS := 2

static func bounds(id: String) -> Rect2:
	return Rect2(-100, 20, 1100, 1110) if id == "courtyard" else Rect2(-30, 60, 1240, 950)

static func wall_lines(id: String) -> Array:
	var result: Array = []
	if id == "courtyard":
		var court := Geo.points(COURT)
		for i in court.size():
			if i != 5:
				result.append([court[i], court[(i + 1) % court.size()]])
		result.append([Geo.project(Vector2(-80, 1050)), Geo.project(Vector2(1050, 1050))])
	else:
		for pair in [[Vector2(80, 140), Vector2(220, 140)], [Vector2(340, 140), Vector2(1110, 180)],
				[Vector2(1110, 180), Vector2(1140, 870)], [Vector2(1140, 870), Vector2(90, 900)], [Vector2(90, 900), Vector2(80, 140)]]:
			result.append([Geo.project(pair[0]), Geo.project(pair[1])])
	return result

static func trees(id: String) -> Array:
	return [Vector2(55, 140), Vector2(875, 230)] if id == "courtyard" else [Vector2(1020, 710), Vector2(180, 740)]

static func obstacles(id: String, include_table := true) -> Array[Dictionary]:
	var result: Array[Dictionary] = [{"id": "home_building" if id == "courtyard" else "farm_shed", "polygon": Geo.rect_points(HOME if id == "courtyard" else SHED)}]
	if id == "courtyard" and include_table:
		result.append({"id":"old_table", "polygon":Geo.rect_points(OLD_TABLE)})
	for pair in wall_lines(id):
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		var normal := (b - a).normalized().orthogonal() * 5
		result.append({"id": "boundary_wall", "polygon": PackedVector2Array([a - normal, b - normal, b + normal, a + normal])})
	for point: Vector2 in trees(id):
		result.append({"id": "tree", "circle": Geo.project(point), "radius": 10.0})
	return result

static func is_free(id: String, point: Vector2, include_table := true) -> bool:
	if id not in ["courtyard", "farm"] or not point.is_finite() or not bounds(id).has_point(Geo.unproject(point)):
		return false
	for item in obstacles(id, include_table):
		if item.has("polygon"):
			var poly: PackedVector2Array = item.polygon
			if Geometry2D.is_point_in_polygon(point, poly):
				return false
			for i in poly.size():
				if point.distance_to(Geometry2D.get_closest_point_to_segment(point, poly[i], poly[(i + 1) % poly.size()])) < Params.BODY_RADIUS - 0.05:
					return false
		elif point.distance_to(item.circle) < float(item.radius) + Params.BODY_RADIUS - 0.05:
			return false
	return true

static func tile_ground(index: int) -> Vector2:
	return PLOT.position + Vector2(index % COLS + 0.5, floori(float(index) / COLS) + 0.5) * TILE_SIZE

static func tile_center(index: int) -> Vector2:
	return Geo.project(tile_ground(index))

static func tile_at(point: Vector2) -> int:
	var p := Geo.unproject(point)
	if not PLOT.has_point(p):
		return -1
	return floori((p.y - PLOT.position.y) / TILE_SIZE) * COLS + floori((p.x - PLOT.position.x) / TILE_SIZE)

