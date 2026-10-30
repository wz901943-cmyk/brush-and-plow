extends Node2D

const Geo = preload("res://scripts/geometry.gd")
const Actor = preload("res://scripts/actor.gd")
const Region = preload("res://scripts/region.gd")
const WaterAudio = preload("res://scripts/water_audio.gd")
const SelectedWaterAudio = preload("res://assets/audio/watering-04-trial-v01.wav")
const AUDIO_REVISION := "音效04试用 v0.1"
const WATER_VOLUME_DB := -2.0
const FEEL_REVISION := "倾壶落水 v0.2"
const INPUT_REVISION := "选格修复 v0.3"
const SAMPLE_REVISION := "柔色正背行走样例 v0.1"
const MAPS := {"courtyard": preload("res://regions/courtyard.tscn"), "farm": preload("res://regions/farm.tscn")}
const FADE_SECONDS := 0.18
const PORTAL_GUARD_SECONDS := 0.25
const PORTAL_REARM_MARGIN := 15.0
const PICKUP_RANGE := 66.0
const WATER_RANGE := 98.0
const POUR_START := 0.16
const WET_AT := 0.34
const POUR_DURATION := 0.90

# Lives above the disposable region scenes; intentionally never written to disk.
var can_equipped := false
var wet_tiles: Array[bool] = [false, false, false, false, false, false]
var pickup_count := 0
var water_successes := 0
var water_sound_count := 0
var click_attempts := 0
var last_action := ""
var hint := "走到院门外，可去看看家旁农场。"
var hint_remaining := 4.0
var aim_screen := Vector2(-1000, -1000)
var feedback_tile := -1
var feedback_time := 0.0
var watering_age := -1.0
var watering_tile := -1
var watering_committed := false
var watering_audio_started := false
var water_sound: AudioStreamPlayer
var audio_capture: AudioEffectCapture
var audio_peak := 0.0
var captured_audio_frames := 0
var audio_profile := "selected-04"
var recent_audio_peak := 0.0
var audio_fade: Tween
var audio_events: Array[Dictionary] = []
var mix_recording := false
var mix_saved := false
var recorded_mix := PackedVector2Array()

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
		get_window().title = "晴耕雨画 · V08 柔色正背行走复核 v0.4（音效04）"
	elif "--procedural-water-audio" in OS.get_cmdline_user_args():
		get_window().title = "晴耕雨画 · V08 原程序水声对照（柔色正背行走）"
	_setup_input()
	player = Actor.new()
	add_child(player)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = false
	add_child(camera)
	_setup_hud()
	_setup_water_sound()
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
	_cancel_watering()
	if is_instance_valid(region):
		player.reparent(self)
		region.free()
	region = MAPS[id].instantiate()
	add_child(region)
	region.setup(player, self)
	player.can_equipped = can_equipped
	player.reparent(region.sorted)
	player.position = Geo.project(Region.COURT_SPAWN) if initial else region.arrival
	player.velocity = Vector2.ZERO
	player.last_direction = Vector2.DOWN if initial else region.arrival_facing
	player.apply_facing()
	region.show_collisions = show_collisions
	for prop in region.props:
		prop.debug_shapes = show_collisions
	region.queue_redraw()
	portal_armed = false
	guard_elapsed = 0.0
	feedback_time = 0
	_update_aim()
	_update_camera()

func try_exit() -> bool:
	if phase != "idle" or not portal_armed or not region.portal_rect.has_point(player.position):
		rejected_requests += 1
		return false
	portal_armed = false
	_cancel_watering()
	target_region = "farm" if region.region_id == "courtyard" else "courtyard"
	phase = "fade_out"
	fade_amount = 0
	player.movement_locked = true
	player.stop_walk()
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
	_cancel_watering()
	phase = "resetting"
	target_region = ""
	portal_armed = false
	player.movement_locked = true
	player.stop_walk()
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

func _notify(action: String, message: String) -> void:
	last_action = action
	hint = message
	hint_remaining = 2.2

func try_pickup() -> bool:
	if phase != "idle":
		_notify("busy", "切换后再操作。")
		return false
	if can_equipped:
		_notify("already_equipped", "水壶已经拿好，指向田格即可浇水。")
		return false
	if region.region_id != "farm" or player.position.distance_to(Geo.project(Region.CAN_POINT)) > PICKUP_RANGE:
		_notify("pickup_far", "靠近农场入口的水壶，再按 E。")
		return false
	can_equipped = true
	player.can_equipped = true
	pickup_count += 1
	_notify("picked_up", "水壶已装备。走近田格，用鼠标指向一格，左键浇水。")
	return true

func _world_area_contains(point: Vector2) -> bool:
	var size := get_viewport_rect().size
	return Rect2(0, 110, size.x, maxf(0, size.y - 200)).has_point(point)

func _update_aim() -> void:
	if not is_instance_valid(region):
		return
	# InputEvent.position is already in viewport coordinates. The embedder
	# transform also includes window stretch/letterboxing, so inverting it here
	# applies that conversion twice after a resize or maximize.
	var focus_ok := DisplayServer.get_name() == "headless" or get_window().has_focus()
	region.target_tile = region.tile_at(get_canvas_transform().affine_inverse() * aim_screen) if phase == "idle" and focus_ok and _world_area_contains(aim_screen) else -1

func _hover_diagnostics() -> Dictionary:
	var logical_targets := []
	if region.region_id == "farm":
		for i in Region.COLS * Region.ROWS:
			var p: Vector2 = get_canvas_transform() * region.tile_center(i)
			logical_targets.append([p.x, p.y])
	var mouse := get_viewport().get_mouse_position()
	var old_world := get_viewport_transform().affine_inverse() * aim_screen
	var canvas_world := get_canvas_transform().affine_inverse() * aim_screen
	var hovered := get_viewport().gui_get_hovered_control()
	var screen_pointer := Vector2(DisplayServer.mouse_get_position())
	var from_screen := get_viewport().get_screen_transform().affine_inverse() * screen_pointer
	return {"viewport": [get_viewport_rect().size.x, get_viewport_rect().size.y], "mouse": [mouse.x, mouse.y], "stored": [aim_screen.x, aim_screen.y], "screen_pointer": [screen_pointer.x, screen_pointer.y], "from_screen": [from_screen.x, from_screen.y], "screen_transform": _matrix(get_viewport().get_screen_transform()), "window_mode": get_window().mode, "world_embedder_inverse": [old_world.x, old_world.y], "world_canvas_inverse": [canvas_world.x, canvas_world.y], "canvas": _matrix(get_canvas_transform()), "embedder": _matrix(get_viewport_transform()), "final": _matrix(get_viewport().get_final_transform()), "camera": [camera.position.x, camera.position.y], "zoom": camera.zoom.x, "focus": get_window().has_focus(), "gui_hover": str(hovered.get_path()) if hovered else "", "logical_targets": logical_targets}

func _matrix(t: Transform2D) -> Array:
	return [t.x.x, t.x.y, t.y.x, t.y.y, t.origin.x, t.origin.y]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		aim_screen = event.position
		_update_aim()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		aim_screen = event.position
		attempt_water()

func attempt_water() -> String:
	click_attempts += 1
	_update_aim()
	if phase != "idle":
		_notify("busy", "切换后再操作。")
	elif region.target_tile < 0:
		_notify("invalid", "请指向一格田地。")
	elif not can_equipped:
		_notify("no_tool", "先靠近入口的水壶，按 E 拿取装备。")
	elif player.position.distance_to(region.tile_center(region.target_tile)) > WATER_RANGE:
		_notify("far", "再靠近一点。")
	elif watering_age >= 0:
		_notify("pouring", "正在倾壶浇这一格。")
	elif wet_tiles[region.target_tile]:
		_notify("already_wet", "这格已经湿润了。可以照料别处，也可以离开。")
	else:
		watering_age = 0
		watering_tile = region.target_tile
		watering_committed = false
		watering_audio_started = false
		player.pour_age = 0
		player.pour_target = region.tile_center(watering_tile)
		feedback_tile = region.target_tile
		feedback_time = POUR_DURATION
		_notify("watering", "倾壶，水滴落向这一格。")
	return last_action

func _advance_watering(delta: float) -> void:
	if watering_age < 0:
		return
	watering_age += delta
	player.pour_age = watering_age
	if not watering_audio_started and watering_age >= POUR_START:
		if is_instance_valid(audio_fade):
			audio_fade.kill()
		water_sound.volume_db = WATER_VOLUME_DB
		water_sound.play()
		water_sound_count += 1
		watering_audio_started = true
		_audio_event("start")
		if is_instance_valid(audio_capture) and not mix_saved and not mix_recording:
			mix_recording = true
			recorded_mix.clear()
	if not watering_committed and watering_age >= WET_AT:
		wet_tiles[watering_tile] = true
		water_successes += 1
		watering_committed = true
		_audio_event("wet")
		_notify("watered", "水滴落地，土壤湿润了。可以继续，也可以自由回家。")
	if watering_age >= POUR_DURATION:
		_audio_event("end")
		watering_age = -1
		player.pour_age = -1

func _cancel_watering() -> void:
	if is_instance_valid(water_sound) and water_sound.playing:
		_audio_event("cancel")
		if not is_instance_valid(audio_fade) or not audio_fade.is_running():
			audio_fade = create_tween()
			audio_fade.tween_property(water_sound, "volume_db", -60.0, 0.035)
			audio_fade.tween_callback(water_sound.stop)
	watering_age = -1
	watering_tile = -1
	feedback_time = 0
	if is_instance_valid(player):
		player.pour_age = -1

func _audio_event(event: String) -> void:
	if "--telemetry" not in OS.get_cmdline_user_args():
		return
	audio_events.append({"event": event, "age": watering_age, "tile": watering_tile, "sounds": water_sound_count, "ms": Time.get_ticks_msec()})
	if audio_events.size() > 32:
		audio_events.pop_front()

func restart_session() -> void:
	can_equipped = false
	player.can_equipped = false
	wet_tiles.fill(false)
	pickup_count = 0
	water_successes = 0
	water_sound_count = 0
	click_attempts = 0
	if is_instance_valid(audio_capture):
		audio_capture.clear_buffer()
	audio_peak = 0
	captured_audio_frames = 0
	_notify("restarted", "重新开始：田地恢复干燥，水壶放回农场入口。")
	request_reset()

func _setup_water_sound() -> void:
	water_sound = AudioStreamPlayer.new()
	if "--procedural-water-audio" in OS.get_cmdline_user_args():
		audio_profile = "procedural-fallback"
		water_sound.stream = WaterAudio.make_stream()
	else:
		water_sound.stream = SelectedWaterAudio
	water_sound.volume_db = WATER_VOLUME_DB
	water_sound.max_polyphony = 1
	add_child(water_sound)
	if "--telemetry" in OS.get_cmdline_user_args():
		audio_capture = AudioEffectCapture.new()
		AudioServer.add_bus_effect(0, audio_capture)

func _save_runtime_mix() -> void:
	var pcm := PackedByteArray()
	pcm.resize(recorded_mix.size() * 4)
	for i in recorded_mix.size():
		pcm.encode_s16(i * 4, int(clampf(recorded_mix[i].x, -1, 1) * 32767))
		pcm.encode_s16(i * 4 + 2, int(clampf(recorded_mix[i].y, -1, 1) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.stereo = true
	stream.mix_rate = int(AudioServer.get_mix_rate())
	stream.data = pcm
	var file_name := "selected-04-runtime-mix.wav" if audio_profile == "selected-04" else "procedural-runtime-mix.wav"
	mix_saved = stream.save_to_wav("res://evidence/" + file_name) == OK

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
	_advance_watering(delta)
	hint_remaining = maxf(0, hint_remaining - delta)
	feedback_time = maxf(0, feedback_time - delta)
	# Keep hover synchronized even when the pointer is stationary while the
	# camera, window size, overview, or input focus changes.
	if DisplayServer.get_name() != "headless" and get_window().has_focus():
		aim_screen = get_viewport().get_mouse_position()
	_update_aim()
	if is_instance_valid(audio_capture) and audio_capture.get_frames_available() > 0:
		var buffer := audio_capture.get_buffer(audio_capture.get_frames_available())
		recent_audio_peak = 0
		captured_audio_frames += buffer.size()
		for sample in buffer:
			audio_peak = maxf(audio_peak, maxf(absf(sample.x), absf(sample.y)))
			recent_audio_peak = maxf(recent_audio_peak, maxf(absf(sample.x), absf(sample.y)))
		if mix_recording:
			recorded_mix.append_array(buffer)
			if recorded_mix.size() >= AudioServer.get_mix_rate() * 0.95:
				mix_recording = false
				_save_runtime_mix()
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
	var audio_label := AUDIO_REVISION if audio_profile == "selected-04" else "原程序水声对照"
	title.text = "晴耕雨画  /  V08 %s    当前：%s（柔色正背行走）" % [audio_label, region.display_name]
	var message := "可以自由离开；本次照料状态会保留。" if can_equipped else "水壶在农场入口附近，靠近按 E。"
	if hint_remaining > 0:
		message = hint
	if phase != "idle":
		message = "短暂切换中 · 淡入后可保持方向继续走"
	var ground := Geo.unproject(player.position)
	var target := "无"
	if region.target_tile >= 0:
		target = "%d 号格 · %s" % [region.target_tile + 1, "湿润" if wet_tiles[region.target_tile] else "干土"]
	status.text = "%s   |   水壶：%s   |   已湿 %d 格   |   目标：%s   |   区域 %s / %s\n%s" % [region.display_name, "已装备" if can_equipped else "未拿取", wet_tiles.count(true), target, region.region_id, phase, message]
	if capture_requested:
		capture_requested = false
		_capture.call_deferred()
	if "--telemetry" in OS.get_cmdline_user_args():
		telemetry_elapsed += delta
		if telemetry_elapsed > 0.15:
			telemetry_elapsed = 0
			var telemetry_path := "res://evidence/ui-state-window-test-%d.json" % OS.get_process_id() if "--window-test" in OS.get_cmdline_user_args() else "res://evidence/ui-state.json"
			var file := FileAccess.open(telemetry_path, FileAccess.WRITE)
			if file:
				var hits: Array[String] = []
				for i in player.get_slide_collision_count():
					hits.append(player.get_slide_collision(i).get_collider().get_meta("obstacle_id", "unknown"))
				var screen := get_viewport_transform() * player.position
				var raw: Vector2 = player.raw_input_vector()
				var targets := []
				if region.region_id == "farm":
					for i in Region.COLS * Region.ROWS:
						var p: Vector2 = get_viewport_transform() * region.tile_center(i)
						targets.append([p.x, p.y])
				file.store_string(JSON.stringify({"pid": OS.get_process_id(), "revision": SAMPLE_REVISION, "upstream_input_revision": INPUT_REVISION, "feel_revision": FEEL_REVISION, "heroine": player.sample_info(), "house_ghosted": region.props[0].ghosted, "region": region.region_id, "scene": region.scene_file_path, "phase": phase, "count": transition_count, "reset_count": reset_count, "position": [player.position.x, player.position.y], "ground": [ground.x, ground.y], "screen": [screen.x, screen.y], "raw_input": [raw.x, raw.y], "facing": [player.last_direction.x, player.last_direction.y], "locked": player.movement_locked, "armed": portal_armed, "portal_inside": region.portal_rect.has_point(player.position), "arrival_free": arrival_free, "overview": overview, "zoom": camera.zoom.x, "contacts": hits, "equipped": can_equipped, "wet": wet_tiles, "pickups": pickup_count, "watered": water_successes, "sounds": water_sound_count, "last_action": last_action, "target": region.target_tile, "targets": targets, "hint": hint, "audio_profile": audio_profile, "audio_seconds": water_sound.stream.get_length(), "audio_db": water_sound.volume_db, "audio_polyphony": water_sound.max_polyphony, "audio_playing": water_sound.playing, "recent_audio_peak": recent_audio_peak, "audio_events": audio_events, "mix_saved": mix_saved, "audio_peak": audio_peak, "audio_frames": captured_audio_frames, "hover_diag": _hover_diagnostics(), "watering_age": watering_age, "watering_tile": watering_tile, "can_tilt": player.can_pose().angle, "window_size": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]}))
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
	# Reproducible display-mode coverage in the isolated native QA window only.
	if "--window-test" in OS.get_cmdline_user_args():
		if event.physical_keycode == KEY_F9:
			get_window().mode = Window.MODE_FULLSCREEN
			return
		if event.physical_keycode == KEY_F10:
			get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN
			return
		if event.physical_keycode == KEY_F11:
			get_window().mode = Window.MODE_WINDOWED
			return
	match event.physical_keycode:
		KEY_R:
			request_reset()
		KEY_F5:
			restart_session()
		KEY_E:
			try_pickup()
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
			player.debug_contact = show_collisions
			region.show_collisions = show_collisions
			for prop in region.props:
				prop.debug_shapes = show_collisions
			region.queue_redraw()
		KEY_F12:
			capture_requested = true

func _capture() -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://evidence")
	var path := "res://evidence/v08-%s-%s-%d.png" % [region.region_id, Time.get_datetime_string_from_system().replace(":", "-"), Time.get_ticks_msec()]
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
	keys.text = "WASD / 方向键 移动    E 拿取装备水壶    鼠标选格 + 左键浇水    Tab 全景    +/- 缩放    F12 截图"
	keys.add_theme_font_size_override("font_size", 15)
	root.add_child(keys)
	var note := Label.new()
	note.position = Vector2(24, 75)
	note.text = "正背行走，左右静态 · 72 高是测试值 · R 回家保留照料   F5 重开   F1 脚点／碰撞线"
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
