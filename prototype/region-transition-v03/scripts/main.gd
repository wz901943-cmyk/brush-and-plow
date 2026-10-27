extends Node2D

const Geo = preload("res://scripts/geometry.gd")
const Actor = preload("res://scripts/actor.gd")
const Region = preload("res://scripts/region.gd")
const MAPS := {"courtyard": preload("res://regions/courtyard.tscn"), "village": preload("res://regions/village.tscn")}
const FADE_SECONDS := 0.18
const PORTAL_GUARD_SECONDS := 0.25
const PORTAL_REARM_MARGIN := 15.0

var player: CharacterBody2D
var region: Node2D
var camera: Camera2D
var shade: ColorRect
var title: Label
var status: Label
var phase := "boot"
var target_region := ""
var fade_amount := 0.0
var guard_elapsed := 0.0
var portal_armed := false
var transition_count := 0
var rejected_requests := 0
var reset_count := 0
var arrival_free := true
var arrival_log: Array[Dictionary] = []
var show_collisions := false
var overview := false
var follow_zoom := 1.10
var capture_requested := false
var telemetry_elapsed := 0.0

func _ready() -> void:
	if "--window-test" in OS.get_cmdline_user_args():
		get_window().title = "晴耕雨画 · V3 持键复核测试（独立测试窗口）"
	_setup_input()
	player = Actor.new()
	add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = false
	add_child(camera)
	_setup_hud()
	_load_region("courtyard", true)
	phase = "idle"
	player.movement_locked = false
	_update_camera()

func _setup_input() -> void:
	for action in {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN]}:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var keys: Array = {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN]}[action]
		for key in keys:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)

func _load_region(id: String, initial: bool) -> void:
	if is_instance_valid(region):
		player.reparent(self)
		region.free()
	region = MAPS[id].instantiate()
	add_child(region)
	region.setup(player)
	player.reparent(region.sorted)
	player.position = Geo.project(Region.COURT_SPAWN) if initial else region.arrival
	player.velocity = Vector2.ZERO
	player.last_direction = Vector2.DOWN if initial else region.arrival_facing
	region.show_collisions = show_collisions
	for prop in region.props:
		prop.debug_shapes = show_collisions
	region.queue_redraw()
	portal_armed = false
	guard_elapsed = 0.0
	_update_camera()

func try_exit() -> bool:
	if phase != "idle" or not portal_armed or not region.portal_rect.has_point(player.position):
		rejected_requests += 1
		return false
	portal_armed = false
	target_region = "village" if region.region_id == "courtyard" else "courtyard"
	phase = "fade_out"
	fade_amount = 0
	player.movement_locked = true
	player.velocity = Vector2.ZERO
	return true

func _swap_region() -> void:
	# A queued swap from an earlier frame is cancelled if reset changed the phase.
	if phase != "swapping":
		return
	var from_id: String = region.region_id
	var previous_instance: int = region.get_instance_id()
	_load_region(target_region, false)
	transition_count += 1
	arrival_log.append({"from": from_id, "to": region.region_id, "position": [player.position.x, player.position.y], "facing": [player.last_direction.x, player.last_direction.y], "old_instance": previous_instance, "new_instance": region.get_instance_id(), "scene": region.scene_file_path})
	phase = "fade_in"
	fade_amount = 1

func request_reset() -> void:
	phase = "resetting"
	target_region = ""
	portal_armed = false
	player.movement_locked = true
	player.velocity = Vector2.ZERO
	_reset_now.call_deferred()

func _reset_now() -> void:
	if phase != "resetting":
		return
	player.driven = false
	player.drive_vector = Vector2.ZERO
	player.travel_distance = 0
	_load_region("courtyard", true)
	reset_count += 1
	fade_amount = 0
	phase = "idle"
	player.movement_locked = false

func is_position_free(point: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = Actor.RADIUS
	query.shape = circle
	query.transform = Transform2D(0, point)
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return player.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(region):
		return
	arrival_free = is_position_free(player.position)
	if phase == "idle":
		guard_elapsed += delta
		# Protect only this entrance, never ordinary movement. A safe arrival is
		# already outside the rectangle; if the player reaches it during cooldown,
		# they must step beyond its 15px outer margin before it can arm again.
		if not portal_armed and guard_elapsed >= PORTAL_GUARD_SECONDS and not region.portal_rect.grow(PORTAL_REARM_MARGIN).has_point(player.position):
			portal_armed = true
		if portal_armed and region.portal_rect.has_point(player.position):
			try_exit()
	_update_camera()

func _process(delta: float) -> void:
	if phase == "fade_out":
		fade_amount = minf(1, fade_amount + delta / FADE_SECONDS)
		if fade_amount >= 1:
			phase = "swapping"
			_swap_region.call_deferred()
	elif phase == "fade_in":
		fade_amount = maxf(0, fade_amount - delta / FADE_SECONDS)
		if fade_amount <= 0:
			phase = "idle"
			player.movement_locked = false
	shade.color.a = fade_amount
	title.text = "晴耕雨画  /  V3 跨区域往返    当前：%s" % region.display_name
	var hint := "走入绿色出口自动切换"
	if phase != "idle":
		hint = "短暂切换中 · 输入已锁定"
	elif not portal_armed:
		hint = "可继续按方向行走 · 当前出口保护中，离开外沿后重新启用"
	var ground := Geo.unproject(player.position)
	status.text = "%s  |  区域 %s  |  切换 %d 次  |  状态 %s  |  地面 (%.0f, %.0f)\n%s" % [region.display_name, region.region_id, transition_count, phase, ground.x, ground.y, hint]
	if capture_requested:
		capture_requested = false
		_capture.call_deferred()
	if "--telemetry" in OS.get_cmdline_user_args():
		telemetry_elapsed += delta
		if telemetry_elapsed > 0.15:
			telemetry_elapsed = 0
			var telemetry_path := "res://evidence/ui-state-window-test.json" if "--window-test" in OS.get_cmdline_user_args() else "res://evidence/ui-state.json"
			var file := FileAccess.open(telemetry_path, FileAccess.WRITE)
			if file:
				var hits: Array[String] = []
				for i in player.get_slide_collision_count():
					hits.append(player.get_slide_collision(i).get_collider().get_meta("obstacle_id", "unknown"))
				var screen := get_viewport_transform() * player.position
				var raw: Vector2 = player.raw_input_vector()
				file.store_string(JSON.stringify({"pid": OS.get_process_id(), "region": region.region_id, "scene": region.scene_file_path, "phase": phase, "count": transition_count, "reset_count": reset_count, "position": [player.position.x, player.position.y], "ground": [ground.x, ground.y], "screen": [screen.x, screen.y], "raw_input": [raw.x, raw.y], "facing": [player.last_direction.x, player.last_direction.y], "locked": player.movement_locked, "armed": portal_armed, "portal_guard_elapsed": guard_elapsed, "portal_inside": region.portal_rect.has_point(player.position), "arrival_free": arrival_free, "fade": fade_amount, "overview": overview, "zoom": camera.zoom.x, "contacts": hits, "window_size": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]}))
				file.close()

func _update_camera() -> void:
	if not is_instance_valid(region) or not is_instance_valid(camera):
		return
	if overview:
		var points := Geo.rect_points(region.bounds)
		var rect := Rect2(points[0], Vector2.ZERO)
		for p in points:
			rect = rect.expand(p)
		rect = rect.grow(65)
		var size := get_viewport_rect().size
		camera.position = rect.get_center()
		camera.zoom = Vector2.ONE * minf((size.x - 50) / rect.size.x, (size.y - 190) / rect.size.y)
	else:
		camera.position = player.position + Vector2(0, -85)
		camera.zoom = Vector2.ONE * follow_zoom
	camera.force_update_scroll()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_R:
			request_reset()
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
			region.show_collisions = show_collisions
			for prop in region.props:
				prop.debug_shapes = show_collisions
			region.queue_redraw()
		KEY_F12:
			capture_requested = true

func _capture() -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://evidence")
	var path := "res://evidence/v3-%s-%s.png" % [region.region_id, Time.get_datetime_string_from_system().replace(":", "-")]
	get_viewport().get_texture().get_image().save_png(path)

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	theme.default_font = font
	theme.set_color("font_color", "Label", Color("42574f"))
	root.theme = theme
	layer.add_child(root)
	for panel in [{"top": true, "height": 102}, {"top": false, "height": 80}]:
		var box := ColorRect.new()
		box.color = Color(0.97, 0.96, 0.90, 0.97)
		box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if panel.top else Control.PRESET_BOTTOM_WIDE)
		if panel.top:
			box.offset_bottom = panel.height
		else:
			box.offset_top = -panel.height
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(box)
	title = Label.new()
	title.position = Vector2(24, 10)
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)
	var keys := Label.new()
	keys.position = Vector2(24, 48)
	keys.text = "WASD / 方向键 移动    R 回庭院起点    Tab 当前区全景    +/- 缩放    F1 碰撞线    F12 截图"
	keys.add_theme_font_size_override("font_size", 15)
	root.add_child(keys)
	var note := Label.new()
	note.position = Vector2(24, 75)
	note.text = "仅生活庭院 ↔ 村庄两个独立场景 · 出口与落点为候选 · 淡入结束后可持续按方向走"
	note.add_theme_font_size_override("font_size", 14)
	root.add_child(note)
	status = Label.new()
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	status.offset_left = 24
	status.offset_top = -70
	status.add_theme_font_size_override("font_size", 15)
	root.add_child(status)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.12, 0.15, 0.14, 0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(shade)
