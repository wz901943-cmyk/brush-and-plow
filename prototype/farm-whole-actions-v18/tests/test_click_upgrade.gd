extends "res://tests/test_scene.gd"
## Focused V09-05 regression. Fixtures prepare state, actions use the input route.

func fixture(selected: int = 1, full := false, far := false) -> Dictionary:
	var data: Dictionary = World.new_game().capture()
	data.day = 2
	data.region = "farm"
	var feet: Vector2 = Geo.project(Layout.FARM_ARRIVAL) if far else Layout.tile_center(1)+Vector2(0,65)
	data.position = [feet.x,feet.y]
	data.inventory.selected = selected
	data.plots = []
	for index in [0,1,2,4]:
		data.plots.append({"cell":[index%Layout.COLS,floori(float(index)/Layout.COLS)],"tilled":true,"seed_id":String(Params.SEED),"watered":false,"growth":1})
	if full: data.inventory.slots[3] = {"item_id":String(Params.PRODUCE),"quantity":Params.PRODUCE_STACK}
	return data

func bind(data: Dictionary) -> void:
	var decoded: Dictionary = World.from_snapshot(data)
	assert(decoded.ok)
	game._cancel_action()
	game._bind_world(decoded.world)
	game._load_region(data.region,true)
	await frames(5)

func mouse_button(point: Vector2, pressed: bool, double := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.global_position = point
	event.pressed = pressed
	event.double_click = double
	Input.parse_input_event(event)
	await frames(2)

func screen_of(point: Vector2) -> Vector2:
	return root.get_final_transform()*(root.get_canvas_transform()*point)

func same(a: Variant,b: Variant) -> bool:
	return JSON.stringify(Slot._canonical(a),"",true,true)==JSON.stringify(Slot._canonical(b),"",true,true)

func write_old(store: RefCounted, snapshot: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Slot.ROOT))
	var legacy := snapshot.duplicate(true)
	legacy.erase("home_corner")
	var body := JSON.stringify(legacy,"",true,true)
	var text := JSON.stringify({"version":1,"commit":"0123456789abcdef0123456789abcdef","checksum":body.sha256_text(),"payload":body},"",true,true)
	var file := FileAccess.open(store.path,FileAccess.WRITE)
	file.store_string(text)
	file.close()
	return text

func legacy_data() -> Dictionary:
	var data := fixture(2)
	data.can_picked = false
	data.inventory.slots[1] = {"item_id":"","quantity":0}
	data.inventory.slots[2].quantity = 7
	data.inventory.slots[3] = {"item_id":String(Params.PRODUCE),"quantity":2}
	data.plots[1].watered = true
	data.facing = "left"
	return data

func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("click_tests_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/"))
	if not checks[0].passed: _finish(); return
	var fresh: RefCounted = World.new_game()
	check("new_can_occupies_original_reserved_slot",fresh.can_picked and fresh.total(Params.CAN)==1 and fresh.inventory.get_slot(1).item_id==Params.CAN and fresh.inventory.get_slot(3).quantity==0)
	check("produce_capacity_and_test_parameters_unchanged",Params.INVENTORY_SLOTS==4 and Params.PRODUCE_STACK==6 and Params.INITIAL_SEEDS==8 and Params.ACTION_RANGE==98.0 and Params.DAY_SECONDS==1200.0)
	var old := legacy_data()
	var untouched := old.duplicate(true)
	var upgraded: Dictionary = World.from_snapshot(old)
	var expected := old.duplicate(true)
	expected.can_picked = true
	expected.inventory.slots[1] = {"item_id":String(Params.CAN),"quantity":1}
	check("legacy_unowned_upgrades_exactly_one_can",upgraded.ok and upgraded.upgraded_can and same(upgraded.world.capture(),expected))
	check("legacy_upgrade_preserves_input",same(old,untouched))
	old.inventory.slots[2].quantity = 1
	old.plots[0].growth = 0
	check("upgraded_world_detached_from_legacy_input",upgraded.world.total(Params.SEED)==7 and upgraded.world.plot(0).growth==1)
	old = untouched.duplicate(true)
	var owned: Dictionary = World.from_snapshot(expected)
	check("owned_old_snapshot_is_not_granted_again",owned.ok and not owned.upgraded_can and same(owned.world.capture(),expected))
	for i in 3:
		owned = World.from_snapshot(owned.world.capture())
	check("repeated_decode_never_duplicates_can",owned.ok and owned.world.total(Params.CAN)==1 and same(owned.world.capture(),expected))
	var impossible := old.duplicate(true)
	impossible.inventory.slots[1] = {"item_id":String(Params.PRODUCE),"quantity":Params.PRODUCE_STACK}
	impossible.inventory.slots[3].quantity = Params.PRODUCE_STACK
	var frozen := impossible.duplicate(true)
	check("full_legacy_without_tool_space_rejected_atomically",World.from_snapshot(impossible).reason==&"legacy_tool_space" and same(impossible,frozen))
	var invalid := expected.duplicate(true)
	invalid.can_picked = false
	check("contradictory_legacy_flag_rejected_before_upgrade",World.from_snapshot(invalid).reason==&"invalid_snapshot")
	invalid = expected.duplicate(true)
	invalid.inventory.slots[3] = {"item_id":String(Params.CAN),"quantity":1}
	check("duplicate_legacy_can_rejected",World.from_snapshot(invalid).reason==&"invalid_snapshot")
	var store: RefCounted = Slot.new("legacy_click_test")
	var bytes := write_old(store,old)
	var loaded: Dictionary = store.load_snapshot()
	check("real_v1_file_loads_and_migrates_in_memory",loaded.ok and loaded.upgraded_can and same(loaded.world.capture(),expected))
	check("inspect_load_do_not_rewrite_legacy_file",store.inspect().ok and FileAccess.get_file_as_string(store.path)==bytes)
	check("explicit_save_canonicalizes_legacy_tool_once",store.save_snapshot(loaded.world.capture(),loaded.token).ok and not store.inspect().upgraded_can and store.inspect().world.total(Params.CAN)==1)
	var corrupt := FileAccess.open(store.path,FileAccess.WRITE)
	corrupt.store_string("{broken"); corrupt.close()
	var recovery: Dictionary = store.inspect()
	check("valid_legacy_backup_recovers_with_one_tool",recovery.ok and recovery.source=="backup" and recovery.upgraded_can and same(recovery.world.capture(),expected))
	var blocked: RefCounted = Slot.new("legacy_full_test")
	var full_bytes := write_old(blocked,impossible)
	check("legacy_space_conflict_file_reason_and_bytes",blocked.inspect().reason==&"legacy_tool_space" and FileAccess.get_file_as_string(blocked.path)==full_bytes)
	game = Scene.instantiate()
	root.add_child(game)
	await frames(10)
	check("new_scene_tool_visible_and_no_pickup",game.hotbar[1].is_visible_in_tree() and game.hotbar[1].item_id==String(Params.CAN) and game.hotbar[1].tooltip_text==Txt.item(Params.CAN,game.language) and game.world.total(Params.CAN)==1 and game.counters.pickup==0)
	await tap(KEY_2)
	check("new_game_key2_equips_without_farm_visit",game.can_equipped)
	# Four held-slot cases: mature click is a single explicit harvest intent.
	for selection in [0,1,2,3]:
		await bind(fixture(selection))
		var before: Dictionary = game.counters.duplicate()
		await world_mouse(Layout.tile_center(1),true)
		check("mature_click_priority_slot_"+str(selection),game.action_kind==&"harvest" and game.counters.water==before.water and game.counters.plant==before.plant)
		await frames(30)
		check("one_yield_no_water_or_seed_loss_slot_"+str(selection),game.world.total(Params.PRODUCE)==1 and game.world.plot(1).seed_id==&"" and game.world.total(Params.SEED)==8 and game.counters.audio==0 and game.counters.harvest==before.harvest+1)
	await bind(fixture(2))
	var count: int = game.counters.harvest
	var pos := screen_of(Layout.tile_center(1))
	await mouse_button(pos,true)
	await frames(40)
	await world_mouse(Layout.tile_center(0))
	await frames(40)
	await mouse_button(screen_of(Layout.tile_center(0)),true)
	await frames(30)
	check("held_press_and_repeat_down_do_not_repeat",game.counters.harvest==count+1 and game.world.plot(0).seed_id==Params.SEED)
	await mouse_button(pos,false)
	await mouse_button(pos,true,true)
	await mouse_button(pos,false)
	await frames(30)
	check("late_double_click_does_not_replant_harvested_cell",game.world.plot(1).seed_id==&"" and game.world.total(Params.SEED)==8 and game.counters.harvest==count+1)
	await world_mouse(Layout.tile_center(0),true)
	await frames(30)
	check("next_independent_press_works_after_release",game.counters.harvest==count+2)
	await bind(fixture())
	count = game.counters.harvest
	var click_count: int = game.counters.clicks
	await mouse_at(root.get_final_transform()*game.hotbar[0].get_global_rect().get_center(),true)
	check("toolbar_click_selects_without_world_action",game.world.selected_action()==&"till" and game.counters.clicks==click_count and game.counters.harvest==count)
	await tap(KEY_I)
	await world_mouse(Layout.tile_center(1),true)
	await frames(30)
	check("modal_blocks_pointer_and_action",game.region.target_tile==-1 and game.counters.harvest==count and game.counters.clicks==click_count)
	await button("resume")
	await world_mouse(Layout.tile_center(1),true)
	await frames(30)
	check("resume_ui_release_does_not_stick_next_press",game.counters.harvest==count+1)
	await tap(KEY_F)
	await frames(25)
	check("F_key_no_longer_dispatches_harvest",game.counters.harvest==count+1)
	await bind(fixture(1,false,true))
	count = game.counters.harvest
	await world_mouse(Layout.tile_center(1),true)
	await frames(30)
	check("far_mature_click_keeps_crop_and_shows_approach_hint",game.counters.harvest==count and game.world.plot(1).seed_id==Params.SEED and game.hint==Txt.t("hint.far") and game.counters.audio==0)
	await bind(fixture(1,true))
	await world_mouse(Layout.tile_center(1),true)
	await frames(30)
	check("full_bag_click_keeps_whole_crop_and_hint",game.world.total(Params.PRODUCE)==6 and game.world.plot(1).seed_id==Params.SEED and game.counters.harvest==count and game.hint==Txt.t("hint.full") and game.counters.audio==0)
	await world_mouse(Layout.tile_center(5)+Vector2(300,0),true)
	check("invalid_target_does_not_dispatch_or_sound",game.region.target_tile==-1 and game.counters.harvest==count and game.counters.audio==0)
	# F7 uses a genuine older-format file, not save_snapshot (which canonicalizes).
	bytes = write_old(game.slot,untouched)
	await tap(KEY_F7)
	await button("confirm")
	await frames(8)
	var restored: Dictionary = game.world.capture()
	var restored_clock: float = restored.clock_seconds
	restored.clock_seconds = expected.clock_seconds
	check("normal_F7_upgrades_old_can_and_preserves_joint_state",same(restored,expected) and restored_clock>=float(expected.clock_seconds) and restored_clock-float(expected.clock_seconds)<1.0)
	check("old_load_explains_upgrade_without_rewriting_file",game.hint==Txt.t("hint.loaded_can_upgrade") and FileAccess.get_file_as_string(game.slot.path)==bytes)
	await tap(KEY_F7)
	await button("confirm")
	await tap(KEY_F6)
	check("load_load_save_keeps_one_can_and_original_capacity",game.world.total(Params.CAN)==1 and game.slot.inspect().world.total(Params.CAN)==1 and game.world.inventory.get_slots().size()==4)
	var before: Dictionary = game.world.capture()
	bytes = write_old(game.slot,impossible)
	# Remove only this test's known backup so the conflict has no valid fallback.
	if FileAccess.file_exists(game.slot.path+".bak"): DirAccess.remove_absolute(ProjectSettings.globalize_path(game.slot.path+".bak"))
	await tap(KEY_F7)
	await button("confirm")
	check("legacy_conflict_F7_keeps_live_state_and_file",game.world.day==before.day and game.world.total(Params.PRODUCE)==2 and game.world.total(Params.CAN)==1 and game.hint==Txt.t("hint.legacy_tool_space") and FileAccess.get_file_as_string(game.slot.path)==bytes)
	game._open_start(false)
	check("conflicting_old_slot_startup_is_not_empty_new_game",game.modal_kind=="start" and not game.modal_buttons.has("continue") and game.modal_box.get_child(0).text==Txt.t("dialog.tool_space.title") and game.modal_box.get_child(1).text==Txt.t("hint.legacy_tool_space"))
	_finish()

func _finish() -> void:
	hold([])
	var failures := 0
	for row in checks:
		if not row.passed: failures += 1
	var report := {"result":"PASS" if failures==0 else "FAIL","count":checks.size(),"failures":failures,"checks":checks,"engine":Engine.get_version_info().string,"build":Params.BUILD,"method":"isolated state fixtures + genuine v1 file envelopes + Input.parse_input_event; not native Windows input"}
	var file := FileAccess.open("res://.local-data/evidence/click-upgrade-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(report,"\t")); file.close()
	print("V09_CLICK_UPGRADE=",JSON.stringify(report))
	if is_instance_valid(game): game.free()
	quit(0 if failures==0 else 1)
