extends "res://tests/test_scene.gd"

func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("table_startup_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/") and OS.get_environment("BP_V09_PROFILE").begins_with("table-"))
	if not checks[0].passed: _finish(); return
	var slot: RefCounted=Slot.new(Params.SLOT_LABEL)
	check("real_fault_fixture_is_primary_missing_pale_backup",not FileAccess.file_exists(slot.path) and slot.inspect().ok and slot.inspect().source=="backup" and slot.inspect().world.home_corner.color==1)
	if not checks[-1].passed: _finish(); return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(10)
	check("new_process_offers_backup_recovery",game.modal_kind=="start" and game.modal_buttons.has("continue") and game.modal_box.get_child(0).text==Txt.t("dialog.recovery.title"))
	await button("continue")
	await frames(8)
	check("startup_recovers_repair_and_pale_not_rich",game.world.home_corner.repaired and not game.world.home_corner.used and game.world.home_corner.color==1 and game.tea_age<0 and game.counters.corner_color==0 and game.counters.tea==0)
	await frames(240)
	check("restore_never_resumes_or_completes_tea",game.world.home_corner.color==1 and game.tea_age<0 and game.counters.tea==0)
	check("recovery_keeps_missing_primary_until_manual_save",not FileAccess.file_exists(slot.path))
	await tap(KEY_F6)
	check("new_process_manual_save_preserves_pale_v2",game.counters.save==1 and slot.inspect().ok and slot.inspect().world.home_corner.color==1 and JSON.parse_string(FileAccess.get_file_as_string(slot.path)).version==2 and game.world.total(Params.CAN)==1)
	_finish()

func _finish() -> void:
	var failures := 0
	for row in checks:
		if not row.passed: failures+=1
	var report := {"result":"PASS" if failures==0 else "FAIL","count":checks.size(),"failures":failures,"checks":checks,"build":Params.BUILD,"engine":Engine.get_version_info().string,"method":"new engine process after real locked-source save failure; normal input events to backup confirmation and F6"}
	var file := FileAccess.open("res://.local-data/evidence/table-startup-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(report,"\t")); file.close()
	print("V09_TABLE_STARTUP=",JSON.stringify(report))
	if is_instance_valid(game): game.free()
	quit(0 if failures==0 else 1)
