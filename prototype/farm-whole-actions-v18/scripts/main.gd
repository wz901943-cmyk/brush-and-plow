extends Node2D
## V09 internal. Only explicit commands touch the dedicated manual save slot.
const Params = preload("res://scripts/test_config.gd")
const CompactHud = preload("res://scripts/compact_hud.gd")
const Txt = preload("res://scripts/texts.gd")
const Geo = preload("res://scripts/geometry.gd")
const Layout = preload("res://scripts/layout.gd")
const Actor = preload("res://scripts/actor.gd")
const World = preload("res://scripts/run_state.gd")
const Slot = preload("res://scripts/save_slot.gd")
const SelectedWaterAudio = preload("res://assets/audio/watering-04-trial-v01.wav")
const MAPS = {"courtyard":preload("res://regions/courtyard.tscn"),"farm":preload("res://regions/farm.tscn")}
const WATER_RANGE = Params.ACTION_RANGE
const POUR_START := 0.16
const FADE_SECONDS := 0.18
const PORTAL_GUARD_SECONDS := 0.25
const PORTAL_REARM_MARGIN := 15.0
const ACTIONS = {&"till":[0.18,0.38],&"plant":[0.20,0.38],&"water":[0.34,0.90],&"harvest":[0.15,0.32]}
var world: RefCounted
var slot: RefCounted
var disk_token := ""
var allow_invalid_replace := false
var player: CharacterBody2D
var region: Node2D
var camera: Camera2D
var water_sound: AudioStreamPlayer
var language := "zh"
var qa := false
var phase := "boot"
var target_region := ""
var fade_amount := 0.0
var portal_armed := false
var guard_elapsed := 0.0
var restore_frames := 0
var overview := false
var follow_zoom := 1.10
var show_collisions := false
var aim_screen := Vector2(-1000,-1000)
var left_press_active := false
var feedback_tile := -1
var action_age := -1.0
var tea_age := -1.0
var action_kind: StringName = &""
var action_index := -1
var action_feet := Vector2.ZERO
var action_committed := false
var action_audio := false
var hint := ""
var hint_key := ""
var hint_remaining := 0.0
var modal_kind := ""
var modal_expected_day := -1
var modal_return := ""
var modal: Control
var modal_box: VBoxContainer
var modal_feedback: Label
var modal_buttons: Dictionary = {}
var hotbar: Array[Button] = []
var compact_hud: Control
var hud: Label
var feedback: Label
var shade: ColorRect
var font: SystemFont
var last_action := ""
var counters := {"clicks":0,"till":0,"plant":0,"water":0,"harvest":0,"pickup":0,"audio":0,"sleep":0,"natural_days":0,"save":0,"load":0,"transitions":0,"reset":0,"table_repair":0,"tea":0,"corner_color":0}
var telemetry_elapsed := 0.0
var can_equipped: bool:
	get: return is_instance_valid(world) and world.can_picked and world.selected_action() == &"water"
var watering_age: float:
	get: return action_age if action_kind == &"water" else -1.0
var wet_tiles: Array:
	get: return world.bridge.wet_view(&"farm") if is_instance_valid(world) else []

func _ready() -> void:
	qa = "--qa" in OS.get_cmdline_user_args()
	if "--language=en" in OS.get_cmdline_user_args(): language = "en"
	get_window().title = "晴耕雨画 · "+Params.BUILD+(" | QA "+str(OS.get_process_id()) if qa else "")
	get_tree().auto_accept_quit = false
	_setup_input()
	player = Actor.new()
	add_child(player)
	camera = Camera2D.new()
	add_child(camera)
	water_sound = AudioStreamPlayer.new()
	water_sound.stream = SelectedWaterAudio
	water_sound.volume_db = -2.0
	water_sound.max_polyphony = 1
	add_child(water_sound)
	_setup_hud()
	slot = Slot.new(Params.SLOT_LABEL)
	var existing: Dictionary = slot.inspect()
	disk_token = existing.get("token","")
	_bind_world(World.new_game())
	_load_region("courtyard",true)
	phase = "idle"
	_set_hint("hint.start")
	if existing.reason != &"missing": _open_start(existing.ok)
	_write_launch_info()

func _setup_input() -> void:
	var bindings := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN]}
	for action in bindings:
		if not InputMap.has_action(action): InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)

func _bind_world(value: RefCounted) -> void:
	if is_instance_valid(world) and world.changed.is_connected(_model_changed): world.changed.disconnect(_model_changed)
	world = value
	world.changed.connect(_model_changed)
	_model_changed()

func _model_changed() -> void:
	player.can_equipped = can_equipped
	player.held_action = world.selected_action()
	if is_instance_valid(compact_hud): compact_hud.update_inventory(world.inventory.export_state())
	if is_instance_valid(region): region.queue_redraw()

func _load_region(id: String, use_saved: bool) -> void:
	_cancel_action()
	if is_instance_valid(region):
		player.reparent(self)
		region.free()
	region = MAPS[id].instantiate()
	add_child(region)
	region.setup(player,self)
	player.reparent(region.sorted)
	player.position = world.position if use_saved else region.arrival
	player.last_direction = _facing_vector(world.facing) if use_saved else region.arrival_facing
	player.velocity = Vector2.ZERO
	player.apply_facing(true)
	world.region_id = id
	_sync_position()
	portal_armed = false
	guard_elapsed = 0
	region.show_collisions = show_collisions
	_update_camera()
	_update_aim()

func _facing_vector(value: String) -> Vector2:
	return {"up":Vector2.UP,"down":Vector2.DOWN,"left":Vector2.LEFT,"right":Vector2.RIGHT}.get(value,Vector2.DOWN)

func _sync_position() -> void:
	world.position = player.position
	world.facing = player.direction_for(player.last_direction)

func _process(delta: float) -> void:
	var focused := _has_game_focus()
	var paused := not modal_kind.is_empty() or not focused or phase != "idle"
	player.movement_locked = paused or tea_age >= 0 or not player.whole_kind.is_empty()
	water_sound.stream_paused = paused
	if phase == "fade_out":
		fade_amount = minf(1,fade_amount+delta/FADE_SECONDS)
		if fade_amount >= 1:
			phase = "swapping"
			_swap_region.call_deferred()
	elif phase == "fade_in":
		fade_amount = maxf(0,fade_amount-delta/FADE_SECONDS)
		if fade_amount <= 0: phase = "idle"
	if not paused:
		_advance_action(minf(delta,0.25))
		_advance_tea(minf(delta,0.25))
		var days: int = world.advance_clock(minf(delta,0.25),false)
		if days > 0:
			counters.natural_days += days
			_set_hint("hint.day")
		guard_elapsed += delta
		if guard_elapsed >= PORTAL_GUARD_SECONDS and not region.portal_rect.grow(PORTAL_REARM_MARGIN).has_point(player.position): portal_armed = true
		if portal_armed and region.portal_rect.has_point(player.position): try_exit()
	if focused and DisplayServer.get_name() != "headless": aim_screen = get_viewport().get_mouse_position()
	if is_instance_valid(region) and is_instance_valid(region.feedback):
		var landing: Vector2=region.to_global(region.tile_center(feedback_tile)) if feedback_tile>=0 else Vector2.ZERO
		var timing := _action_timing(&"water")
		region.feedback.advance_frame(minf(delta,0.25),paused,phase,player,watering_age,feedback_tile,landing,_pour_start(),timing.x)
	_update_camera()
	_update_aim()
	if hint_remaining > 0 and not paused: hint_remaining -= delta
	shade.color.a = fade_amount
	_update_compact_hud()
	if qa:
		telemetry_elapsed += delta
		if telemetry_elapsed >= 0.10:
			telemetry_elapsed = 0
			_write_telemetry()

func _physics_process(_delta: float) -> void:
	if phase == "restoring":
		restore_frames -= 1
		if restore_frames <= 0: phase = "idle"
	if is_instance_valid(world): _sync_position()

func _has_game_focus() -> bool:
	return DisplayServer.get_name() == "headless" or get_window().has_focus()

func _clock_text() -> String:
	var minute := int(world.clock_seconds/Params.DAY_SECONDS*1440)
	return "%02d:%02d" % [floori(minute/60.0),minute%60]

func _update_camera() -> void:
	if not is_instance_valid(region): return
	var size := get_viewport_rect().size
	if overview:
		camera.position = Geo.project(region.bounds.get_center())
		camera.zoom = Vector2.ONE*minf((size.x-100)/(region.bounds.size.x+300),(size.y-240)/(region.bounds.size.y*0.85+180))
	else:
		camera.position = player.position+Vector2(0,-45)
		camera.zoom = Vector2.ONE*follow_zoom
	camera.force_update_scroll()

func _hud_slot_selected(index: int) -> void:
	_select_slot(index)
	# A rejected busy selection must not leave a button visually selected.
	compact_hud.update_inventory(world.inventory.export_state())

func _update_compact_hud() -> void:
	compact_hud.update_info(world.calendar_date(),_clock_text(),region.display_name,not modal_kind.is_empty())
	var key := ""
	var message := ""
	if tea_age >= 0:
		key = "Esc"
		message = Txt.t("hud.tea",{"seconds":maxi(0,ceili(Params.TEA_SECONDS-tea_age))},language)
	elif hint_remaining > 0 and not hint_key.is_empty() and Txt.has_compact_hint(hint_key):
		message = Txt.compact_hint(hint_key,language)
	elif hint_remaining > 0 and hint_key.is_empty() and not hint.is_empty():
		# Existing model failure reasons are already brief and remain authoritative.
		message = hint
	elif world.region_id == "courtyard":
		if world.corner_access(player.position).ok:
			key = "E"
			message = Txt.t("hud.table.use" if world.home_corner.repaired else "hud.table.repair",{},language)
		elif player.position.distance_to(Geo.project(Layout.SLEEP_POINT)) <= Params.SLEEP_RANGE:
			key = "E"
			message = Txt.t("hud.sleep",{},language)
	elif region.target_tile >= 0 and action_age < 0:
		var kind: StringName = &"harvest" if world.bridge.farm.is_mature(world.plot(region.target_tile)) else world.selected_action()
		var allowed: Dictionary = world.preview_action(region.target_tile,kind,player.position)
		if allowed.ok:
			key = Txt.t("hud.click",{},language)
			message = Txt.t("hud.action."+String(kind),{},language)
	var feet: Vector2 = get_viewport().get_canvas_transform()*player.position
	compact_hud.set_context(key,message,feet)

func _world_area(point: Vector2) -> bool:
	return modal_kind.is_empty() and Rect2(Vector2.ZERO,get_viewport_rect().size).has_point(point) and not compact_hud.blocks_world(point)

func action_range_for_tile(index: int) -> float:
	var kind: StringName=world.selected_action()
	# A mature crop is still explicitly harvested by left click, even with a hoe
	# selected. Its display range must follow the action the click will perform.
	if index>=0 and world.bridge.farm.is_mature(world.plot(index)):kind=&"harvest"
	return Params.range_for_action(kind)

func _update_aim() -> void:
	if not is_instance_valid(region): return
	# Both event.position and get_mouse_position already have viewport coordinates.
	region.target_tile = region.tile_at(get_viewport().get_canvas_transform().affine_inverse()*aim_screen) if _world_area(aim_screen) else -1

func _input(event: InputEvent) -> void:
	# Track viewport coordinates before Controls consume an event. A decorative
	# HUD must not leave an old target highlighted beneath a live button.
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		aim_screen = event.position
		_update_aim()
	# Observe releases even when a Control consumes them, so a UI click/drag
	# cannot leave the next world press locked or become a held-button action.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		left_press_active = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		aim_screen = event.position
		_update_aim()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if left_press_active: return
		left_press_active = true
		if event.double_click: return
		aim_screen = event.position
		_update_aim()
		if _world_area(aim_screen):
			var kind: StringName = world.selected_action()
			if region.target_tile >= 0 and world.bridge.farm.is_mature(world.plot(region.target_tile)):
				kind = &"harvest"
			_start_action(kind)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key == KEY_ESCAPE:
			if tea_age >= 0 and modal_kind.is_empty():
				_cancel_tea()
				_set_hint("hint.tea_cancelled")
				return
			if modal_kind.is_empty(): _open_menu("menu.pause")
			elif modal_kind.begins_with("confirm_"): _cancel_dialog()
			elif modal_kind != "start": _close_modal()
			return
		if modal_kind == "menu" and key == KEY_F6: _save(); return
		if modal_kind == "menu" and key == KEY_F7: _open_dialog("load"); return
		if not modal_kind.is_empty(): return
		match key:
			KEY_1,KEY_2,KEY_3,KEY_4: _select_slot(key-KEY_1)
			KEY_E: _interact()
			KEY_I: _open_menu("menu.inventory")
			KEY_F6: _save()
			KEY_F7: _open_dialog("load")
			KEY_F5: _open_dialog("new")
			KEY_R: request_reset()
			KEY_TAB: overview = not overview
			KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: follow_zoom = clampf(follow_zoom+0.1,0.65,1.8)
			KEY_MINUS,KEY_KP_SUBTRACT: follow_zoom = clampf(follow_zoom-0.1,0.65,1.8)
			KEY_F1: show_collisions = not show_collisions; region.show_collisions = show_collisions; player.debug_contact = show_collisions
			KEY_F12: _capture()
			KEY_F9:
				if qa: get_window().mode = Window.MODE_FULLSCREEN
			KEY_F10:
				if qa: get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN
			KEY_F11:
				if qa: get_window().mode = Window.MODE_WINDOWED

func _select_slot(index: int) -> void:
	if phase != "idle" or action_age >= 0 or tea_age >= 0: _set_hint("hint.busy"); return
	world.select_slot(index)

func _start_action(kind: StringName) -> void:
	counters.clicks += 1
	if phase != "idle" or action_age >= 0 or tea_age >= 0 or not modal_kind.is_empty(): _set_hint("hint.busy"); return
	_update_aim()
	if region.target_tile < 0: _set_hint("hint.invalid"); return
	if kind not in ACTIONS: _set_hint("hint.no_tool"); return
	var checked: Dictionary = world.preview_action(region.target_tile,kind,player.position)
	if not checked.ok:
		if checked.reason==&"too_far":_set_hint("hint.far")
		else:_set_hint(Txt.reason(checked.reason,language),{},true)
		return
	action_age = 0
	action_kind = kind
	action_index = region.target_tile
	action_feet = player.position
	action_committed = false
	action_audio = false
	feedback_tile = action_index
	player.pour_target = region.tile_center(action_index)
	if kind in [&"water",&"till"]:
		player.begin_whole(kind,region.to_global(region.tile_center(action_index)))

func _action_timing(kind: StringName) -> Vector2:
	var value: Vector2=player.timing_for(kind)
	return value if value.y>0 else Vector2(ACTIONS[kind][0],ACTIONS[kind][1])

func _pour_start() -> float:
	return float(player.whole_spec.stream_start_ms)/1000.0 if player.whole_kind=="water" else POUR_START

func _advance_action(delta: float) -> void:
	if action_age < 0: return
	action_age += delta
	player.pose_whole(action_age)
	player.pour_age = watering_age
	player.tool_age = action_age if action_kind == &"till" else -1
	if action_kind == &"water" and not action_audio and action_age >= _pour_start():
		action_audio = true
		water_sound.stop()
		water_sound.play()
		counters.audio += 1
	var timing := _action_timing(action_kind)
	if not action_committed and action_age >= timing.x:
		action_committed = true
		var result: Dictionary = world.commit_action(action_index,action_kind,action_feet)
		if result.ok:
			counters[String(action_kind)] += 1
			if action_kind==&"harvest" and is_instance_valid(region.feedback):
				region.feedback.start_harvest(action_index,region.to_global(region.tile_center(action_index)))
			_set_hint("hint."+String(action_kind))
		else: _set_hint(Txt.reason(result.reason,language),{},true)
	if action_age >= timing.y: _cancel_action()

func _cancel_action() -> void:
	_cancel_tea()
	action_age = -1
	action_kind = &""
	action_index = -1
	feedback_tile = -1
	if is_instance_valid(player):
		player.pour_age = -1; player.tool_age = -1; player.end_whole()
	if is_instance_valid(water_sound): water_sound.stop()
	if is_instance_valid(region) and is_instance_valid(region.feedback):region.feedback.clear_water()

func _interact() -> void:
	if phase != "idle" or action_age >= 0 or tea_age >= 0: _set_hint("hint.busy"); return
	if world.region_id == "courtyard":
		if world.corner_access(player.position).ok: _open_dialog("tea" if world.home_corner.repaired else "repair_table")
		elif player.position.distance_to(Geo.project(Layout.SLEEP_POINT)) <= Params.SLEEP_RANGE: _open_dialog("sleep")
		else: _set_hint("hint.far")
	else:
		_set_hint("hint.can_owned")

func _begin_tea() -> void:
	if not world.corner_access(player.position).ok or not world.home_corner.repaired:
		_set_hint("hint.far")
		return
	var seat := Geo.project(Layout.TABLE_SEAT)
	if not is_position_free(seat): _set_hint("hint.action_failed"); return
	player.position = seat
	player.last_direction = Vector2.DOWN
	player.stop_walk()
	player.velocity = Vector2.ZERO
	player.movement_locked = true
	_sync_position()
	tea_age = 0
	player.tea_age = 0

func _advance_tea(delta: float) -> void:
	if tea_age < 0: return
	tea_age += delta
	player.tea_age = tea_age
	if tea_age < Params.TEA_SECONDS: return
	var result: Dictionary = world.complete_table_use(player.position)
	_cancel_tea()
	if not result.ok: _set_hint("hint.action_failed"); return
	counters.tea += 1
	if result.advanced: counters.corner_color += 1
	_set_hint("hint.tea_first" if result.advanced else "hint.tea_repeat")

func _cancel_tea() -> void:
	tea_age = -1
	if is_instance_valid(player): player.tea_age = -1

func try_exit() -> bool:
	if phase != "idle" or not portal_armed or not region.portal_rect.has_point(player.position) or not modal_kind.is_empty(): return false
	_cancel_action()
	target_region = "farm" if region.region_id == "courtyard" else "courtyard"
	portal_armed = false
	phase = "fade_out"
	fade_amount = 0
	player.movement_locked = true
	player.stop_walk()
	return true

func _swap_region() -> void:
	if phase != "swapping": return
	_load_region(target_region,false)
	counters.transitions += 1
	phase = "fade_in"
	fade_amount = 1

func request_reset() -> void:
	if not modal_kind.is_empty(): return
	_cancel_action()
	phase = "resetting"
	player.movement_locked = true
	_reset_now.call_deferred()

func _reset_now() -> void:
	if phase != "resetting": return
	world.position = Geo.project(Layout.COURT_SPAWN)
	world.facing = "down"
	_load_region("courtyard",true)
	fade_amount = 0
	phase = "restoring"
	restore_frames = 2
	counters.reset += 1
	_set_hint("hint.reset")

func is_position_free(point: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = Actor.RADIUS
	query.shape = circle
	query.transform = Transform2D(0,point)
	query.collision_mask = 1
	return get_world_2d().direct_space_state.intersect_shape(query).is_empty()

func _save() -> void:
	if phase != "idle" or action_age >= 0 or tea_age >= 0: _set_hint("hint.busy"); return
	_sync_position()
	var result: Dictionary = slot.save_snapshot(world.capture(),disk_token,allow_invalid_replace)
	if result.ok:
		disk_token = result.token
		allow_invalid_replace = false
		counters.save += 1
		_set_hint("hint.saved")
	elif result.get("recoverable",false):
		disk_token = result.token
		_set_hint("hint.save_recoverable")
	else: _set_hint("hint.conflict" if result.reason == &"save_conflict" else "hint.save_error")

func _do_load() -> void:
	if phase != "idle" or action_age >= 0 or tea_age >= 0: _set_hint("hint.busy"); return
	var loaded: Dictionary = slot.load_snapshot()
	if not loaded.ok:
		_set_hint("hint.legacy_tool_space" if loaded.reason == &"legacy_tool_space" else ("hint.slot_missing" if loaded.reason == &"missing" else "hint.load_error"))
		return
	_cancel_action()
	_bind_world(loaded.world)
	disk_token = loaded.token
	allow_invalid_replace = loaded.get("source", "") == "backup"
	_load_region(world.region_id,true)
	phase = "restoring"
	restore_frames = 2
	counters.load += 1
	_set_hint("hint.recovered" if loaded.get("source", "") == "backup" else ("hint.loaded_table_position" if loaded.get("relocated_for_table",false) else ("hint.loaded_can_upgrade" if loaded.get("upgraded_can", false) else ("hint.loaded_corner_upgrade" if loaded.get("upgraded_corner",false) else "hint.loaded"))))

func _set_hint(id: String, values: Dictionary = {}, literal := false) -> void:
	hint_key = "" if literal else id
	hint = id if literal else Txt.t(id,values,language)
	hint_remaining = 4
	last_action = hint
	if is_instance_valid(modal_feedback): modal_feedback.text = hint

func _setup_hud() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC"])
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_font_override("font",font)
	layer.add_child(root)
	compact_hud = CompactHud.new()
	root.add_child(compact_hud)
	compact_hud.build(font,language)
	compact_hud.slot_selected.connect(_hud_slot_selected)
	compact_hud.inventory_requested.connect(_open_menu.bind("menu.inventory"))
	compact_hud.menu_requested.connect(_open_menu.bind("menu.pause"))
	hotbar = compact_hud.hotbar
	hud = compact_hud.clock_label
	feedback = compact_hud.prompt_label
	shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.12,0.15,0.12,0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	modal = Control.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal)
	var backing := ColorRect.new()
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backing.color = Color(0.08,0.11,0.09,0.72)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(backing)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(670,420)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("f1f0e4")
	panel_style.border_color = Color("697c70")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel",panel_style)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left","top","right","bottom"]: margin.add_theme_constant_override("margin_"+side,20)
	panel.add_child(margin)
	modal_box = VBoxContainer.new()
	modal_box.add_theme_constant_override("separation",8)
	margin.add_child(modal_box)
	modal.hide()

func _label(parent: Node, size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",Color("334a43"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _modal_begin(kind: String, title_id: String, body_id: String) -> void:
	modal_kind = kind
	modal_buttons.clear()
	# A button may be emitting pressed while its next dialog is built. Detach it
	# immediately for layout, then free after the signal returns.
	for child in modal_box.get_children():
		modal_box.remove_child(child)
		child.queue_free()
	var heading := _label(modal_box,24)
	heading.text = Txt.t(title_id,{},language)
	var body := _label(modal_box,18)
	body.text = Txt.t(body_id,{},language)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(620,55)
	modal_feedback = _label(modal_box,17)
	modal_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_feedback.custom_minimum_size = Vector2(620,24)
	modal.show()
	player.movement_locked = true
	player.stop_walk()

func _modal_button(id: String, text_id: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = Txt.t(text_id,{},language)
	button.custom_minimum_size.y = 38
	button.add_theme_font_size_override("font_size",18)
	button.pressed.connect(callback)
	modal_box.add_child(button)
	modal_buttons[id] = button

func _close_modal() -> void:
	modal_kind = ""
	modal.hide()
	modal_buttons.clear()
	player.movement_locked = phase != "idle" or tea_age >= 0
	get_viewport().gui_release_focus()

func _open_menu(title_id: String) -> void:
	if phase != "idle": return
	_modal_begin("menu",title_id,"menu.slot")
	for i in Params.INVENTORY_SLOTS:
		var item: Dictionary = world.inventory.get_slot(i)
		var line := _label(modal_box,18)
		line.text = str(i+1)+"  "+Txt.item(item.item_id,language)+" ×"+str(item.quantity)
	_modal_button("save","menu.save",_save)
	_modal_button("load","menu.load",_open_dialog.bind("load"))
	_modal_button("new","menu.new",_open_dialog.bind("new"))
	_modal_button("resume","menu.resume",_close_modal)
	_modal_button("quit","menu.quit",_open_dialog.bind("quit"))

func _open_dialog(kind: String) -> void:
	if kind != "quit" and (phase != "idle" or action_age >= 0 or tea_age >= 0): _set_hint("hint.busy"); return
	modal_expected_day = world.day
	modal_return = modal_kind
	var body_id := "dialog."+kind+".body"
	if kind == "load" and slot.inspect().reason == &"recovery_available": body_id = "dialog.recovery.body"
	_modal_begin("confirm_"+kind,"dialog."+kind+".title",body_id)
	_modal_button("confirm","dialog.confirm",_confirm)
	_modal_button("cancel","dialog.cancel",_cancel_dialog)

func _cancel_dialog() -> void:
	var previous := modal_return
	_close_modal()
	if previous == "start": _open_start(slot.inspect().ok)
	elif previous == "menu": _open_menu("menu.pause")

func _confirm() -> void:
	var kind := modal_kind
	var expected := modal_expected_day
	_close_modal()
	match kind:
		"confirm_repair_table":
			var repaired: Dictionary = world.repair_table(player.position)
			if repaired.ok:
				counters.table_repair += 1
				counters.corner_color += 1
				_set_hint("hint.table_repaired")
			else: _set_hint("hint.action_failed")
		"confirm_tea": _begin_tea()
		"confirm_sleep":
			var result: Dictionary = world.sleep_once(expected)
			if result.ok:
				_load_region("courtyard",true)
				phase = "restoring"
				restore_frames = 2
				counters.sleep += 1
				_set_hint("hint.sleep",{"day":world.day})
		"confirm_load": _do_load()
		"confirm_new":
			_cancel_action()
			_bind_world(World.new_game())
			_load_region("courtyard",true)
			allow_invalid_replace = true
			phase = "restoring"
			restore_frames = 2
			_set_hint("hint.start")
		"confirm_quit": get_tree().quit(0)

func _open_start(valid: bool) -> void:
	var recovery: bool = slot.inspect().reason == &"recovery_available"
	var tool_conflict: bool = slot.inspect().reason == &"legacy_tool_space"
	_modal_begin("start","dialog.tool_space.title" if tool_conflict else ("dialog.recovery.title" if recovery else "dialog.start.title"), "hint.legacy_tool_space" if tool_conflict else ("dialog.recovery.body" if recovery else ("dialog.start.body" if valid else "hint.load_error")))
	if valid: _modal_button("continue","dialog.recovery.continue" if recovery else "dialog.start.continue",_continue_start)
	_modal_button("new","dialog.start.new",_open_dialog.bind("new"))

func _continue_start() -> void:
	_close_modal()
	_do_load()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: left_press_active = false
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(world): _open_dialog("quit")

func _capture() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.local-data/evidence/v09-"+region.region_id+"-"+str(OS.get_process_id())+".png")

func _write_launch_info() -> void:
	var file := FileAccess.open("res://.local-data/evidence/game-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"build":Params.BUILD,"pid":OS.get_process_id(),"version":Engine.get_version_info(),"user_data":OS.get_user_data_dir(),"profile_root":OS.get_environment("BP_V09_PROFILE_ROOT"),"slot":ProjectSettings.globalize_path(slot.path),"title":get_window().title})); file.close()

func _screen(point: Vector2) -> Array:
	var value := get_viewport().get_final_transform()*(get_viewport().get_canvas_transform()*point)
	return [value.x,value.y]

func _write_telemetry() -> void:
	var buttons := {}
	for key in modal_buttons:
		var button: Button = modal_buttons[key]
		var point: Vector2 = get_viewport().get_final_transform()*button.get_global_rect().get_center()
		buttons[key] = [point.x,point.y]
	var tiles: Array = []
	for i in Layout.COLS*Layout.ROWS: tiles.append(_screen(Layout.tile_center(i)))
	var file := FileAccess.open("res://.local-data/evidence/qa-"+str(OS.get_process_id())+".json",FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"build":Params.BUILD,"pid":OS.get_process_id(),"phase":phase,"modal":modal_kind,"day":world.day,"clock":world.clock_seconds,"world":world.capture(),"region":region.region_id,"position":[player.position.x,player.position.y],"facing":player.facing,"walking":player.walking,"portal_armed":portal_armed,"target":region.target_tile,"action_age":action_age,"action_kind":action_kind,"tea_age":tea_age,"table_seat":_screen(Geo.project(Layout.TABLE_SEAT)),"table_approach":_screen(Geo.project(Layout.TABLE_APPROACH)),"hint":hint,"counters":counters,"buttons":buttons,"tiles":tiles,"can":_screen(Geo.project(Layout.CAN_POINT)),"sleep":_screen(Geo.project(Layout.SLEEP_POINT)),"exit":_screen(region.portal_rect.get_center()),"size":[get_window().size.x,get_window().size.y],"mode":get_window().mode,"focus":get_window().has_focus(),"zoom":camera.zoom.x,"overview":overview,"sound_playing":water_sound.playing,"sound_paused":water_sound.stream_paused,"sound_position":water_sound.get_playback_position(),"modal_title":modal_box.get_child(0).text if not modal_kind.is_empty() else ""}))
		file.close()
