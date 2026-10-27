extends Node2D

const Geo = preload("res://scripts/geometry.gd")
const Actor = preload("res://scripts/actor.gd")
const Prop = preload("res://scripts/prop.gd")
const TreeProp = preload("res://scripts/tree.gd")
const L = preload("res://scripts/layout.gd")

var player: CharacterBody2D
var camera: Camera2D
var props: Array[Node2D] = []
var obstacles: Array[Dictionary] = []
var walls: Array[Dictionary] = []
var gates: Array[PackedVector2Array] = []
var font: SystemFont
var status: Label
var camera_mode := "follow"
var follow_zoom := 1.10
var show_collisions := false
var demo_running := false
var demo_index := 0
var demo_points: Array[Vector2] = []
var message := "V2 候选尺寸 · V1 工程保持原样"
var screenshot_requested := false
var telemetry_elapsed := 0.0
var last_window_size := Vector2i.ZERO

func _ready() -> void:
	_setup_input()
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	var sorted := Node2D.new()
	sorted.y_sort_enabled = true
	add_child(sorted)
	player = Actor.new()
	player.position = Geo.project(L.SPAWN)
	sorted.add_child(player)
	_add_building(sorted, L.HOME_RECT, "house", Color("959b96"), "home_building")
	_add_building(sorted, L.GRAND_RECT, "house", Color("a6a89c"), "grand_building")
	_add_building(sorted, L.STALL_WEST, "stall", Color("bba68b"), "stall_west")
	_add_building(sorted, L.STALL_EAST, "stall", Color("b4a58d"), "stall_east")
	_add_yard(L.HOME_YARD, L.HOME_GAPS, "home_wall", false)
	_add_yard(L.GRAND_YARD, [4], "grand_wall", false)
	_add_yard(L.ANIMAL_YARD, [5], "animal_fence", true)
	var river := L.RIVER_BANK.duplicate()
	river.append_array([Vector2(3200, 2100), Vector2(-600, 2100)])
	_polygon_collider(Geo.points(river), "river")
	for line in [[Vector2(-300, -140), Vector2(3030, -140)], [Vector2(-300, -140), Vector2(-300, 1300)], [Vector2(3030, -140), Vector2(3030, 1450)]]:
		_segment_collider(Geo.project(line[0]), Geo.project(line[1]), "boundary", 12)
	for loc in [Vector2(50, 130), Vector2(865, 180), Vector2(1380, 170), Vector2(1900, 390), Vector2(1860, 530), Vector2(2700, 950), Vector2(480, 1020)]:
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
	camera = Camera2D.new()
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

func _add_yard(vertices: Array, gaps: Array, id: String, fence: bool) -> void:
	var poly := Geo.points(vertices)
	for i in poly.size():
		var line := PackedVector2Array([poly[i], poly[(i + 1) % poly.size()]])
		if i in gaps:
			gates.append(line)
		else:
			walls.append({"line": line, "fence": fence})
			_segment_collider(line[0], line[1], id, 5)

func _polygon_collider(poly: PackedVector2Array, id: String) -> void:
	var body := StaticBody2D.new()
	body.set_meta("obstacle_id", id)
	var shape := CollisionPolygon2D.new()
	shape.polygon = poly
	body.add_child(shape)
	add_child(body)
	obstacles.append({"id": id, "polygon": poly})

func _segment_collider(a: Vector2, b: Vector2, id: String, thickness: float) -> void:
	var normal := (b - a).normalized().orthogonal() * thickness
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
	player.reset_to(Geo.project(L.SPAWN))
	message = "已回家 · 院内不含种植和养殖区"
	_update_camera()

func start_demo() -> void:
	reset_player()
	demo_points.clear()
	for p in L.PRODUCTION_ROUTE:
		demo_points.append(Geo.project(p))
	for p in L.VILLAGE_ROUTE:
		demo_points.append(Geo.project(p))
	for i in range(L.VILLAGE_ROUTE.size() - 2, -1, -1):
		demo_points.append(Geo.project(L.VILLAGE_ROUTE[i]))
	demo_index = 1
	demo_running = true
	player.driven = true
	message = "演示：种植→独立养殖→祖辈→集市→返回；方向键接管"

func _physics_process(_delta: float) -> void:
	if demo_running:
		if Input.get_vector("left", "right", "up", "down").length_squared() > 0:
			demo_running = false
			player.driven = false
			message = "已手动接管"
		else:
			if player.position.distance_to(demo_points[demo_index]) < 5:
				demo_index += 1
			if demo_index == demo_points.size():
				demo_running = false
				player.drive_vector = Vector2.ZERO
				player.driven = false
				message = "V2 完整往返演示完成"
			else:
				player.drive_vector = (demo_points[demo_index] - player.position).normalized()
	_update_camera()

func _process(delta: float) -> void:
	var ground := Geo.unproject(player.position)
	var area := "道路 / 开敞河岸"
	for zone in [{"poly": L.HOME_YARD, "label": "生活庭院"}, {"poly": L.FARM, "label": "固定种植占位"}, {"poly": L.ANIMAL_YARD, "label": "独立养殖占位"}, {"poly": L.GRAND_YARD, "label": "祖辈家"}, {"poly": L.MARKET, "label": "集市"}]:
		if Geometry2D.is_point_in_polygon(player.position, Geo.points(zone.poly)):
			area = zone.label
	status.text = "%s  |  地面 (%.0f, %.0f)  |  行走 %.0f px / %.1f 秒  |  缩放 %.2f\n%s" % [area, ground.x, ground.y, player.travel_distance, player.travel_distance / Actor.SPEED, camera.zoom.x, message]
	if last_window_size != DisplayServer.window_get_size():
		last_window_size = DisplayServer.window_get_size()
		_update_camera()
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
				file.store_string(JSON.stringify({"pid": OS.get_process_id(), "position": [player.position.x, player.position.y], "ground": [ground.x, ground.y], "area": area, "distance": player.travel_distance, "camera_mode": camera_mode, "zoom": camera.zoom.x, "demo_running": demo_running, "message": message, "contacts": hits, "window_size": [last_window_size.x, last_window_size.y], "ghosted": props[0].ghosted}))
				file.close()

func _update_camera() -> void:
	if not is_instance_valid(camera):
		return
	if camera_mode == "follow":
		camera.position = player.position + Vector2(0, -85)
		camera.zoom = Vector2.ONE * follow_zoom
	else:
		var world_rect := Rect2(-220, -70, 1600, 1030) if camera_mode == "home" else Rect2(-310, -80, 3350, 1580)
		var points := Geo.rect_points(world_rect)
		var bounds := Rect2(points[0], Vector2.ZERO)
		for p in points:
			bounds = bounds.expand(p)
		bounds = bounds.grow(60)
		camera.position = bounds.get_center()
		var size := get_viewport_rect().size
		camera.zoom = Vector2.ONE * minf((size.x - 50) / bounds.size.x, (size.y - 205) / bounds.size.y)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_R:
			reset_player()
		KEY_TAB:
			camera_mode = "map" if camera_mode != "map" else "follow"
			_update_camera()
		KEY_F3:
			camera_mode = "home" if camera_mode != "home" else "follow"
			_update_camera()
		KEY_EQUAL, KEY_KP_ADD:
			follow_zoom = clampf(follow_zoom + 0.1, 0.55, 1.8)
			camera_mode = "follow"
			_update_camera()
		KEY_MINUS, KEY_KP_SUBTRACT:
			follow_zoom = clampf(follow_zoom - 0.1, 0.55, 1.8)
			camera_mode = "follow"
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
	var path := "res://evidence/v2-runtime-%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	var result := get_viewport().get_texture().get_image().save_png(path)
	message = "V2 实际运行截图已保存 evidence/" if result == OK else "截图失败：%s" % result

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = font
	theme.set_color("font_color", "Label", Color("3d514b"))
	root.theme = theme
	layer.add_child(root)
	for panel in [{"top": true, "height": 106}, {"top": false, "height": 78}]:
		var box := ColorRect.new()
		box.color = Color(0.97, 0.96, 0.90, 0.97)
		box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if panel.top else Control.PRESET_BOTTOM_WIDE)
		if panel.top:
			box.offset_bottom = panel.height
		else:
			box.offset_top = -panel.height
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(box)
	var title := Label.new()
	title.position = Vector2(24, 10)
	title.text = "晴耕雨画    /    V2 家园空间候选    ·    V1 保留"
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)
	var keys := Label.new()
	keys.position = Vector2(24, 47)
	keys.text = "WASD / 方向键 移动   R 回家解卡   Tab 全村   F3 家园概览   +/- 缩放   F1 碰撞线   F2 完整往返   F12 截图"
	keys.add_theme_font_size_override("font_size", 15)
	root.add_child(keys)
	var legend := Label.new()
	legend.position = Vector2(24, 76)
	legend.text = "实线墙/围栏有碰撞 · 三种虚线仅作扩展预留，可穿越 · 所有分区为测试占位，面积与开放阶段未定"
	legend.add_theme_font_size_override("font_size", 14)
	root.add_child(legend)
	status = Label.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	status.offset_left = 24
	status.offset_top = -68
	status.add_theme_font_size_override("font_size", 15)
	root.add_child(status)

func _draw() -> void:
	draw_colored_polygon(Geo.rect_points(Rect2(-600, -300, 3900, 2500)), Color("dce0cf"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261027
	for i in 270:
		var p := Geo.project(Vector2(rng.randf_range(-280, 3000), rng.randf_range(-80, 1400)))
		draw_line(p, p + Vector2(5, -2), Color(0.4, 0.48, 0.35, 0.10), 1)
	draw_colored_polygon(Geo.points(L.HOME_YARD), Color("e8e3cf"))
	draw_colored_polygon(Geo.points(L.GRAND_YARD), Color("e6e2cf"))
	var water := L.RIVER_BANK.duplicate()
	water.append_array([Vector2(3200, 2100), Vector2(-600, 2100)])
	draw_colored_polygon(Geo.points(water), Color("b0cbcd"))
	draw_polyline(Geo.points(L.RIVER_BANK), Color("8dada4"), 16, true)
	draw_polyline(Geo.points(L.RIVER_BANK), Color("f2efdf"), 5, true)
	for i in 18:
		var origin := Vector2(i * 180 - 300, 1390 + sin(i * 1.5) * 30)
		draw_line(Geo.project(origin), Geo.project(origin + Vector2(70, 0)), Color("8fb5bb"), 2, true)
	# Soft floor patches mark uses without mandatory furniture or collision.
	draw_colored_polygon(Geo.rect_points(Rect2(160, 385, 120, 210)), Color("cbd2b5"))
	draw_colored_polygon(Geo.rect_points(Rect2(350, 515, 200, 135)), Color("e0dbc5"))
	draw_colored_polygon(Geo.rect_points(Rect2(530, 375, 215, 240)), Color("e2dec7"))
	draw_colored_polygon(Geo.points(L.FARM), Color("c8b995"))
	draw_polyline(Geo.points(L.FARM + [L.FARM[0]]), Color("a69e80"), 2, true)
	for i in 6:
		var y := 205 + i * 34
		draw_line(Geo.project(Vector2(980, y)), Geo.project(Vector2(1270, y + 2)), Color("989f7c"), 6, true)
	draw_colored_polygon(Geo.points(L.ANIMAL_YARD), Color("d3ceba"))
	draw_colored_polygon(Geo.points(L.MARKET), Color("d5cdb3"))
	draw_polyline(Geo.points(L.MARKET + [L.MARKET[0]]), Color("b7ae94"), 2, true)
	_reserve(L.HOUSE_RESERVE, Color("aa8860"))
	_reserve(L.YARD_RESERVE, Color("9292aa"))
	_reserve(L.FARM_RESERVE, Color("7c9970"))
	# Paths must stay visible above all floor-use patches and reserve tinting.
	_path(L.MAIN_ROAD, L.ROAD_WIDTH, Color("e5d9ba"))
	for branch in [L.DOOR_PATH, L.FARM_PATH, L.ANIMAL_PATH, L.GRAND_PATH]:
		_path(branch, 48, Color("d6c7a4"))
	_path([Vector2(1030, 500), Vector2(1340, 550), Vector2(1450, 800)], 40, Color("ddd2b6"))
	_path([Vector2(2500, 1100), Vector2(2670, 1120), L.WATER_INTERFACE], 55, Color("d6c7a4"))
	_path([Vector2(2500, 950), Vector2(2670, 870), L.WORKSHOP_INTERFACE], 48, Color("d6c7a4"))
	for wall in walls:
		var line: PackedVector2Array = wall.line
		draw_line(line[0], line[1], Geo.INK, 10, true)
		var height := 9.0 if wall.fence else 14.0
		draw_line(line[0] + Vector2(0, -height), line[1] + Vector2(0, -height), Color("b9b9a5"), 7 if wall.fence else 9, true)
		draw_line(line[0] + Vector2(0, -height - 3), line[1] + Vector2(0, -height - 3), Color("e5e1d0"), 2, true)
	for line in gates:
		for post in line:
			draw_line(post, post + Vector2(0, -22), Geo.INK, 10, true)
			draw_circle(post + Vector2(0, -22), 6, Color("c8c5ae"))
	_text("01 主角家园 · 生活庭院", Vector2(160, 95), 23)
	_text("生活 / 会客空地", Vector2(345, 550), 18)
	_text("园艺留白", Vector2(165, 490), 17)
	_text("自由布置留白", Vector2(545, 410), 18)
	_text("① 房屋扩建预留\n可走 · 不代表已建房间", Vector2(475, 240), 16, Color("816747"))
	_text("② 庭院范围扩大预留\n可走 · 边界阶段未定", Vector2(-175, 390), 17, Color("707086"))
	_text("③ 农业区域解锁预留\n可走 · 不承诺开放顺序", Vector2(960, 15), 17, Color("627958"))
	_text("家旁 · 固定种植占位\n无种植逻辑", Vector2(980, 150), 19)
	_text("家旁 · 独立养殖占位\n动物种类 / 数量 / 设施未定", Vector2(1005, 615), 19)
	_text("主院门", L.HOME_GATE + Vector2(65, 50), 16)
	_text("通往家旁生产区", L.PRODUCTION_GATE + Vector2(35, -30), 15)
	_text("02 祖辈独立住所", Vector2(1500, 265), 23)
	_text("03 集市", Vector2(2240, 845), 23)
	_text("开敞河岸 · 可自由行走", Vector2(1180, 1100), 20)
	_interface(L.WATER_INTERFACE, "村庄独立养鱼水域 →\n接口示意 · 无切换 / 无生产")
	_interface(L.WORKSHOP_INTERFACE, "村庄 / 手艺人公共工坊 →\n接口示意 · 无切换 / 无生产")
	_text("河流不可通行 · 鱼塘另在村庄独立水域", Vector2(1650, 1390), 19, Color("547d86"))
	if show_collisions:
		for item in obstacles:
			if item.has("polygon"):
				var poly: PackedVector2Array = item.polygon
				draw_polyline(poly + PackedVector2Array([poly[0]]), Color(0.75, 0.28, 0.19, 0.8), 2)
			else:
				draw_arc(item.circle, item.radius, 0, TAU, 24, Color("c65740"), 2)

func _path(points: Array, width: float, color: Color) -> void:
	draw_polyline(_smooth(points), color, width, true)
	for endpoint in [points[0], points[-1]]:
		draw_circle(Geo.project(endpoint), width * 0.5, color)

func _reserve(rect: Rect2, color: Color) -> void:
	var poly := Geo.rect_points(rect)
	draw_colored_polygon(poly, Color(color, 0.09))
	for i in 4:
		var a := poly[i]
		var b := poly[(i + 1) % 4]
		var length := a.distance_to(b)
		var distance := 0.0
		while distance < length:
			draw_line(a.lerp(b, distance / length), a.lerp(b, minf(distance + 9, length) / length), color, 2, true)
			distance += 17

func _text(text: String, point: Vector2, size: int, color := Color("62665a")) -> void:
	if not is_instance_valid(font):
		return
	var line_index := 0
	for line in text.split("\n"):
		draw_string(font, Geo.project(point) + Vector2(0, line_index * (size + 6)), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		line_index += 1

func _interface(point: Vector2, label: String) -> void:
	var p := Geo.project(point)
	draw_line(p, p + Vector2(0, -30), Geo.INK, 4)
	draw_circle(p + Vector2(0, -32), 5, Color("adbdaf"))
	_text(label, point + Vector2(-90, -40), 18, Color("4c7068"))
