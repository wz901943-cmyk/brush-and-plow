extends SceneTree
const World = preload("res://scripts/run_state.gd")
const Slot = preload("res://scripts/save_slot.gd")
const Params = preload("res://scripts/test_config.gd")
const Layout = preload("res://scripts/layout.gd")
const Geo = preload("res://scripts/geometry.gd")
const Txt = preload("res://scripts/texts.gd")
const Scene = preload("res://main.tscn")
class LockedSourceSlot:
	extends "res://scripts/save_slot.gd"
	var lock_source := false
	var acquired := false
	var rename_error := OK
	func _replace(source: String,target: String) -> Error:
		if lock_source and target == path:
			var handle := FileAccess.open(source,FileAccess.READ)
			acquired = handle != null
			var result: Error = super._replace(source,target)
			rename_error = result
			if handle: handle.close()
			return result
		return super._replace(source,target)
class FocusGame:
	extends "res://scripts/main.gd"
	var fixture_focus := true
	func _has_game_focus() -> bool: return fixture_focus
var checks: Array=[]
var game: Node2D
func _initialize() -> void: run.call_deferred()
func check(id: String,passed: bool) -> void:
	checks.append({"id":id,"passed":passed})
	if not passed: print("FAILED ",id)
func frames(count: int) -> void:
	for i in count: await physics_frame
func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	await frames(2)
	event=event.duplicate()
	event.pressed=false
	Input.parse_input_event(event)
	await frames(2)
func button(id: String) -> void:
	await frames(3)
	var point: Vector2=root.get_final_transform()*game.modal_buttons[id].get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position=point
	Input.parse_input_event(motion)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		Input.parse_input_event(event)
		await frames(2)
	await frames(3)
func same(a: Variant,b: Variant) -> bool:
	return JSON.stringify(Slot._canonical(a),"",true,true)==JSON.stringify(Slot._canonical(b),"",true,true)
func write(path: String,text: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("review_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/") and OS.get_environment("BP_V09_PROFILE").begins_with("review-"))
	if not checks[0].passed: finish(); return
	var old: RefCounted=World.new_game()
	old.region_id="farm"
	old.position=Geo.project(Layout.CAN_POINT)
	old.pickup_can(old.position)
	old.select_slot(0)
	old.commit_action(1,&"till",Layout.tile_center(1))
	old.select_slot(2)
	old.commit_action(1,&"plant",Layout.tile_center(1))
	old.select_slot(1)
	old.commit_action(1,&"water",Layout.tile_center(1))
	old.sleep_once(1)
	old.region_id="farm"
	old.position=Layout.tile_center(1)+Vector2(0,50)
	var expected: Dictionary=old.capture()
	var store := LockedSourceSlot.new(Params.SLOT_LABEL)
	var saved: Dictionary=store.save_snapshot(expected,"")
	check("initial_valid_save",saved.ok)
	if not saved.ok: finish(); return
	write("res://.local-data/evidence/recovery-expected-"+OS.get_environment("BP_V09_PROFILE")+".json",JSON.stringify(expected))
	game=Scene.instantiate()
	root.add_child(game)
	await frames(8)
	await button("continue")
	await frames(5)
	game.slot=store
	game.world.clock_seconds+=20
	var live_clock: float=game.world.clock_seconds
	store.lock_source=true
	await key(KEY_F6)
	check("actual_source_handle_opened",store.acquired)
	check("real_Windows_rename_failed",store.rename_error==FAILED)
	check("real_failure_primary_missing",not FileAccess.file_exists(store.path))
	check("failed_save_not_reported_success",game.counters.save==0 and game.hint==Txt.t("hint.save_recoverable"))
	check("failure_does_not_mutate_live_world",game.world.clock_seconds>=live_clock and game.world.day==old.day and game.world.total(Params.SEED)==7)
	var backup: Dictionary=store._read(store.path+".bak")
	check("backup_revalidated_exact_previous_bytes",backup.ok and backup.token==saved.token and same(backup.world.capture(),expected))
	var available: Dictionary=store.inspect()
	check("missing_primary_exposes_recovery_not_empty",available.ok and available.reason==&"recovery_available" and available.source=="backup" and available.token=="")
	check("temporary_failed_progress_never_loaded",same(store.load_snapshot().world.capture(),expected))
	store.lock_source=false
	await key(KEY_F7)
	check("F7_shows_explicit_recovery_confirmation",game.modal_kind=="confirm_load" and game.modal_box.get_child(1).text==Txt.t("dialog.recovery.body"))
	await button("confirm")
	await frames(4)
	check("F7_recovers_old_joint_snapshot",game.counters.load==2 and game.world.day==2 and game.world.total(Params.SEED)==7 and game.world.can_picked and game.world.plot(1).growth==1 and game.world.region_id=="farm" and game.world.clock_seconds<live_clock-10)
	check("recovery_does_not_silently_rewrite_disk",not FileAccess.file_exists(store.path) and store._read(store.path+".bak").token==saved.token)
	await key(KEY_F7)
	await button("confirm")
	await frames(4)
	check("repeated_F7_recovery_no_supplies",game.world.total(Params.SEED)==7 and game.world.total(Params.CAN)==1 and game.world.total(Params.PRODUCE)==0)
	game.free()
	# A corrupt backup alone is an invalid slot, never a fresh/empty slot.
	var corrupt: RefCounted=Slot.new("bad_backup_only")
	write(corrupt.path+".bak","{bad")
	check("invalid_backup_only_not_empty_slot",not corrupt.inspect().ok and corrupt.inspect().reason==&"invalid_backup")
	var corrupt_envelope: Dictionary=JSON.parse_string(backup.text)
	corrupt_envelope.checksum="0".repeat(64)
	write(corrupt.path+".bak",JSON.stringify(corrupt_envelope))
	check("backup_checksum_must_validate",not corrupt.load_snapshot().ok and corrupt.inspect().reason==&"invalid_backup")
	corrupt_envelope=JSON.parse_string(backup.text)
	var invalid_world: Dictionary=JSON.parse_string(corrupt_envelope.payload)
	invalid_world.inventory.slots[2].quantity=999
	corrupt_envelope.payload=JSON.stringify(invalid_world)
	corrupt_envelope.checksum=String(corrupt_envelope.payload).sha256_text()
	write(corrupt.path+".bak",JSON.stringify(corrupt_envelope))
	check("backup_full_world_validation_required",not corrupt.load_snapshot().ok and corrupt.inspect().reason==&"invalid_backup")
	write(corrupt.path+".bak",backup.text)
	write(corrupt.path,"{bad_primary")
	check("corrupt_primary_can_offer_validated_backup",corrupt.inspect().ok and corrupt.inspect().reason==&"recovery_available" and same(corrupt.load_snapshot().world.capture(),expected))
	var restored: Dictionary=corrupt.load_snapshot()
	check("explicit_recovery_then_manual_save",corrupt.save_snapshot(restored.world.capture(),restored.token,true).ok and corrupt.inspect().reason==&"loaded")
	# A real handle on the destination must likewise leave a usable prior state.
	var dest: RefCounted=Slot.new("destination_lock")
	var first: Dictionary=dest.save_snapshot(expected,"")
	var held := FileAccess.open(dest.path,FileAccess.READ)
	var next: Dictionary=expected.duplicate(true)
	next.clock_seconds+=5
	var failed: Dictionary=dest.save_snapshot(next,first.token)
	if held: held.close()
	check("destination_handle_failure_is_not_success",held!=null and not failed.ok)
	check("destination_failure_previous_loadable",dest.load_snapshot().ok and same(dest.load_snapshot().world.capture(),expected))
	await audio_pause()
	finish()

func audio_pause() -> void:
	var care: RefCounted=World.new_game()
	care.region_id="farm"
	care.position=Geo.project(Layout.CAN_POINT)
	care.pickup_can(care.position)
	care.position=Layout.tile_center(0)+Vector2(0,50)
	game=FocusGame.new()
	root.add_child(game)
	await frames(5)
	game._close_modal()
	game._bind_world(care)
	game._load_region("farm",true)
	game.phase="idle"
	game.set_process(false)
	game.player.set_physics_process(false)
	game.aim_screen=root.get_canvas_transform()*Layout.tile_center(0)
	game._start_action(&"water")
	game._process(0.20)
	check("pour_audio_started_before_wet_cue",game.water_sound.playing and game.counters.audio==1 and not game.world.plot(0).watered)
	await frames(3)
	var age: float=game.action_age
	var clock: float=game.world.clock_seconds
	game._open_menu("menu.inventory")
	game._process(0.02)
	check("inventory_pauses_audio_action_and_clock",game.water_sound.stream_paused and game.action_age==age and game.world.clock_seconds==clock)
	game.fixture_focus=false
	game._process(0.02)
	game._close_modal()
	game._process(0.02)
	check("closing_menu_while_unfocused_keeps_pause",game.water_sound.stream_paused and game.action_age==age and game.world.clock_seconds==clock)
	var sound_before: float=game.water_sound.get_playback_position()
	await create_timer(0.85).timeout
	var sound_after: float=game.water_sound.get_playback_position()
	print("PAUSE_OBSERVATION=",JSON.stringify({"before":sound_before,"after":sound_after,"playing":game.water_sound.playing,"paused":game.water_sound.stream_paused}))
	# Godot is_playing reports active voices, excluding paused voices. The retained
	# playback and unchanged position prove pause, rather than a false completion.
	check("paused_sound_not_consumed_to_end",game.water_sound.has_stream_playback() and game.water_sound.stream_paused and absf(sound_after-sound_before)<0.03)
	game._open_menu("menu.inventory")
	game.fixture_focus=true
	game._process(0.02)
	check("focus_return_while_menu_open_keeps_pause",game.water_sound.stream_paused and game.action_age==age)
	game._close_modal()
	game._process(0.10)
	check("last_pause_reason_cleared_resumes_same_action",not game.water_sound.stream_paused and game.water_sound.playing and game.action_age>age and game.counters.audio==1 and not game.world.plot(0).watered)
	game._process(0.10)
	check("resumed_landing_commits_exactly_once",game.world.plot(0).watered and game.counters.water==1 and game.counters.audio==1)
	game.fixture_focus=false
	game._process(0.10)
	game._open_menu("menu.inventory")
	game.fixture_focus=true
	game._process(0.10)
	check("post_commit_overlap_no_extra_settlement",game.water_sound.stream_paused and game.counters.water==1 and game.counters.audio==1)
	game._close_modal()
	game._process(0.25)
	game._process(0.25)
	check("resume_finishes_without_restart_or_residual",game.action_age<0 and not game.water_sound.playing and game.counters.water==1 and game.counters.audio==1)
	game.free()

func finish() -> void:
	var failures := 0
	for row in checks:
		if not row.passed: failures+=1
	var report := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,"engine":Engine.get_version_info().string,"method":"Actual Windows FileAccess handle across native DirAccess rename; F6/F7 via Input.parse_input_event; overlapping audio-pause conditions"}
	write("res://.local-data/evidence/review-"+OS.get_environment("BP_V09_PROFILE")+".json",JSON.stringify(report,"\t"))
	print("V09_REVIEW=",JSON.stringify(report))
	quit(0 if failures==0 else 1)
