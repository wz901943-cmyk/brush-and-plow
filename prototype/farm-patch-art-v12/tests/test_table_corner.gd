extends "res://tests/test_scene.gd"
class FocusGame:
	extends "res://scripts/main.gd"
	var fixture_focus := true
	func _has_game_focus() -> bool: return fixture_focus
class LockedSourceSlot:
	extends "res://scripts/save_slot.gd"
	var lock_source := false
	var acquired := false
	var native_error := OK
	func _replace(source: String,target: String) -> Error:
		if lock_source and target==path:
			var handle := FileAccess.open(source,FileAccess.READ)
			acquired = handle!=null
			native_error = super._replace(source,target)
			if handle: handle.close()
			return native_error
		return super._replace(source,target)
var started_ms := Time.get_ticks_msec()

func _process(_delta: float) -> bool:
	if Time.get_ticks_msec()-started_ms>60000:
		check("real_time_watchdog",false)
		_finish()
	return false

func same(a: Variant,b: Variant) -> bool:
	return JSON.stringify(Slot._canonical(a),"",true,true)==JSON.stringify(Slot._canonical(b),"",true,true)

func write(path: String,text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func old_file(data: Dictionary) -> String:
	var legacy := data.duplicate(true)
	legacy.erase("home_corner")
	var body := JSON.stringify(legacy,"",true,true)
	return JSON.stringify({"version":1,"commit":"0123456789abcdef0123456789abcdef","checksum":body.sha256_text(),"payload":body},"",true,true)

func begin_tea() -> void:
	await tap(KEY_E)
	await button("confirm")
	await frames(2)

func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("table_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/") and OS.get_environment("BP_V09_PROFILE").begins_with("table-"))
	if not checks[0].passed: _finish(); return
	var feet := Geo.project(Layout.TABLE_SEAT)
	var model: RefCounted = World.new_game()
	var before: Dictionary = model.capture()
	check("new_corner_unrepaired_unused_outline",model.home_corner.id==World.CORNER_ID and not model.home_corner.repaired and not model.home_corner.used and model.home_corner.color==0)
	check("far_repair_refused_atomic",not model.repair_table(model.position).ok and same(model.capture(),before))
	check("unrepaired_use_refused_atomic",model.complete_table_use(feet).reason==&"not_repaired" and same(model.capture(),before))
	var bag: Dictionary = model.inventory.export_state()
	check("repair_makes_function_available_and_only_pale",model.repair_table(feet).ok and model.home_corner.repaired and not model.home_corner.used and model.home_corner.color==1 and same(model.inventory.export_state(),bag))
	before = model.capture()
	check("repeat_repair_no_progress_or_cost",model.repair_table(feet).reason==&"already_repaired" and same(model.capture(),before))
	check("first_complete_use_rich_no_items",model.complete_table_use(feet).advanced and model.home_corner.used and model.home_corner.color==2 and same(model.inventory.export_state(),bag))
	before = model.capture()
	check("repeat_complete_use_idempotent",not model.complete_table_use(feet).advanced and same(model.capture(),before))
	model.sleep_once(model.day)
	model.clock_seconds=Params.DAY_SECONDS-1
	model.advance_clock(2,false)
	check("sleep_and_natural_day_keep_fixed_corner",model.home_corner.color==2 and model.home_corner.used and model.home_corner.id==World.CORNER_ID)
	var capture: Dictionary = model.capture()
	capture.home_corner.color=0
	check("capture_corner_detached",model.home_corner.color==2)
	capture=model.capture()
	var decoded: Dictionary=World.from_snapshot(capture)
	capture.home_corner.used=false
	check("restore_corner_detached",decoded.ok and decoded.world.home_corner.used)
	for bad in [{"id":"other.place","repaired":true,"used":true,"color":2},{"id":World.CORNER_ID,"repaired":false,"used":true,"color":2},{"id":World.CORNER_ID,"repaired":true,"used":false,"color":2},{"id":World.CORNER_ID,"repaired":true,"used":true,"color":1},{"id":World.CORNER_ID,"repaired":true,"used":true,"color":3},{"id":World.CORNER_ID,"repaired":true,"used":true,"color":2.5},{"id":World.CORNER_ID,"repaired":1,"used":true,"color":2},{"id":World.CORNER_ID,"repaired":true,"used":true,"color":2,"extra":true}]:
		var invalid: Dictionary=model.capture()
		invalid.home_corner=bad
		var frozen := invalid.duplicate(true)
		check("invalid_corner_atomic_"+str(checks.size()),not World.from_snapshot(invalid).ok and same(invalid,frozen) and model.home_corner.color==2)
	var legacy: Dictionary=World.new_game().capture()
	legacy.erase("home_corner")
	decoded=World.from_snapshot(legacy)
	check("old_snapshot_defaults_only_new_corner",decoded.ok and decoded.upgraded_corner and decoded.world.home_corner.color==0 and decoded.world.total(Params.CAN)==1 and decoded.world.total(Params.SEED)==8)
	var overlap := Geo.project(Layout.OLD_TABLE.get_center())
	legacy.position=[overlap.x,overlap.y]
	decoded=World.from_snapshot(legacy)
	check("valid_old_overlap_relocated_safely",decoded.ok and decoded.relocated_for_table and decoded.world.position.distance_to(feet)<0.01 and Layout.is_free("courtyard",decoded.world.position) and decoded.world.home_corner.color==0)
	var blocked := Geo.project(Layout.HOME.get_center())
	legacy.position=[blocked.x,blocked.y]
	check("legacy_real_wall_still_rejected",not World.from_snapshot(legacy).ok)
	var current: Dictionary=World.new_game().capture()
	current.position=[overlap.x,overlap.y]
	check("current_snapshot_overlap_not_silently_relocated",not World.from_snapshot(current).ok)
	game=FocusGame.new()
	root.add_child(game)
	await frames(10)
	check("normal_table_path",await walk(Geo.project(Layout.TABLE_APPROACH)))
	await frames(210)
	check("approach_does_not_repair_or_use",game.world.home_corner.color==0 and game.counters.table_repair==0 and game.counters.tea==0)
	await tap(KEY_E)
	check("E_explicit_repair_confirmation",game.modal_kind=="confirm_repair_table")
	await button("cancel")
	check("repair_cancel_no_progress",game.world.home_corner.color==0 and not game.world.home_corner.repaired)
	await tap(KEY_E)
	await button("confirm")
	check("normal_repair_only_pale",game.world.home_corner.repaired and not game.world.home_corner.used and game.world.home_corner.color==1 and game.counters.table_repair==1 and game.counters.corner_color==1)
	await tap(KEY_E)
	check("repaired_E_offers_tea",game.modal_kind=="confirm_tea")
	await button("cancel")
	check("tea_dialog_cancel_no_use",game.tea_age<0 and game.world.home_corner.color==1 and game.counters.tea==0)
	await tap(KEY_2)
	bag=game.world.inventory.export_state()
	await begin_tea()
	await frames(20)
	check("tea_starts_seated_busy_before_completion",game.tea_age>=0 and game.tea_age<Params.TEA_SECONDS and game.player.movement_locked and not game.player.walking and game.player.position.distance_to(feet)<0.1 and game.world.home_corner.color==1)
	await tap(KEY_E)
	await tap(KEY_F6)
	await tap(KEY_F7)
	await tap(KEY_F5)
	check("tea_busy_prevents_repeat_save_load_new",game.modal_kind.is_empty() and game.counters.save==0 and game.counters.load==0 and game.counters.tea==0 and not FileAccess.file_exists(game.slot.path))
	await tap(KEY_I)
	var age: float=game.tea_age
	var clock: float=game.world.clock_seconds
	await frames(240)
	check("inventory_pauses_tea_and_clock_no_completion",game.modal_kind=="menu" and game.tea_age==age and game.world.clock_seconds==clock and game.world.home_corner.color==1)
	game.fixture_focus=false
	await frames(10)
	await button("resume")
	await frames(240)
	check("focus_still_pauses_after_menu_closes",game.tea_age==age and game.world.home_corner.color==1)
	game.fixture_focus=true
	await frames(2)
	await tap(KEY_ESCAPE)
	check("Esc_cancels_without_use",game.tea_age<0 and game.player.tea_age<0 and game.world.home_corner.color==1 and not game.world.home_corner.used and game.counters.tea==0)
	await begin_tea()
	await frames(15)
	await tap(KEY_R)
	await frames(10)
	check("reset_cancels_and_preserves_pale",game.region.region_id=="courtyard" and game.tea_age<0 and game.world.home_corner.color==1 and game.counters.tea==0)
	check("table_reapproach_after_reset",await walk(Geo.project(Layout.TABLE_APPROACH)))
	await begin_tea()
	await frames(15)
	game._load_region("farm",false) # Explicit forced handoff fixture; ordinary seated movement is locked.
	await frames(6)
	check("forced_scene_handoff_cancels_without_completion",game.region.region_id=="farm" and game.tea_age<0 and game.world.home_corner.color==1 and game.counters.tea==0)
	check("normal_return_keeps_pale",await to_home())
	check("table_path_again",await walk(Geo.project(Layout.TABLE_APPROACH)))
	await tap(KEY_F6)
	check("save_pale_v2_complete_state",game.slot.inspect().ok and game.slot.inspect().world.home_corner.color==1 and JSON.parse_string(FileAccess.get_file_as_string(game.slot.path)).version==2)
	await begin_tea()
	await frames(15)
	game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await frames(220)
	check("quit_confirmation_does_not_finish_tea",game.modal_kind=="confirm_quit" and game.world.home_corner.color==1 and game.counters.tea==0)
	await button("cancel")
	await tap(KEY_ESCAPE)
	check("cancel_after_quit_dialog_keeps_pale",game.tea_age<0 and game.world.home_corner.color==1)
	await begin_tea()
	await frames(200)
	check("normal_full_tea_first_time_rich",game.tea_age<0 and game.world.home_corner.repaired and game.world.home_corner.used and game.world.home_corner.color==2 and game.counters.tea==1 and game.counters.corner_color==2)
	check("tea_no_food_or_water_audio_side_effect",same(game.world.inventory.export_state(),bag) and game.counters.audio==0 and game.counters.water==0)
	await begin_tea()
	await frames(200)
	check("repeated_tea_no_second_color_progress",game.counters.tea==2 and game.counters.corner_color==2 and game.world.home_corner.color==2 and same(game.world.inventory.export_state(),bag))
	check("normal_home_sleep_approach",await walk(Geo.project(Layout.COURT_SPAWN)))
	await tap(KEY_E)
	await button("confirm")
	await frames(6)
	await tap(KEY_F6)
	check("sleep_then_save_joint_day_corner_bag",game.world.day==2 and game.slot.inspect().world.day==2 and game.slot.inspect().world.home_corner.color==2 and game.slot.inspect().world.total(Params.CAN)==1 and game.slot.inspect().world.total(Params.SEED)==8)
	check("normal_farm_trip_keeps_corner",await to_farm())
	check("farm_does_not_own_or_duplicate_corner",game.world.home_corner.id==World.CORNER_ID and game.world.home_corner.color==2)
	check("normal_home_trip_keeps_rich",await to_home())
	await tap(KEY_F5)
	await button("confirm")
	await frames(6)
	check("explicit_new_game_resets_only_new_session",game.world.day==1 and game.world.home_corner.color==0 and game.world.total(Params.CAN)==1)
	await tap(KEY_F7)
	await button("confirm")
	await frames(8)
	check("normal_load_joint_snapshot_not_use_trigger",game.world.day==2 and game.world.home_corner.color==2 and game.world.home_corner.repaired and game.counters.tea==2 and game.counters.corner_color==2 and game.world.total(Params.SEED)==8)
	await tap(KEY_F7)
	await button("confirm")
	check("repeat_load_no_color_or_item_gain",game.counters.tea==2 and game.counters.corner_color==2 and game.world.total(Params.CAN)==1 and game.world.home_corner.color==2)
	# A v1 slot has no corner state. It restores that older snapshot, rather than
	# carrying a future timeline's progress into it. Reading itself never writes.
	legacy=World.new_game().capture()
	write(game.slot.path,old_file(legacy))
	await tap(KEY_F7)
	await button("confirm")
	check("real_v1_load_defaults_unrepaired",game.world.home_corner.color==0 and not game.world.home_corner.repaired and game.tea_age<0 and game.world.total(Params.CAN)==1 and game.hint==Txt.t("hint.loaded_corner_upgrade"))
	game.fixture_focus=false
	before=game.world.capture()
	write(game.slot.path,"{broken")
	write(game.slot.path+".bak","{broken_backup")
	await tap(KEY_F7)
	await button("confirm")
	check("invalid_disk_load_keeps_whole_live_world",same(game.world.capture(),before) and game.world.home_corner.color==0)
	# Genuine Windows native replacement failure with new corner state included.
	model=World.new_game()
	model.repair_table(feet)
	var pale: Dictionary=model.capture()
	var store := LockedSourceSlot.new(Params.SLOT_LABEL)
	var first: Dictionary=store.save_snapshot(pale,store.inspect().get("token",""),true)
	check("prepare_valid_pale_save_for_real_fault",first.ok)
	if not first.ok: _finish(); return
	model.complete_table_use(feet)
	before=model.capture()
	store.lock_source=true
	var failed: Dictionary=store.save_snapshot(before,first.token)
	check("actual_native_source_lock_fails",store.acquired and store.native_error==FAILED and not failed.ok and failed.get("recoverable",false))
	check("failed_rich_save_retains_live_rich_world",same(model.capture(),before) and model.home_corner.color==2)
	var backup: Dictionary=store.load_snapshot()
	check("backup_restores_exact_pale_not_failed_rich",backup.ok and backup.source=="backup" and same(backup.world.capture(),pale) and backup.world.home_corner.repaired and not backup.world.home_corner.used)
	game.slot=store
	game._bind_world(model)
	game._load_region("courtyard",true)
	await frames(3)
	await tap(KEY_F7)
	await button("confirm")
	check("F7_real_failure_recovers_pale_without_completing",game.world.home_corner.color==1 and game.world.home_corner.repaired and not game.world.home_corner.used and game.tea_age<0 and not FileAccess.file_exists(store.path))
	write("res://.local-data/evidence/table-recovery-expected-"+OS.get_environment("BP_V09_PROFILE")+".json",JSON.stringify(pale))
	_finish()

func _finish() -> void:
	hold([])
	var failures := 0
	for row in checks:
		if not row.passed: failures+=1
	var report := {"result":"PASS" if failures==0 else "FAIL","count":checks.size(),"failures":failures,"checks":checks,"build":Params.BUILD,"engine":Engine.get_version_info().string,"method":"isolated models + Input.parse_input_event + explicit focus/forced-handoff fixtures + actual Windows source-handle failure; not native window input"}
	var file := FileAccess.open("res://.local-data/evidence/table-state-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(report,"\t")); file.close()
	print("V09_TABLE=",JSON.stringify(report))
	if is_instance_valid(game): game.free()
	quit(0 if failures==0 else 1)
