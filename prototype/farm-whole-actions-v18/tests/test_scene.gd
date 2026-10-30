extends SceneTree
const Scene = preload("res://main.tscn")
const Params = preload("res://scripts/test_config.gd")
const Layout = preload("res://scripts/layout.gd")
const Geo = preload("res://scripts/geometry.gd")
const Slot = preload("res://scripts/save_slot.gd")
const Txt = preload("res://scripts/texts.gd")
const World = preload("res://scripts/run_state.gd")
var game: Node2D
var checks: Array = []
var held: Array = []

func _initialize() -> void: _run.call_deferred()
func check(id: String,passed: bool) -> void:
	checks.append({"id":id,"passed":passed})
	if not passed: print("FAILED ",id)
func frames(count: int) -> void:
	for i in count: await physics_frame
func key(code: int,pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
func tap(code: int) -> void:
	key(code,true)
	await frames(2)
	key(code,false)
	await frames(2)
func hold(keys: Array) -> void:
	for value in held:
		if value not in keys: key(value,false)
	for value in keys:
		if value not in held: key(value,true)
	held=keys.duplicate()
func mouse_at(window_point: Vector2,click := false) -> void:
	var event := InputEventMouseMotion.new()
	event.position=window_point
	event.global_position=window_point
	Input.parse_input_event(event)
	await frames(2)
	if click:
		var button := InputEventMouseButton.new()
		button.button_index=MOUSE_BUTTON_LEFT
		button.position=window_point
		button.global_position=window_point
		button.pressed=true
		Input.parse_input_event(button)
		await frames(1)
		button=button.duplicate()
		button.pressed=false
		Input.parse_input_event(button)
		await frames(1)
func world_mouse(point: Vector2,click := false) -> void:
	var window_point: Vector2=root.get_final_transform()*(root.get_canvas_transform()*point)
	await mouse_at(window_point,click)
func button(id: String) -> void:
	await frames(3)
	if not game.modal_buttons.has(id): check("button_exists_"+id,false); return
	var control: Button=game.modal_buttons[id]
	await mouse_at(root.get_final_transform()*control.get_global_rect().get_center(),true)
	await frames(4)
func walk(point: Vector2,limit := 600) -> bool:
	for i in limit:
		var diff: Vector2=point-game.player.position
		if diff.length() < 4: hold([]); await frames(2); return true
		var keys: Array=[]
		if absf(diff.x)>2: keys.append(KEY_D if diff.x>0 else KEY_A)
		if absf(diff.y)>2: keys.append(KEY_S if diff.y>0 else KEY_W)
		hold(keys)
		await frames(1)
	hold([])
	return false
func to_farm() -> bool:
	for point in Layout.COURT_PATH:
		if not await walk(Geo.project(point)): return false
	return await cross("farm",Geo.project(Layout.COURT_EXIT))
func to_home() -> bool:
	if not await walk(Geo.project(Layout.FARM_ARRIVAL)): return false
	return await cross("courtyard",Geo.project(Layout.FARM_EXIT))
func cross(target: String,point: Vector2) -> bool:
	for i in 240:
		if game.region.region_id==target: break
		var diff: Vector2=point-game.player.position
		var keys: Array=[]
		if absf(diff.x)>4: keys.append(KEY_D if diff.x>0 else KEY_A)
		if absf(diff.y)>4: keys.append(KEY_S if diff.y>0 else KEY_W)
		hold(keys)
		await frames(1)
	for i in 90:
		if game.phase=="idle": break
		await frames(1)
	var arrival: Vector2=game.player.position
	await frames(12)
	check("held_move_after_portal_"+str(checks.size()),game.player.position.distance_to(arrival)>10)
	hold([])
	await frames(2)
	return game.region.region_id==target and game.phase=="idle" and game.is_position_free(game.player.position)

func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("scene_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/"))
	if not checks[0].passed: _finish(); return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	check("initial_home_ready",game.phase=="idle" and game.region.region_id=="courtyard" and game.is_position_free(game.player.position))
	check("no_implicit_initial_save",not FileAccess.file_exists(game.slot.path))
	check("initial_family_plot",game.world.plot(0).seed_id==Params.SEED and not game.world.plot(1).tilled)
	check("real_key_path_home_to_farm",await to_farm())
	check("exit_does_not_bounce",game.counters.transitions==1)
	check("can_approach",await walk(Geo.project(Layout.CAN_POINT)))
	await tap(KEY_E)
	await tap(KEY_2)
	check("starting_can_selects_without_pickup",game.world.can_picked and game.can_equipped and game.counters.pickup==0)
	await tap(KEY_E)
	check("farm_E_does_not_grant_tool",game.world.total(Params.CAN)==1 and game.counters.pickup==0)
	await world_mouse(Layout.tile_center(1),true)
	check("far_attempt_no_audio_or_plant",game.action_age<0 and game.counters.audio==0 and not game.world.plot(1).tilled)
	check("walk_to_patch",await walk(Layout.tile_center(1)+Vector2(0,65)))
	await tap(KEY_1)
	await world_mouse(Layout.tile_center(1))
	check("pointer_highlight_exact_cell",game.region.target_tile==1)
	await world_mouse(Layout.tile_center(1),true)
	check("till_not_committed_before_cue",not game.world.plot(1).tilled and game.action_kind==&"till")
	await frames(30)
	check("mouse_tills_at_cue",game.world.plot(1).tilled and game.counters.till==1)
	await tap(KEY_3)
	await world_mouse(Layout.tile_center(1),true)
	await world_mouse(Layout.tile_center(1),true)
	await frames(30)
	check("repeated_click_one_seed_one_plot",game.world.total(Params.SEED)==7 and game.world.plot(1).seed_id==Params.SEED and game.counters.plant==1)
	await world_mouse(Layout.tile_center(1),true)
	await frames(30)
	check("replant_attempt_no_extra_consumption",game.world.total(Params.SEED)==7)
	await tap(KEY_2)
	await world_mouse(Layout.tile_center(1),true)
	check("water_dry_before_landing",not game.world.plot(1).watered)
	await frames(12)
	check("water_audio_precedes_landing",game.counters.audio==1 and not game.world.plot(1).watered)
	await frames(12)
	check("water_cue_one_target",game.world.plot(1).watered and not game.world.plot(0).watered and game.counters.water==1)
	await frames(40)
	check("water_finishes_without_residual_audio",game.action_age<0 and not game.water_sound.playing)
	await world_mouse(Layout.tile_center(1),true)
	await frames(60)
	check("duplicate_water_no_sound",game.counters.audio==1 and game.counters.water==1)
	await world_mouse(Layout.tile_center(5)+Vector2(500,0),true)
	check("invalid_target_clear_no_audio",game.region.target_tile==-1 and game.counters.audio==1)
	await tap(KEY_I)
	var clock: float=game.world.clock_seconds
	var feet: Vector2=game.player.position
	hold([KEY_S])
	await frames(60)
	hold([])
	check("inventory_pauses_clock_and_movement",game.modal_kind=="menu" and game.world.clock_seconds==clock and game.player.position.distance_to(feet)<0.1)
	await button("resume")
	check("resume_button_normal_input",game.modal_kind.is_empty())
	# Resize, overview, zoom use real viewport events, not direct action methods.
	root.size=Vector2i(1600,980)
	await frames(5)
	await world_mouse(Layout.tile_center(1))
	check("resize_hover",game.region.target_tile==1)
	await tap(KEY_TAB)
	await world_mouse(Layout.tile_center(5))
	check("overview_hover",game.overview and game.region.target_tile==5)
	await tap(KEY_TAB)
	await tap(KEY_MINUS)
	await world_mouse(Layout.tile_center(2))
	check("zoom_hover",game.region.target_tile==2)
	await tap(KEY_F6)
	var saved: Dictionary=game.slot.inspect()
	check("F6_saves_complete_snapshot",saved.ok and saved.world.plot(1).watered and saved.world.total(Params.SEED)==7 and saved.world.can_picked and saved.world.region_id=="farm")
	if not saved.ok:
		print("SAVE_DIAGNOSTIC ",saved," ",game.hint)
		_finish()
		return
	check("real_key_return_home",await to_home())
	check("walk_to_rest_entry",await walk(Geo.project(Layout.COURT_SPAWN)))
	await tap(KEY_E)
	check("E_home_opens_sleep_confirmation",game.modal_kind=="confirm_sleep")
	await button("cancel")
	check("cancel_sleep_no_day_change",game.world.day==1 and game.counters.sleep==0)
	await tap(KEY_E)
	await button("confirm")
	await frames(10)
	check("sleep_once_day_and_growth",game.world.day==2 and game.world.plot(1).growth==1 and not game.world.plot(1).watered and game.counters.sleep==1)
	check("sleep_does_not_auto_save",game.slot.inspect().token==saved.token)
	check("home_to_farm_after_sleep",await to_farm())
	check("mature_crop_approach",await walk(Layout.tile_center(1)+Vector2(0,65)))
	await world_mouse(Layout.tile_center(1),true)
	await frames(65)
	check("mature_click_harvests_without_watering",game.world.total(Params.PRODUCE)==1 and game.world.plot(1).seed_id==&"" and game.counters.audio==1)
	await world_mouse(Layout.tile_center(1))
	await tap(KEY_F)
	await frames(25)
	check("removed_F_key_does_not_repeat_harvest",game.world.total(Params.PRODUCE)==1 and game.world.plot(1).seed_id==&"" and game.counters.harvest==1)
	await tap(KEY_F)
	await frames(25)
	check("removed_F_key_still_no_effect",game.world.total(Params.PRODUCE)==1 and game.counters.harvest==1)
	await tap(KEY_F7)
	await button("confirm")
	await frames(8)
	check("load_restores_joint_day_crop_bag_location",game.world.day==1 and game.world.plot(1).watered and game.world.plot(1).growth==0 and game.world.total(Params.PRODUCE)==0 and game.world.total(Params.SEED)==7 and game.world.position.distance_to(saved.world.position)<0.1)
	await tap(KEY_F7)
	await button("confirm")
	await frames(8)
	check("repeated_load_no_extra_supplies",game.world.total(Params.SEED)==7 and game.world.total(Params.CAN)==1 and game.counters.load==2)
	await tap(KEY_1)
	await world_mouse(Layout.tile_center(4),true)
	await tap(KEY_R)
	await frames(30)
	check("R_cancels_pre_cue_and_keeps_progress",game.region.region_id=="courtyard" and not game.world.plot(4).tilled and game.world.plot(1).watered and game.world.total(Params.SEED)==7)
	check("reset_does_not_auto_save",game.slot.inspect().token==saved.token)
	# Bad disk content must not replace current live world.
	var valid_text: String=FileAccess.get_file_as_string(game.slot.path)
	var file := FileAccess.open(game.slot.path,FileAccess.WRITE)
	file.store_string("{broken"); file.close()
	await tap(KEY_F7)
	await button("confirm")
	check("bad_file_load_keeps_live_state",game.world.day==1 and game.region.region_id=="courtyard" and game.world.plot(1).watered and game.counters.load==2)
	file=FileAccess.open(game.slot.path,FileAccess.WRITE)
	file.store_string(valid_text); file.close()
	var origin: Vector2=game.player.position
	hold([KEY_W])
	await frames(90)
	hold([])
	check("house_collision_blocks_real_key_input",game.player.position.distance_to(origin)<90 and game.is_position_free(game.player.position))
	await tap(KEY_R)
	await frames(6)
	# Focused boundary fixtures use valid whole snapshots; terminal commands still
	# travel through normal mouse/keyboard routing, not direct farm action calls.
	var boundary: Dictionary=saved.world.capture()
	boundary.day=2
	boundary.plots[0].growth=1
	boundary.inventory.slots[3]={"item_id":String(Params.PRODUCE),"quantity":Params.PRODUCE_STACK}
	var decoded: Dictionary=World.from_snapshot(boundary)
	check("full_bag_fixture_valid",decoded.ok)
	game._bind_world(decoded.world)
	game._load_region("farm",true)
	await frames(6)
	await world_mouse(Layout.tile_center(0),true)
	await frames(30)
	check("full_bag_click_keeps_mature_plant_and_no_sound",game.world.plot(0).seed_id==Params.SEED and game.world.total(Params.PRODUCE)==Params.PRODUCE_STACK and game.counters.harvest==1 and game.action_age<0 and game.counters.audio==1)
	boundary=saved.world.capture()
	decoded=World.from_snapshot(boundary)
	game._bind_world(decoded.world)
	game._load_region("farm",true)
	await frames(5)
	await world_mouse(Layout.tile_center(0),true)
	var disk_before: String=game.slot.inspect().token
	await tap(KEY_F6)
	await tap(KEY_F7)
	check("in_flight_action_blocks_save_and_load",game.modal_kind.is_empty() and game.slot.inspect().token==disk_before and game.counters.load==2)
	await tap(KEY_R)
	await frames(60)
	check("reset_before_landing_cancels_target",not game.world.plot(0).watered and game.world.plot(1).watered and not game.water_sound.playing)
	await tap(KEY_I)
	await button("load")
	check("menu_button_builds_confirmation",game.modal_kind=="confirm_load")
	await button("cancel")
	check("cancel_load_returns_to_menu",game.modal_kind=="menu")
	await button("resume")
	game._open_start(true)
	await button("new")
	await button("cancel")
	check("cancel_new_keeps_start_pause",game.modal_kind=="start")
	await button("continue")
	await frames(8)
	check("start_continue_loads_valid_saved_world",game.modal_kind.is_empty() and game.world.region_id=="farm" and game.world.total(Params.SEED)==7)
	check("font_zh_and_english_smoke",game.font.has_char("晴".unicode_at(0)) and game.font.get_string_size(Txt.t("hud.keys",{},"en"),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<1280)
	check("HUD_no_unresolved_parameters",not game.hud.text.contains("{clock}") and not game.feedback.text.contains("{n}"))
	_finish()

func _finish() -> void:
	hold([])
	var failures := 0
	for row in checks:
		if not row.passed: failures+=1
	var report := {"result":"PASS" if failures==0 else "FAIL","count":checks.size(),"failures":failures,"checks":checks,"engine":Engine.get_version_info().string,"build":Params.BUILD,"method":"Input.parse_input_event + physical keyboard routes; headless is not native Windows input"}
	var file := FileAccess.open("res://.local-data/evidence/scene-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(report,"\t")); file.close()
	print("V09_SCENE=",JSON.stringify(report))
	if is_instance_valid(game): game.free()
	quit(0 if failures==0 else 1)
