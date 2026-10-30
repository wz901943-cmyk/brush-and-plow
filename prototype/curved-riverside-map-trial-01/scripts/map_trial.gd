extends Node2D

const Actor = preload("res://scripts/player.gd")
const Terrain = preload("res://scripts/terrain.gd")
const Prop = preload("res://scripts/scenery.gd")
var layout: Dictionary
var art_definition: Dictionary
var bank: Curve2D
var yard_curve: Curve2D
var ground: Node2D
var depth: Node2D
var player: CharacterBody2D
var camera: Camera2D
var plots: TileMapLayer
var water_body: StaticBody2D
var world_bounds := Rect2(0, 0, 1440, 960)
var sorted_props: Array[Node2D] = []
var wall_segments: Array[Node2D] = []
var house: Node2D
var tree: Node2D
var hud: CanvasLayer
var hint: Label
var context: Label
var overview := false
var user_zoom := 1.05
var demo_active := false
var demo_path: Array[Vector2] = []
var demo_index := 0
var render_mode := false

func _ready() -> void:
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://map_layout.json"))
	art_definition = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art-r01/PLACEMENT.json"))
	bank = curve_from(layout.river_curve)
	yard_curve = curve_from(layout.yard_path)
	var guide := Path2D.new()
	guide.name = "EditableRiverCurveGuide"
	guide.curve = bank
	add_child(guide)
	var path_guide := Path2D.new()
	path_guide.name = "EditableYardPathGuide"
	path_guide.curve = yard_curve
	add_child(path_guide)
	ground = Terrain.new()
	ground.name = "DrawnGroundAndWater"
	ground.bank = bank
	ground.yard_path = yard_curve
	ground.bank_points = bank.get_baked_points()
	var water: PackedVector2Array = ground.bank_points.duplicate()
	water.append(Vector2(1530, 1010))
	water.append(Vector2(-90, 1010))
	ground.water_polygon = water
	add_child(ground)
	water_body = solid_polygon("WaterBlockedFromSameCurve", water)
	make_plots()
	depth = Node2D.new()
	depth.name = "FeetYSortedSceneryAndHeroine"
	depth.y_sort_enabled = true
	add_child(depth)
	# Roof, facade and footprint are independent of the ground and the river.
	house = sprite_prop("House", "house", point(layout.house), Vector2(215, 289))
	add_shape(house, PackedVector2Array([Vector2(-175,-151), Vector2(189,-169), Vector2(189,-62), Vector2(89,0), Vector2(-175,-42)]))
	tree = sprite_prop("Camphor", "camphor", point(layout.tree), Vector2(160, 302))
	add_circle(tree, Vector2(0, -4), 15)
	var table := sprite_prop("TeaTable", "tea-table", point(layout.tea_table), Vector2(90, 100))
	add_shape(table, PackedVector2Array([Vector2(-75,-60), Vector2(47,-80), Vector2(80,-54), Vector2(-45,-30)]))
	add_shape(table, PackedVector2Array([Vector2(-52,-20), Vector2(42,-36), Vector2(58,-18), Vector2(-32,0)]))
	for wall in layout.walls:
		make_wall(point(wall[0]), point(wall[1]))
	for pos in [Vector2(775, 504), Vector2(921, 504)]:
		var post := primitive_prop("GatePost", "gate_post", pos)
		add_circle(post, Vector2(0, -4), 10)
	for pos in [Vector2(305, 219), Vector2(293, 267), Vector2(307, 319), Vector2(321, 373), Vector2(340, 426), Vector2(1110, 425), Vector2(1164, 262), Vector2(1180, 340), Vector2(209, 454), Vector2(1280, 545), Vector2(1230, 219)]:
		var shrub := sprite_prop("Shrub", "shrub", pos, Vector2.ZERO)
		shrub.get_node("SeparateScenerySprite").flip_h = int(pos.x) % 2 == 0
		add_circle(shrub, Vector2(0, -8), 18)
	for pos in [Vector2(198, 568), Vector2(516, 667), Vector2(1106, 697)]:
		primitive_prop("BankStone", "stone", pos)
	for distance in [90.0, 320.0, 680.0, 1035.0, 1420.0]:
		primitive_prop("BankReeds", "reeds", bank.sample_baked(distance) + Vector2(0, 8))
	make_bounds()
	player = Actor.new()
	player.position = point(layout.spawn)
	depth.add_child(player)
	camera = Camera2D.new()
	camera.name = "RiversideCamera"
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	make_hud()
	update_camera()

func point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))

func curve_from(entries: Array) -> Curve2D:
	var curve := Curve2D.new()
	curve.bake_interval = 6.0
	for entry: Dictionary in entries:
		curve.add_point(point(entry.p), point(entry.get("in", [0,0])), point(entry.get("out", [0,0])))
	return curve

func solid_polygon(body_name: String, polygon: PackedVector2Array) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 2
	var shape := CollisionPolygon2D.new()
	shape.polygon = polygon
	body.add_child(shape)
	add_child(body)
	return body

func add_shape(parent: Node2D, polygon: PackedVector2Array) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	var shape := CollisionPolygon2D.new()
	shape.polygon = polygon
	body.add_child(shape)
	parent.add_child(body)

func add_circle(parent: Node2D, offset: Vector2, radius: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	shape.position = offset
	body.add_child(shape)
	parent.add_child(body)

func sprite_prop(prop_name: String, asset: String, pos: Vector2, anchor: Vector2) -> Node2D:
	var prop := Node2D.new()
	prop.name = prop_name
	prop.position = pos
	var sprite := Sprite2D.new()
	sprite.name = "SeparateScenerySprite"
	var generated: Dictionary = art_definition.get(asset, {})
	sprite.texture = load(str(generated.file)) if not generated.is_empty() else load("res://assets/scenery/%s.svg" % asset)
	sprite.centered = false
	var scale_value := float(generated.get("scale", 1.0))
	var anchor_value: Vector2 = point(generated.anchor) if not generated.is_empty() else anchor
	sprite.scale = Vector2.ONE * scale_value
	sprite.position = -anchor_value * scale_value
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	prop.add_child(sprite)
	depth.add_child(prop)
	sorted_props.append(prop)
	return prop

func primitive_prop(prop_name: String, prop_kind: String, pos: Vector2) -> Node2D:
	var prop := Prop.new()
	prop.name = prop_name
	prop.kind = prop_kind
	prop.position = pos
	depth.add_child(prop)
	return prop

func make_wall(start: Vector2, finish: Vector2) -> void:
	var count := int(ceil(start.distance_to(finish) / 48.0))
	for i in range(count):
		var a := start.lerp(finish, float(i) / count)
		var b := start.lerp(finish, float(i + 1) / count)
		var segment := primitive_prop("WallSegment", "wall", (a + b) * 0.5)
		segment.a = a - segment.position
		segment.b = b - segment.position
		segment.uv_start = start.distance_to(a) / 320.0
		segment.uv_end = start.distance_to(b) / 320.0
		var normal := (b - a).normalized().orthogonal() * 4
		add_shape(segment, PackedVector2Array([segment.a + normal, segment.b + normal, segment.b - normal, segment.a - normal]))
		wall_segments.append(segment)

func make_plots() -> void:
	plots = TileMapLayer.new()
	plots.name = "SmallRegularVegetablePatch"
	plots.position = point(layout.plot_origin)
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(46, 32)
	var source := TileSetAtlasSource.new()
	source.texture = load("res://assets/scenery/soil-atlas.svg")
	source.texture_region_size = Vector2i(46, 32)
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	tile_set.add_source(source, 0)
	tile_set.add_custom_data_layer()
	tile_set.set_custom_data_layer_name(0, "trial_walkable")
	tile_set.set_custom_data_layer_type(0, TYPE_BOOL)
	for x in range(2):
		source.get_tile_data(Vector2i(x, 0), 0).set_custom_data("trial_walkable", true)
	plots.tile_set = tile_set
	plots.collision_enabled = false
	add_child(plots)
	for x in range(3):
		for y in range(2):
			plots.set_cell(Vector2i(x, y), 0, Vector2i(1 if (x + y) % 3 == 0 else 0, 0))

func make_bounds() -> void:
	for rect in [Rect2(-40,-40,1520,64), Rect2(-40,0,64,1000), Rect2(1416,0,64,1000), Rect2(-40,936,1520,64)]:
		solid_polygon("TrialBoundary", PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x,0), rect.end, rect.position + Vector2(0,rect.size.y)]))

func make_label(text_value: String, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.974,0.963,0.901,0.96)
	style.border_color = Color("bdc5a6")
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func make_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "TrialHUD"
	add_child(hud)
	var full := Control.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(full)
	var title_panel := PanelContainer.new()
	title_panel.position = Vector2(24, 22)
	title_panel.add_theme_stylebox_override("panel", panel_style())
	full.add_child(title_panel)
	var title_rows := VBoxContainer.new()
	title_panel.add_child(title_rows)
	title_rows.add_child(make_label("晴耕雨画  /  曲岸小院", 22, Color("59664f")))
	title_rows.add_child(make_label("庭院与河岸 · 地图试作 01", 13, Color("8b967c")))
	var controls := HBoxContainer.new()
	controls.anchor_left = 1.0
	controls.anchor_right = 1.0
	controls.offset_left = -264
	controls.offset_right = -24
	controls.offset_top = 24
	controls.offset_bottom = 66
	controls.add_theme_constant_override("separation", 8)
	full.add_child(controls)
	for item in [["全景 · Tab", "overview"], ["回院 · R", "reset"]]:
		var button := Button.new()
		button.text = item[0]
		button.custom_minimum_size = Vector2(115, 42)
		button.add_theme_stylebox_override("normal", panel_style())
		button.add_theme_stylebox_override("hover", panel_style())
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_color_override("font_color", Color("626e58"))
		button.focus_mode = Control.FOCUS_NONE
		if item[1] == "overview":
			button.pressed.connect(toggle_overview)
		else:
			button.pressed.connect(reset_player)
		controls.add_child(button)
	var footer := PanelContainer.new()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 24
	footer.offset_right = -24
	footer.offset_top = -84
	footer.offset_bottom = -20
	footer.add_theme_stylebox_override("panel", panel_style())
	full.add_child(footer)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	footer.add_child(columns)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(rows)
	hint = make_label("沿院门走向河岸，试试贴岸转弯。", 16, Color("647356"))
	rows.add_child(hint)
	rows.add_child(make_label("WASD / 方向键行走   ·   滚轮 / ＋－缩放   ·   P 沿岸演示   ·   Esc 退出", 13, Color("8c967c")))
	columns.add_child(make_label("小片试走\n柔和日光 · 水乡", 14, Color("879578")))
	context = make_label("", 15, Color("6f7c60"))
	context.position = Vector2(462, 112)
	full.add_child(context)

func update_camera() -> void:
	var zoom_value := 0.82 if overview else user_zoom
	camera.zoom = Vector2.ONE * zoom_value
	var focus := Vector2(720, 462) if overview else player.position + Vector2(0,-75)
	var half_view := Vector2(1280,800) / (2 * zoom_value)
	camera.position = Vector2(clampf(focus.x, half_view.x, 1440 - half_view.x) if half_view.x < 720 else 720.0, clampf(focus.y, half_view.y, 960 - half_view.y) if half_view.y < 480 else 480.0)

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	update_camera()
	for prop in sorted_props:
		var sprite := prop.get_node("SeparateScenerySprite") as Sprite2D
		var area := sprite.get_global_transform() * sprite.get_rect()
		var actor_rect := Rect2(player.position - Vector2(22,72), Vector2(44,72))
		var obscures := player.position.y < prop.position.y - 6 and area.intersects(actor_rect)
		sprite.modulate.a = 0.52 if obscures else 1.0
	context.text = "屋门前 · 本轮先体验院外空间" if player.position.distance_to(point(art_definition.house.door_stand)) < 47 else ""
	if demo_active:
		if demo_index >= demo_path.size():
			stop_demo()
		else:
			var difference := demo_path[demo_index] - player.position
			if difference.length() < 7:
				demo_index += 1
				player.drive_vector = Vector2.ZERO
			else:
				player.drive_vector = difference.normalized()

func toggle_overview() -> void:
	overview = not overview
	update_camera()

func reset_player() -> void:
	stop_demo()
	player.reset_at(point(layout.spawn))

func start_demo() -> void:
	player.reset_at(point(layout.spawn))
	demo_path = [Vector2(746,431), Vector2(847,488), Vector2(854,563), Vector2(858,593)]
	var nearest := bank.get_closest_offset(Vector2(858,650))
	for distance in range(int(nearest) - 65, 210, -65):
		demo_path.append(bank.sample_baked(distance) + Vector2(0,-57))
	for distance in range(260, int(nearest), 65):
		demo_path.append(bank.sample_baked(distance) + Vector2(0,-57))
	demo_path.append_array([Vector2(858,593), Vector2(852,551), Vector2(847,487), Vector2(746,431), point(layout.spawn)])
	demo_index = 0
	demo_active = true
	player.driven = true
	hint.text = "沿岸散步中 · 按任意方向键接管行走"

func stop_demo() -> void:
	demo_active = false
	if is_instance_valid(player):
		player.driven = render_mode
		player.drive_vector = Vector2.ZERO
	if is_instance_valid(hint):
		hint.text = "沿院门走向河岸，试试贴岸转弯。"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			stop_demo()
		match event.physical_keycode:
			KEY_TAB: toggle_overview()
			KEY_R: reset_player()
			KEY_P:
				if demo_active: stop_demo()
				else: start_demo()
			KEY_ESCAPE: get_tree().quit()
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: change_zoom(0.1)
			KEY_MINUS, KEY_KP_SUBTRACT: change_zoom(-0.1)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: change_zoom(0.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: change_zoom(-0.1)

func change_zoom(amount: float) -> void:
	overview = false
	user_zoom = clampf(user_zoom + amount, 0.9, 1.5)
	update_camera()
