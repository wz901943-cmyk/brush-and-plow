extends "res://tests/test_scene.gd"
## Routed input, isolated snapshots, synthetic canvas offsets for HUD boundaries.
const HudWorld = preload("res://scripts/run_state.gd")

func _initialize() -> void: _run_hud.call_deferred()

func fixture(mature := false) -> void:
	game._cancel_action()
	var w: RefCounted=HudWorld.new_game()
	var s: Dictionary=w.capture()
	s.region="farm"
	var p: Vector2=Layout.tile_center(0)-Vector2(0,60)
	s.position=[p.x,p.y]
	s.inventory.selected=1
	if mature: s.day=2;s.plots[0].growth=1
	var decoded: Dictionary=HudWorld.from_snapshot(s)
	check("fixture_valid_"+str(checks.size()),decoded.ok)
	game._bind_world(decoded.world);game._load_region("farm",true)
	await frames(5)

func click_viewport(point: Vector2, tile := -1) -> void:
	if tile>=0:
		# A focused rendering fixture places the real tile beneath a UI boundary.
		# Input still goes through Viewport/Controls/_unhandled_input, not actions.
		var transform: Transform2D=root.get_canvas_transform()
		transform.origin+=point-transform*Layout.tile_center(tile)
		root.set_canvas_transform(transform)
	var window: Vector2=root.get_final_transform()*point
	var move := InputEventMouseMotion.new();move.position=window;move.global_position=window
	Input.parse_input_event(move);Input.flush_buffered_events()
	var down := InputEventMouseButton.new();down.position=window;down.global_position=window;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
	Input.parse_input_event(down);Input.flush_buffered_events()
	var up := down.duplicate();up.pressed=false
	Input.parse_input_event(up);Input.flush_buffered_events()
	await frames(65)

func _run_hud() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("hud_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/"))
	game=Scene.instantiate();root.add_child(game);await frames(10)
	if OS.get_environment("BP_HUD_SELECTION_ONLY")=="1":
		await _selection_caption_regression()
		_finish_hud()
		return
	check("compact_calendar_confirmed_xiazhi_start",game.compact_hud.term_label.text==Txt.t("calendar.term.summer_solstice",{},game.language) and game.world.calendar_date().year==1 and game.world.calendar_date().term_day==1 and not game.world.capture().has("solar_term"))
	check("hud_readonly_inventory_view",game.hotbar.size()==Params.INVENTORY_SLOTS and game.world.total(Params.CAN)==1)
	var snapshot: String=JSON.stringify(game.world.capture())
	game.compact_hud.update_inventory(game.world.inventory.export_state())
	game.compact_hud.update_info(game.world.calendar_date(),"08:00",game.region.display_name,false)
	check("hud_refresh_does_not_mutate_world",JSON.stringify(game.world.capture())==snapshot)
	check("no_fullscreen_hud_mouse_panel",game.compact_hud.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	for i in game.hotbar.size():
		var center: Vector2=game.hotbar[i].get_global_rect().get_center()
		await click_viewport(center)
		check("mouse_slot_select_"+str(i),game.world.inventory.get_selection().slot_index==i and game.hotbar[i].button_pressed)
		await tap(KEY_1)
		check("keyboard_after_mouse_slot_"+str(i),game.world.inventory.get_selection().slot_index==0 and game.hotbar[0].button_pressed)
	await click_viewport(game.compact_hud.inventory_button.get_global_rect().get_center())
	check("inventory_button_opens_pause",game.modal_kind=="menu")
	var clock: float=game.world.clock_seconds
	await frames(30)
	check("inventory_hides_shortcuts_and_freezes_time",not game.compact_hud.visible and game.world.clock_seconds==clock)
	await button("resume")
	await tap(KEY_2)
	check("inventory_close_restores_shortcuts",game.compact_hud.visible and game.can_equipped)
	await click_viewport(game.compact_hud.menu_button.get_global_rect().get_center())
	check("compact_menu_button_opens_existing_menu",game.modal_kind=="menu")
	await button("resume")
	await fixture()
	for dimensions in [Vector2i(1280,800),Vector2i(960,600),Vector2i(1600,1000),Vector2i(2560,1494),Vector2i(2560,1600)]:
		root.size=dimensions;await frames(5)
		var view: Vector2=game.get_viewport_rect().size
		check("control_bounds_"+str(dimensions),game.compact_hud.card.get_global_rect().end.x<=view.x and game.compact_hud.inventory_button.get_global_rect().end.x<=view.x and game.compact_hud.tool_panel.get_global_rect().end.y<=view.y)
		check("transparent_edges_allow_world_"+str(dimensions),game._world_area(Vector2(12,12)) and game._world_area(Vector2(12,view.y-12)))
		await fixture()
		var before: int=game.counters.water
		await click_viewport(Vector2(20,20),0)
		check("top_blank_real_click_waters_"+str(dimensions),game.world.plot(0).watered and game.counters.water==before+1)
		await fixture()
		before=game.counters.water
		await click_viewport(Vector2(20,view.y-20),0)
		check("bottom_blank_real_click_waters_"+str(dimensions),game.world.plot(0).watered and game.counters.water==before+1)
		await fixture()
		before=game.counters.water
		var chosen: Button=game.hotbar[1]
		await click_viewport(chosen.get_global_rect().get_center(),0)
		check("tool_click_never_waters_under_ui_"+str(dimensions),not game.world.plot(0).watered and game.counters.water==before and game.region.target_tile==-1)
		await fixture()
		before=game.counters.water
		var card: Rect2=game.compact_hud.card.get_global_rect()
		await click_viewport(card.position+Vector2(12,12),0)
		check("noninteractive_card_is_not_dead_zone_"+str(dimensions),game.world.plot(0).watered and game.counters.water==before+1)
	root.size=Vector2i(1280,800);await frames(5)
	await fixture(true)
	var harvested: int=game.counters.harvest
	await world_mouse(Layout.tile_center(0),true);await frames(40)
	check("normal_camera_harvest_after_hud_clicks",game.world.total(Params.PRODUCE)==1 and game.counters.harvest==harvested+1)
	await world_mouse(Layout.tile_center(0),true);await frames(40)
	check("repeat_harvest_no_duplicate",game.world.total(Params.PRODUCE)==1 and game.counters.harvest==harvested+1)
	await fixture()
	await world_mouse(Layout.tile_center(0),true)
	var selected: int=game.world.inventory.get_selection().slot_index
	await click_viewport(game.hotbar[0].get_global_rect().get_center())
	check("busy_mouse_selection_no_visual_drift",game.world.inventory.get_selection().slot_index==selected and game.hotbar[selected].button_pressed and not game.hotbar[0].button_pressed)
	await frames(65)
	await tap(KEY_I);await button("resume")
	await tap(KEY_3)
	check("pause_close_tool_input_recovers",game.world.inventory.get_selection().slot_index==2)
	check("english_small_text_fits",game.compact_hud.day_label.get_minimum_size().x<95 and game.compact_hud.area_label.get_minimum_size().x<135)
	await fixture()
	await world_mouse(Layout.tile_center(0)+Vector2(300,0),true)
	check("invalid_click_has_visible_local_feedback",game.compact_hud.prompt.visible and game.compact_hud.prompt_label.text==Txt.compact_hint("hint.invalid",game.language))
	await tap(KEY_4)
	await world_mouse(Layout.tile_center(0),true)
	check("empty_tool_has_visible_local_feedback",game.compact_hud.prompt.visible and game.compact_hud.prompt_label.text==Txt.compact_hint("hint.no_tool",game.language))
	await tap(KEY_R);await frames(12)
	check("walk_beyond_table_and_sleep_for_hint",await walk(Geo.project(Vector2(350,560))))
	await tap(KEY_E)
	check("far_interaction_has_visible_local_feedback",game.compact_hud.prompt.visible and game.compact_hud.prompt_label.text==Txt.compact_hint("hint.far",game.language))
	await _selection_caption_regression()
	_finish_hud()

func _selection_caption_regression() -> void:
	var state: Dictionary=HudWorld.new_game().capture()
	state.inventory.selected=-1
	state.inventory.slots[3]={"item_id":String(Params.PRODUCE),"quantity":2}
	var decoded: Dictionary=HudWorld.from_snapshot(state)
	check("none_selected_snapshot_is_legal",decoded.ok)
	if not decoded.ok:return
	game._cancel_action();game._bind_world(decoded.world)
	await frames(2)
	check("none_selected_has_no_tool_action",game.world.inventory.get_selection().slot_index==-1 and game.world.selected_action()==&"")
	check("none_selected_caption_hidden_and_empty",not game.compact_hud.caption.visible and game.compact_hud.caption_label.text.is_empty())
	var any_pressed := false
	for b in game.hotbar:any_pressed=any_pressed or b.button_pressed
	check("none_selected_has_no_pressed_slot",not any_pressed)
	root.size=Vector2i(960,600);await frames(3)
	game.compact_hud.update_inventory(game.world.inventory.export_state())
	check("none_selected_stays_hidden_after_resize_refresh",not game.compact_hud.caption.visible and game.compact_hud.caption_label.text.is_empty())
	await tap(KEY_4)
	check("reselect_last_slot_shows_correct_caption",game.compact_hud.caption.visible and game.compact_hud.caption_label.text==Txt.item(Params.PRODUCE,game.language) and game.hotbar[3].button_pressed)
	await tap(KEY_2)
	check("reselect_can_shows_correct_caption",game.can_equipped and game.compact_hud.caption.visible and game.compact_hud.caption_label.text==Txt.item(Params.CAN,game.language))
	decoded=HudWorld.from_snapshot(state)
	game._bind_world(decoded.world);await frames(2)
	check("clearing_selection_hides_prior_caption",not game.compact_hud.caption.visible and game.compact_hud.caption_label.text.is_empty())
	await click_viewport(game.hotbar[3].get_global_rect().get_center())
	check("mouse_reselect_restores_correct_caption",game.compact_hud.caption.visible and game.compact_hud.caption_label.text==Txt.item(Params.PRODUCE,game.language) and game.hotbar[3].button_pressed)
	check("selection_caption_preserves_inventory",game.world.total(Params.PRODUCE)==2 and game.world.total(Params.CAN)==1 and game.world.total(Params.SEED)==Params.INITIAL_SEEDS)

func _finish_hud() -> void:
	hold([])
	var failures := 0
	for c in checks:
		if not c.passed:failures+=1
	var report := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,"language":game.language,"method":"Godot Input.parse_input_event; same-frame canvas-offset boundary fixtures plus normal-camera checks; NOT native Windows or OS fullscreen validation"}
	if OS.get_environment("BP_HUD_SELECTION_ONLY")=="1":
		report.scope="selection-caption-only"
		report.method="Legal selected=-1 snapshot with last-slot produce, routed key/mouse reselection and resize; NOT native Windows validation"
	var f := FileAccess.open("res://.local-data/evidence/hud-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(report,"\t"));f.close()
	print("HUD_TEST=",JSON.stringify(report));game.free();quit(0 if failures==0 else 1)
