extends SceneTree
const World = preload("res://scripts/run_state.gd")
const Slot = preload("res://scripts/save_slot.gd")
const Params = preload("res://scripts/test_config.gd")
const Layout = preload("res://scripts/layout.gd")
const Geo = preload("res://scripts/geometry.gd")
var checks: Array = []

func _initialize() -> void:
	_run.call_deferred()

func check(id: String, passed: bool) -> void:
	checks.append({"id":id,"passed":passed})
	if not passed: print("FAILED ",id)

func same(a: Variant,b: Variant) -> bool:
	return JSON.stringify(Slot._canonical(a),"",true,true) == JSON.stringify(Slot._canonical(b),"",true,true)

func fixture() -> RefCounted:
	var state: RefCounted = World.new_game()
	state.region_id = "farm"
	state.position = Geo.project(Layout.CAN_POINT)
	state.select_slot(1)
	return state

func action(state: RefCounted,index: int,kind: StringName) -> Dictionary:
	return state.commit_action(index,kind,Layout.tile_center(index))

func write_text(path: String,text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file: file.store_string(text); file.close()

func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	var user := OS.get_user_data_dir().replace("\\","/").to_lower()
	check("user_directory_isolated",not profile.is_empty() and user.begins_with(profile+"/"))
	if not checks[0].passed: _finish(); return
	var state: RefCounted = World.new_game()
	check("starting_supply_not_growth_promise",state.total(Params.SEED)==8 and state.total(Params.HOE)==1 and state.total(Params.CAN)==1 and state.total(Params.PRODUCE)==0)
	check("family_crop_and_raw_free_patch",state.plot(0).seed_id==Params.SEED and not state.plot(1).tilled)
	check("initial_complete_snapshot_valid",World.from_snapshot(state.capture()).ok)
	check("new_game_can_owned_in_reserved_slot",state.can_picked and state.inventory.get_slot(1).item_id==Params.CAN)
	state = fixture()
	check("select_starting_can_equips_exactly_one",state.can_picked and state.total(Params.CAN)==1 and state.selected_action()==&"water")
	var before: Dictionary = state.capture()
	check("reselecting_can_grants_nothing",state.select_slot(1).ok and same(state.capture(),before))
	check("wrong_tool_raw_no_effect",action(state,1,&"till").reason==&"action_mismatch" and same(state.capture(),before))
	state.select_slot(0)
	check("range_refusal",state.commit_action(1,&"till",Layout.tile_center(1)+Vector2(200,0)).reason==&"too_far" and not state.plot(1).tilled)
	check("explicit_till",action(state,1,&"till").ok and state.plot(1).tilled)
	check("repeat_till_no_change",action(state,1,&"till").reason==&"already_tilled")
	state.select_slot(2)
	before=state.capture()
	check("preview_is_detached",state.preview_action(1,&"plant",Layout.tile_center(1)).ok and same(before,state.capture()))
	check("plant_deducts_one",action(state,1,&"plant").ok and state.total(Params.SEED)==7 and state.plot(1).seed_id==Params.SEED)
	check("repeat_plant_no_deduction",action(state,1,&"plant").reason==&"already_seeded" and state.total(Params.SEED)==7)
	state.select_slot(1)
	check("water_single_plot",action(state,1,&"water").ok and state.plot(1).watered and not state.plot(0).watered)
	check("repeat_water_rejected",action(state,1,&"water").reason==&"already_watered")
	before=state.capture()
	check("sleep_once_settles_atomically",state.sleep_once(1).ok and state.day==2 and not state.plot(1).watered and state.plot(1).growth==1 and state.plot(0).growth==0 and state.region_id=="courtyard")
	var slept: Dictionary=state.capture()
	check("duplicate_sleep_rejected",state.sleep_once(1).reason==&"stale_day" and same(slept,state.capture()))
	state.region_id="farm"
	check("mature_tool_cannot_harvest",action(state,1,&"water").reason==&"explicit_harvest_required" and state.total(Params.PRODUCE)==0)
	check("explicit_harvest_adds_one",action(state,1,&"harvest").ok and state.total(Params.PRODUCE)==1 and state.plot(1).seed_id==&"")
	check("repeat_harvest_no_duplicate",action(state,1,&"harvest").reason==&"not_mature" and state.total(Params.PRODUCE)==1)
	state=fixture()
	state.inventory.try_add(Params.PRODUCE,Params.PRODUCE_STACK)
	action(state,0,&"water")
	state.sleep_once(1)
	state.region_id="farm"
	before=state.capture()
	check("full_bag_keeps_entire_plant",action(state,0,&"harvest").reason==&"insufficient_space" and same(before,state.capture()))
	var restored: Dictionary=World.from_snapshot(before)
	check("complete_roundtrip",restored.ok and same(before,restored.world.capture()))
	before.plots[0].watered=true
	before.inventory.slots[2].quantity=1
	check("restored_data_has_no_shared_references",not restored.world.plot(0).watered and restored.world.total(Params.SEED)==8)
	state=fixture()
	before=state.capture()
	var bad: Dictionary=before.duplicate(true)
	bad.plots.append({"cell":[1,0],"tilled":true,"seed_id":String(Params.SEED),"watered":true,"growth":0})
	bad.plots.append({"cell":[0,0],"tilled":true,"seed_id":String(Params.SEED),"watered":false,"growth":0})
	check("late_duplicate_plot_atomic",not World.from_snapshot(bad).ok and same(before,state.capture()))
	bad=before.duplicate(true)
	bad.inventory.slots[0].quantity=0
	check("missing_owned_hoe_rejected",not World.from_snapshot(bad).ok)
	bad=before.duplicate(true)
	bad.can_picked=false
	check("tool_flag_inventory_mismatch_rejected",not World.from_snapshot(bad).ok)
	bad=before.duplicate(true)
	bad.inventory.slots[3]={"item_id":"bad","quantity":1}
	check("late_invalid_inventory_rejected",not World.from_snapshot(bad).ok and same(before,state.capture()))
	for row in [["day",0],["day",1.5],["day",1000001],["clock_seconds",NAN],["clock_seconds",1200],["region","unknown"],["position",[INF,1]],["position",[0,0]],["facing","diagonal"],["can_picked",1],["plots",{}],["game","old_game"]]:
		bad=before.duplicate(true)
		bad[row[0]]=row[1]
		check("invalid_"+str(row[0])+"_"+str(checks.size()),not World.from_snapshot(bad).ok and same(before,state.capture()))
	bad=before.duplicate(true)
	var inside := Geo.project(Layout.SHED.get_center())
	bad.position=[inside.x,inside.y]
	check("collision_position_rejected",not World.from_snapshot(bad).ok)
	bad=before.duplicate(true)
	bad["extra"]=true
	check("unknown_snapshot_field_rejected",not World.from_snapshot(bad).ok)
	bad=before.duplicate(true)
	bad.plots[0].growth=1
	check("growth_ahead_of_day_rejected",not World.from_snapshot(bad).ok)
	var time_before: float=state.clock_seconds
	check("management_pause_no_clock",state.advance_clock(30,true)==0 and state.clock_seconds==time_before)
	state.clock_seconds=1199
	check("active_clock_rollover_once",state.advance_clock(2,false)==1 and state.day==2 and state.clock_seconds==1)
	check("no_second_settlement_same_frame",state.advance_clock(0,false)==0 and state.day==2)
	check("invalid_clock_delta_no_change",state.advance_clock(1300,false)==0 and state.clock_seconds==1 and state.advance_clock(NAN,false)==0)
	state=fixture()
	action(state,0,&"water")
	state.sleep_once(1)
	state.region_id="farm"
	state.position=Layout.tile_center(1)+Vector2(0,50)
	state.facing="left"
	before=state.capture()
	var store: RefCounted=Slot.new("models_"+str(OS.get_process_id()))
	check("missing_file_reported",store.inspect().reason==&"missing")
	var saved: Dictionary=store.save_snapshot(before,"")
	check("first_manual_save_succeeds",saved.ok)
	if not saved.ok: print("SAVE_ERROR ",saved); _finish(); return
	var original: Dictionary=store.inspect()
	check("saved_all_state_fields",original.ok and same(original.world.capture(),before))
	for i in 3:
		var again: Dictionary=store.load_snapshot()
		check("repeated_load_no_grants_"+str(i),again.ok and again.world.total(Params.SEED)==8 and again.world.total(Params.CAN)==1 and same(again.world.capture(),before))
	var next: Dictionary=before.duplicate(true)
	next.clock_seconds+=7
	check("stale_token_rejected",store.save_snapshot(next,"stale").reason==&"save_conflict" and store.inspect().token==saved.token)
	store.test_fault="write"
	check("write_failure_preserves_valid_file",store.save_snapshot(next,saved.token).reason==&"write_failed")
	store.test_fault=""
	check("after_failed_write_previous_valid",store.inspect().ok and store.inspect().token==saved.token)
	store.test_fault="replace"
	check("replace_failure_reported",store.save_snapshot(next,saved.token).reason==&"replace_failed")
	store.test_fault=""
	check("after_failed_replace_previous_valid",store.inspect().ok and store.inspect().token==saved.token)
	store.test_fault="read_unavailable"
	check("unreadable_not_overwritten",store.save_snapshot(next,saved.token,true).reason==&"unreadable")
	store.test_fault=""
	var second: Dictionary=store.save_snapshot(next,saved.token)
	check("second_atomic_save",second.ok and store.inspect().world.clock_seconds==next.clock_seconds)
	var backup: Dictionary=store._read(store.path+".bak")
	check("previous_valid_backup",backup.ok and same(backup.world.capture(),before))
	check("invalid_snapshot_never_written",store.save_snapshot({},second.token).reason==&"invalid_snapshot" and store.inspect().token==second.token)
	var fractional: Dictionary=next.duplicate(true)
	fractional.clock_seconds=410.8999999999901
	fractional.position=[463.189208984375,505.32257080078125]
	var moving_save: Dictionary=store.save_snapshot(fractional,second.token)
	check("moving_clock_fractional_payload_verifies",moving_save.ok and store.inspect().ok and absf(store.inspect().world.clock_seconds-fractional.clock_seconds)<0.000001 and store.inspect().world.position.distance_to(Vector2(fractional.position[0],fractional.position[1]))<0.000001)
	var corrupt: RefCounted=Slot.new("corrupt_"+str(OS.get_process_id()))
	for text in ["", "{", "[]", "{}", "{\"version\":999}"]:
		write_text(corrupt.path,text)
		var inspected: Dictionary=corrupt.inspect()
		check("damaged_file_rejected_"+str(checks.size()),not inspected.ok and same(state.capture(),before))
		check("damaged_file_not_silently_replaced_"+str(checks.size()),corrupt.save_snapshot(before,inspected.token).reason==&"invalid_existing" and FileAccess.get_file_as_string(corrupt.path)==text)
	var previous_invalid: Dictionary=corrupt.inspect()
	check("explicit_new_can_replace_archived_invalid",corrupt.save_snapshot(before,previous_invalid.token,true).ok)
	var payload: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(store.path))
	payload.payload=String(payload.payload)+" "
	write_text(corrupt.path,JSON.stringify(payload))
	check("tampered_checksum_rejected",not corrupt.load_snapshot().ok)
	# Independent legal donors: changing only the version must not inherit the
	# damaged checksum above. The v1 donor also isolates the version allowlist
	# from the later version-to-corner-field consistency check.
	var legal_text: String=FileAccess.get_file_as_string(store.path)
	var versions: RefCounted=Slot.new("versions_"+str(OS.get_process_id()))
	write_text(versions.path,legal_text)
	payload=JSON.parse_string(legal_text)
	check("legal_v2_version_donor",versions.load_snapshot().ok and payload.checksum==String(payload.payload).sha256_text())
	payload.version=Slot.VERSION+1
	var invalid_text := JSON.stringify(payload)
	write_text(versions.path,invalid_text)
	var rejected: Dictionary=versions.load_snapshot()
	check("unknown_format_rejected",not rejected.ok and rejected.reason==&"invalid_save" and payload.checksum==String(payload.payload).sha256_text() and same(state.capture(),before) and FileAccess.get_file_as_string(versions.path)==invalid_text)
	var legacy_payload: Dictionary=JSON.parse_string(legal_text)
	var legacy_snapshot: Dictionary=JSON.parse_string(legacy_payload.payload)
	legacy_snapshot.erase("home_corner")
	legacy_payload.version=Slot.LEGACY_VERSION
	legacy_payload.payload=JSON.stringify(legacy_snapshot,"",true,true)
	legacy_payload.checksum=String(legacy_payload.payload).sha256_text()
	write_text(versions.path,JSON.stringify(legacy_payload))
	check("legal_v1_version_donor",versions.load_snapshot().ok and legacy_payload.checksum==String(legacy_payload.payload).sha256_text())
	legacy_payload.version=Slot.VERSION+1
	invalid_text=JSON.stringify(legacy_payload)
	write_text(versions.path,invalid_text)
	rejected=versions.load_snapshot()
	check("unknown_format_v1_donor_rejected",not rejected.ok and rejected.reason==&"invalid_save" and legacy_payload.checksum==String(legacy_payload.payload).sha256_text() and same(state.capture(),before) and FileAccess.get_file_as_string(versions.path)==invalid_text)
	# Correct checksum + otherwise valid whole snapshot, wrong version/field
	# pairing. Read rejection must leave the entire live world and file intact.
	legacy_payload.version=Slot.VERSION
	invalid_text=JSON.stringify(legacy_payload)
	write_text(versions.path,invalid_text)
	rejected=versions.load_snapshot()
	check("v2_missing_corner_rejected_whole_world_unchanged",World.from_snapshot(legacy_snapshot).ok and not rejected.ok and rejected.reason==&"invalid_save" and legacy_payload.checksum==String(legacy_payload.payload).sha256_text() and same(state.capture(),before) and FileAccess.get_file_as_string(versions.path)==invalid_text)
	payload=JSON.parse_string(legal_text)
	payload.version=Slot.LEGACY_VERSION
	invalid_text=JSON.stringify(payload)
	write_text(versions.path,invalid_text)
	rejected=versions.load_snapshot()
	check("v1_extra_corner_rejected_whole_world_unchanged",World.from_snapshot(JSON.parse_string(payload.payload)).ok and not rejected.ok and rejected.reason==&"invalid_save" and payload.checksum==String(payload.payload).sha256_text() and same(state.capture(),before) and FileAccess.get_file_as_string(versions.path)==invalid_text)
	write_text(corrupt.path,"x".repeat(Slot.MAX_BYTES+1))
	check("oversized_file_not_overwritten",corrupt.inspect().reason==&"oversized" and corrupt.save_snapshot(before,"",true).reason==&"unreadable")
	check("slot_name_no_traversal",Slot.new("../elsewhere").path.is_empty() and Slot.new("BAD").path.is_empty())
	_finish()

func _finish() -> void:
	var failures := 0
	for row in checks:
		if not row.passed: failures+=1
	var report := {"result":"PASS" if failures==0 else "FAIL","count":checks.size(),"failures":failures,"checks":checks,"engine":Engine.get_version_info().string,"user_data":OS.get_user_data_dir(),"build":Params.BUILD}
	var file := FileAccess.open("res://.local-data/evidence/models-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(report,"\t")); file.close()
	print("V09_MODELS=",JSON.stringify(report))
	quit(0 if failures==0 else 1)
