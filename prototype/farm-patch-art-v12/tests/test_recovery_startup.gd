extends SceneTree
const Scene = preload("res://main.tscn")
const Params = preload("res://scripts/test_config.gd")
const Txt = preload("res://scripts/texts.gd")
var checks: Array=[]
var game: Node2D
func _initialize() -> void: run.call_deferred()
func check(id: String,ok: bool) -> void:
	checks.append({"id":id,"passed":ok})
	if not ok: print("FAILED ",id)
func frames(count: int) -> void:
	for i in count: await physics_frame
func run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("startup_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/") and OS.get_environment("BP_V09_PROFILE").begins_with("review-"))
	if not checks[0].passed: finish(); return
	game=Scene.instantiate()
	root.add_child(game)
	await frames(5)
	check("new_process_missing_primary_not_fresh_game",not FileAccess.file_exists(game.slot.path) and game.modal_kind=="start" and game.world.clock_seconds==400)
	check("startup_shows_recovery_text_and_button",game.modal_box.get_child(0).text==Txt.t("dialog.recovery.title") and game.modal_buttons.has("continue") and game.modal_buttons["continue"].text==Txt.t("dialog.recovery.continue"))
	var point: Vector2=root.get_final_transform()*game.modal_buttons["continue"].get_global_rect().get_center()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		Input.parse_input_event(event)
		await frames(2)
	await frames(5)
	check("new_process_restores_previous_joint_state",game.modal_kind.is_empty() and game.world.day==2 and game.world.region_id=="farm" and game.world.total(Params.SEED)==7 and game.world.can_picked and game.world.plot(1).growth==1 and game.world.clock_seconds<401)
	check("new_process_recovery_no_automatic_repair",not FileAccess.file_exists(game.slot.path) and game.hint==Txt.t("hint.recovered"))
	finish()
func finish() -> void:
	var failures := 0
	for row in checks:
		if not row.passed: failures+=1
	var report := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,"pid":OS.get_process_id(),"method":"Fresh process, primary missing from actual prior source-handle rename failure; normal start recovery button"}
	var file := FileAccess.open("res://.local-data/evidence/recovery-startup-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t")); file.close()
	print("V09_RECOVERY_STARTUP=",JSON.stringify(report))
	if is_instance_valid(game): game.free()
	quit(0 if failures==0 else 1)
