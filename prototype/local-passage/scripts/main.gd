extends Node2D

const Geo = preload("res://scripts/geometry.gd")
const Actor = preload("res://scripts/actor.gd")
const Prop = preload("res://scripts/prop.gd")
const TreeProp = preload("res://scripts/tree.gd")
const SPAWN := Vector2(315, 390)
const HOME_GATE := Vector2(395, 550)
const GRAND_GATE := Vector2(885, 440)
const HOME_RECT := Rect2(200, 200, 230, 125)
const GRAND_RECT := Rect2(785, 170, 210, 115)
const ROAD_WIDTH := 100.0
const GATE_WIDTH := 90.0
const RIVER_BANK := [Vector2(-100, 860), Vector2(200, 830), Vector2(420, 865), Vector2(700, 950), Vector2(980, 940), Vector2(1260, 875), Vector2(1540, 880), Vector2(1950, 960)]
const HOME_YARD := [Vector2(120, 140), Vector2(510, 155), Vector2(545, 430), Vector2(475, 550), Vector2(440, 550), Vector2(350, 550), Vector2(130, 510)]
const GRAND_YARD := [Vector2(720, 100), Vector2(1070, 130), Vector2(1110, 400), Vector2(1040, 440), Vector2(930, 440), Vector2(840, 440), Vector2(740, 400)]
const MARKET := [Vector2(1240, 480), Vector2(1570, 510), Vector2(1700, 720), Vector2(1570, 850), Vector2(1290, 800), Vector2(1190, 650)]
const ROUTE := [Vector2(315, 390), Vector2(325, 440), Vector2(395, 550), Vector2(490, 625), Vector2(650, 640), Vector2(815, 545), Vector2(900, 530), Vector2(885, 440), Vector2(890, 345), Vector2(885, 440), Vector2(900, 530), Vector2(1000, 520), Vector2(1190, 575), Vector2(1390, 710)]

var player: CharacterBody2D
var camera: Camera2D
var props: Array[Node2D] = []
var obstacles: Array[Dictionary] = []
var walls: Array[PackedVector2Array] = []
var road := PackedVector2Array()
var font: SystemFont
var status: Label
var hud_title: Label
var overview := false
var follow_zoom := 1.10
var show_collisions := false
var demo_running := false
var demo_index := 0
var demo_points: Array[Vector2] = []
var demo_message := ""
var last_window_size := Vector2i.ZERO
var screenshot_requested := false
var telemetry_elapsed := 0.0

func _ready() -> void:
	_setup_input()
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	var sorted := Node2D.new()
	sorted.name = "DepthSortedProps"
	sorted.y_sort_enabled = true
	add_child(sorted)
	player = Actor.new()
	player.position = Geo.project(SPAWN)
	sorted.add_child(player)
	_add_building(sorted, HOME_RECT, "house", Color("959b96"), "home_building")
	_add_building(sorted, GRAND_RECT, "house", Color("a6a89c"), "grand_building")
	_add_building(sorted, Rect2(1280, 535, 120, 65), "stall", Color("bba68b"), "stall_west")
	_add_building(sorted, Rect2(1500, 635, 95, 70), "stall", Color("b4a58d"), "stall_east")
	_add_yard(HOME_YARD, 4, "home_wall")
	_add_yard(GRAND_YARD, 4, "grand_wall")
	var river := RIVER_BANK.duplicate()
	river.append_array([Vector2(2050, 1500), Vector2(-300, 1500)])
	_polygon_collider(Geo.points(river), "river")
	# Local testing boundary, not a production scene boundary.
	for line in [[Vector2(-60, -50), Vector2(1900, -50)], [Vector2(-60, -50), Vector2(-60, 1000)], [Vector2(1900, -50), Vector2(1900, 1150)]]:
		_segment_collider(Geo.project(line[0]), Geo.project(line[1]), "boundary", 12)
	for loc in [Vector2(80, 260), Vector2(570, 160), Vector2(660, 90), Vector2(1135, 220), Vector2(1160, 330), Vector2(1730, 630), Vector2(455, 805)]:
		var tree := TreeProp.new()
		tree.position = Geo.project(loc)
		tree.player = player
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
	road = _smooth([Vector2(395, 550), Vector2(490, 625), Vector2(650, 640), Vector2(815, 545), Vector2(1000, 520), Vector2(1190, 575), Vector2(1390, 710), Vector2(1660, 790), Vector2(1810, 790)])
	camera = Camera2D.new()
	camera.name = "TraversalCamera"
	camera.position_smoothing_enabled = false
	add_child(camera)
	_setup_hud()
	_update_camera()
	queue_redraw()

func _setup_input() -> void:
	var keys := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN]}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)

func _add_building(parent: Node2D, rect: Rect2, type: String, tint: Color, id: String) -> void:
	var prop := Prop.new()
	prop.configure(rect, type, player, tint)
	parent.add_child(prop)
	props.append(prop)
	_polygon_collider(Geo.rect_points(rect), id)

func _add_yard(vertices: Array, gate_segment: int, id: String) -> void:
	var polygon := Geo.points(vertices)
	for i in polygon.size():
		if i == gate_segment:
			continue
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		walls.append(PackedVector2Array([a, b]))
		_segment_collider(a, b, id, 5)

func _polygon_collider(polygon: PackedVector2Array, id: String) -> void:
	var body := StaticBody2D.new()
	body.set_meta("obstacle_id", id)
	var shape := CollisionPolygon2D.new()
	shape.polygon = polygon
	body.add_child(shape)
	add_child(body)
	obstacles.append({"id": id, "polygon": polygon})

func _segment_collider(a: Vector2, b: Vector2, id: String, thickness: float) -> void:
	var direction := (b - a).normalized()
	var normal := direction.orthogonal() * thickness
	_polygon_collider(PackedVector2Array([a - normal, b - normal, b + normal, a + normal]), id)

func _smooth(source: Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	for i in source.size():
		var before: Vector2 = source[maxi(0, i - 1)]
		var after: Vector2 = source[mini(source.size() - 1, i + 1)]
		var tangent: Vector2 = (after - before) * 0.16
		curve.add_point(Geo.project(source[i]), -Geo.project(tangent), Geo.project(tangent))
	return curve.get_baked_points()

func reset_player() -> void:
	demo_running = false
	player.driven = false
	player.reset_to(Geo.project(SPAWN))
	demo_message = "已返回家门前"
	_update_camera()

func start_demo() -> void:
	reset_player()
	demo_points.clear()
	for p in ROUTE:
		demo_points.append(Geo.project(p))
	for i in range(ROUTE.size() - 2, -1, -1):
		demo_points.append(Geo.project(ROUTE[i]))
	demo_index = 1
	demo_running = true
	player.driven = true
	demo_message = "演示往返中；按方向键可接管"

func _physics_process(_delta: float) -> void:
	if demo_running:
		if Input.get_vector("left", "right", "up", "down").length_squared() > 0:
			demo_running = false
			player.driven = false
			demo_message = "已手动接管"
		elif player.position.distance_to(demo_points[demo_index]) < 5:
			demo_index += 1
			if demo_index == demo_points.size():
				demo_running = false
				player.drive_vector = Vector2.ZERO
				player.driven = false
				demo_message = "演示往返完成"
		else:
			player.drive_vector = (demo_points[demo_index] - player.position).normalized()
	_update_camera()

func _process(delta: float) -> void:
	var ground := Geo.unproject(player.position)
	var area := "开敞河岸 / 路间空地"
	if Geometry2D.is_point_in_polygon(player.position, Geo.points(HOME_YARD)):
		area = "家园庭院"
	elif Geometry2D.is_point_in_polygon(player.position, Geo.points(GRAND_YARD)):
		area = "祖辈独立小院"
	elif Geometry2D.is_point_in_polygon(player.position, Geo.points(MARKET)):
		area = "集市公共空地"
	status.text = "%s  |  地面 (%.0f, %.0f)  |  行走 %.0f px / %.1f 秒\n门净宽约 80 px · 角色直径 18 px · 主路 100 投影像素  |  缩放 %.2f  |  %s" % [area, ground.x, ground.y, player.travel_distance, player.travel_distance / Actor.SPEED, camera.zoom.x, demo_message]
	if last_window_size != DisplayServer.window_get_size():
		last_window_size = DisplayServer.window_get_size()
		_update_camera()
	# Optional runtime proof captured from the actual rendered viewport.
	if screenshot_requested:
		screenshot_requested = false
		_capture.call_deferred()
	if "--telemetry" in OS.get_cmdline_user_args():
		telemetry_elapsed += delta
		if telemetry_elapsed > 0.2:
			telemetry_elapsed = 0
			var file := FileAccess.open("res://evidence/ui-state.json", FileAccess.WRITE)
			if file:
				var hits: Array[String] = []
				for i in player.get_slide_collision_count():
					hits.append(player.get_slide_collision(i).get_collider().get_meta("obstacle_id", "unknown"))
				file.store_string(JSON.stringify({"pid": OS.get_process_id(), "position": [player.position.x, player.position.y], "ground": [ground.x, ground.y], "distance": player.travel_distance, "overview": overview, "zoom": camera.zoom.x, "demo_running": demo_running, "message": demo_message, "contacts": hits, "window_size": [last_window_size.x, last_window_size.y]}))
				file.close()

func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	if overview:
		camera.position = Geo.project(Vector2(900, 470))
		var size := get_viewport_rect().size
		var zoom_value := minf(size.x / 2260.0, (size.y - 155.0) / 1250.0)
		camera.zoom = Vector2.ONE * zoom_value
	else:
		camera.position = player.position + Vector2(0, -85)
		camera.zoom = Vector2.ONE * follow_zoom

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_R:
			reset_player()
		KEY_TAB:
			overview = not overview
			_update_camera()
		KEY_EQUAL, KEY_KP_ADD:
			follow_zoom = clampf(follow_zoom + 0.1, 0.55, 1.8)
			overview = false
			_update_camera()
		KEY_MINUS, KEY_KP_SUBTRACT:
			follow_zoom = clampf(follow_zoom - 0.1, 0.55, 1.8)
			overview = false
			_update_camera()
		KEY_F1:
			show_collisions = not show_collisions
			for prop in props:
				prop.debug_shapes = show_collisions
			queue_redraw()
		KEY_F2:
			start_demo()
		KEY_F12:
			screenshot_requested = true

func _capture() -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://evidence")
	var path := "res://evidence/runtime-%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	var result := get_viewport().get_texture().get_image().save_png(path)
	demo_message = "运行截图已保存 evidence/" if result == OK else "截图保存失败：%s" % result

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = font
	theme.set_color("font_color", "Label", Color("47483f"))
	theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	root.theme = theme
	layer.add_child(root)
	var top := ColorRect.new()
	top.color = Color(0.97, 0.96, 0.90, 0.96)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 94
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	hud_title = Label.new()
	hud_title.text = "晴耕雨画    /    局部通行灰盒  0.1"
	hud_title.position = Vector2(24, 12)
	hud_title.add_theme_font_size_override("font_size", 25)
	root.add_child(hud_title)
	var keys := Label.new()
	keys.text = "WASD / 方向键 移动    R 回家解卡    Tab 全景 / 跟随    +/- 缩放    F1 碰撞线    F2 往返演示    F12 截图"
	keys.position = Vector2(24, 53)
	keys.add_theme_font_size_override("font_size", 16)
	root.add_child(keys)
	var bottom := ColorRect.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -79
	bottom.color = Color(0.97, 0.96, 0.90, 0.96)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	status = Label.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	status.offset_top = -70
	status.offset_left = 24
	status.add_theme_font_size_override("font_size", 16)
	root.add_child(status)

func _draw() -> void:
	draw_colored_polygon(Geo.rect_points(Rect2(-100, -100, 2100, 1600)), Color("dce0cf"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261027
	for i in 210:
		var p := Geo.project(Vector2(rng.randf_range(-50, 1900), rng.randf_range(-50, 1150)))
		draw_line(p, p + Vector2(5, -2), Color(0.4, 0.48, 0.35, 0.12), 1)
	draw_colored_polygon(Geo.points(HOME_YARD), Color("e6e2cf"))
	draw_colored_polygon(Geo.points(GRAND_YARD), Color("e6e2cf"))
	var water := RIVER_BANK.duplicate()
	water.append_array([Vector2(2050, 1500), Vector2(-300, 1500)])
	draw_colored_polygon(Geo.points(water), Color("b0cbcd"))
	draw_polyline(Geo.points(RIVER_BANK), Color("8dada4"), 16, true)
	draw_polyline(Geo.points(RIVER_BANK), Color("f2efdf"), 5, true)
	for i in 12:
		var origin := Vector2(i * 170 - 50, 1035 + sin(i * 1.6) * 26)
		draw_line(Geo.project(origin), Geo.project(origin + Vector2(70, 0)), Color("8fb5bb"), 2, true)
	if road.size() > 1:
		draw_polyline(road, Color("cbc2a7"), ROAD_WIDTH + 6, true)
		draw_polyline(road, Color("e5d9ba"), ROAD_WIDTH, true)
		for endpoint in [road[0], road[-1]]:
			draw_circle(endpoint, ROAD_WIDTH * 0.5, Color("e5d9ba"))
	for branch in [[Vector2(315, 325), Vector2(325, 440), HOME_GATE], [Vector2(890, 285), Vector2(890, 345), GRAND_GATE, Vector2(900, 530)], [Vector2(490, 625), Vector2(365, 720)]]:
		draw_polyline(_smooth(branch), Color("d6c7a4"), 45, true)
		for endpoint in [branch[0], branch[-1]]:
			draw_circle(Geo.project(endpoint), 22.5, Color("d6c7a4"))
	var farm := [Vector2(120, 665), Vector2(345, 650), Vector2(400, 785), Vector2(145, 805)]
	draw_colored_polygon(Geo.points(farm), Color("c8b995"))
	draw_polyline(Geo.points(farm + [farm[0]]), Color("a69e80"), 2, true)
	for i in 5:
		var y := 682 + i * 23
		draw_line(Geo.project(Vector2(149, y)), Geo.project(Vector2(345 + i * 5, y - 8)), Color("989f7c"), 6, true)
	draw_colored_polygon(Geo.points(MARKET), Color("d5cdb3"))
	draw_polyline(Geo.points(MARKET + [MARKET[0]]), Color("b7ae94"), 2, true)
	for line in walls:
		draw_line(line[0], line[1], Geo.INK, 11, true)
		draw_line(line[0] + Vector2(0, -8), line[1] + Vector2(0, -8), Color("b9b9a5"), 9, true)
		draw_line(line[0] + Vector2(0, -13), line[1] + Vector2(0, -13), Color("e5e1d0"), 3, true)
	for gate in [HOME_GATE, GRAND_GATE]:
		var p := Geo.project(gate)
		for x in [-45, 45]:
			var post := p + Geo.project(Vector2(x, 0))
			draw_line(post, post + Vector2(0, -22), Geo.INK, 10, true)
			draw_circle(post + Vector2(0, -22), 6, Color("c8c5ae"))
		# Gate width measuring line; placed on ground.
		draw_line(p + Vector2(-31, 14), p + Vector2(31, 25), Color(0.37, 0.45, 0.39, 0.6), 1, true)
	label_at("01  主角家园", Vector2(155, 110), 23)
	label_at("02  祖辈独立住所", Vector2(760, 65), 23)
	label_at("03  集市", Vector2(1370, 475), 23)
	label_at("近家农田 · 仅占位", Vector2(125, 850), 17)
	label_at("院门", Vector2(445, 580), 15)
	label_at("院门", Vector2(935, 465), 15)
	label_at("开敞河岸  /  可自由行走", Vector2(755, 825), 19)
	label_at("河流 · 不可通行", Vector2(1030, 1080), 19, Color("547d86"))
	label_at("高位斜角投影 · 尺度与镜头均为测试参数", Vector2(610, -35), 16)
	if show_collisions:
		for item in obstacles:
			if item.has("polygon"):
				var poly: PackedVector2Array = item.polygon
				draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0.75, 0.28, 0.19, 0.8), 2)
			else:
				draw_arc(item.circle, item.radius, 0, TAU, 24, Color("c65740"), 2)

func label_at(text: String, point: Vector2, size: int, color := Color("62665a")) -> void:
	if is_instance_valid(font):
		draw_string(font, Geo.project(point), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
