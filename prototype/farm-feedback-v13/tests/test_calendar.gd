extends SceneTree
const Calendar = preload("res://scripts/calendar.gd")
const World = preload("res://scripts/run_state.gd")
const Slot = preload("res://scripts/save_slot.gd")
const Params = preload("res://scripts/test_config.gd")
const Txt = preload("res://scripts/texts.gd")
const Scene = preload("res://main.tscn")
var checks: Array=[]
var game: Node2D
func _initialize() -> void: _run.call_deferred()
func check(id: String, passed: bool, detail: Variant=null) -> void:
	checks.append({"id":id,"passed":passed,"detail":detail})
	if not passed:print("FAILED ",id," ",detail)
func frames(n: int=3) -> void:
	for i in n:await process_frame
func same(a: Variant,b: Variant) -> bool:
	return JSON.stringify(Slot._canonical(a),"",true)==JSON.stringify(Slot._canonical(b),"",true)
func date_is(date: Dictionary, year: int, term: StringName, term_day: int) -> bool:
	return date.year==year and date.term_id==term and date.term_day==term_day
func write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path,FileAccess.WRITE);file.store_string(text);file.close()
func packet(snapshot: Dictionary,version: int) -> String:
	var body := JSON.stringify(snapshot,"",true,true)
	return JSON.stringify({"version":version,"commit":"1234567890abcdef1234567890abcdef","checksum":body.sha256_text(),"payload":body})
func key(code: int) -> void:
	var event := InputEventKey.new();event.physical_keycode=code;event.pressed=true
	Input.parse_input_event(event);Input.flush_buffered_events()
	event=event.duplicate();event.pressed=false
	Input.parse_input_event(event);Input.flush_buffered_events()
	await frames()
func press_button(id: String) -> void:
	await frames()
	if not game.modal_buttons.has(id):check("modal_button_"+id,false);return
	var control: Button=game.modal_buttons[id]
	var point: Vector2=root.get_final_transform()*control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new();move.position=point;move.global_position=point
	Input.parse_input_event(move);Input.flush_buffered_events()
	var event := InputEventMouseButton.new();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
	Input.parse_input_event(event);Input.flush_buffered_events()
	var release: InputEventMouseButton=event.duplicate();release.pressed=false
	Input.parse_input_event(release);Input.flush_buffered_events()
	await frames()
func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("isolated_user_directory",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/"))
	check("confirmed_7_days_24_terms_168_days",Params.CALENDAR_DAYS_PER_TERM==7 and Calendar.TERM_IDS.size()==24 and Params.CALENDAR_DAYS_PER_YEAR==168)
	check("invalid_nonpositive_day_rejected",Calendar.date_for_day(0).is_empty() and Calendar.date_for_day(-1).is_empty())
	var cases := [[1,1,&"summer_solstice",1],[7,1,&"summer_solstice",7],[8,1,&"minor_heat",1],[92,1,&"minor_cold",1],[98,1,&"minor_cold",7],[99,1,&"major_cold",1],[105,1,&"major_cold",7],[106,2,&"beginning_of_spring",1],[168,2,&"grain_in_ear",7],[169,2,&"summer_solstice",1],[274,3,&"beginning_of_spring",1],[337,3,&"summer_solstice",1]]
	for row: Array in cases:
		check("date_day_"+str(row[0]),date_is(Calendar.date_for_day(row[0]),row[1],row[2],row[3]),Calendar.date_for_day(row[0]))
	var every_term := true
	for i in 24:
		var first: Dictionary=Calendar.date_for_day(i*7+1)
		var last: Dictionary=Calendar.date_for_day(i*7+7)
		every_term=every_term and first.term_index==(9+i)%24 and first.term_day==1 and last.term_id==first.term_id and last.term_day==7
	check("all_terms_have_seven_days_in_order",every_term)
	var state: RefCounted=World.new_game();var before: Dictionary=state.capture()
	var detached: Dictionary=state.calendar_date();detached.year=999;detached.term_day=99
	check("calendar_readonly_detached_no_snapshot_fields",same(state.capture(),before) and date_is(state.calendar_date(),1,&"summer_solstice",1) and not state.capture().has("calendar") and not state.capture().has("solar_term"))
	var snapshot: Dictionary=state.capture();snapshot.day=7;snapshot.plots[0].watered=true
	state=World.from_snapshot(snapshot).world
	var slept: Dictionary=state.sleep_once(7)
	check("sleep_xiazhi7_to_xiaoshu1",slept.ok and state.day==8 and date_is(state.calendar_date(),1,&"minor_heat",1))
	check("sleep_keeps_monotonic_day_growth_inventory",state.plot(0).growth==1 and not state.plot(0).watered and state.total(Params.SEED)==Params.INITIAL_SEEDS)
	before=state.capture()
	check("duplicate_sleep_no_second_date_or_growth",state.sleep_once(7).reason==&"stale_day" and same(before,state.capture()))
	snapshot=World.new_game().capture();snapshot.day=105;snapshot.clock_seconds=Params.DAY_SECONDS-1;snapshot.plots[0].watered=true
	state=World.from_snapshot(snapshot).world
	check("natural_midnight_dahan7_to_year2_lichun",state.advance_clock(2,false)==1 and state.day==106 and date_is(state.calendar_date(),2,&"beginning_of_spring",1) and state.plot(0).growth==1)
	before=state.capture()
	check("zero_delta_no_second_midnight",state.advance_clock(0,false)==0 and same(before,state.capture()))
	check("pause_freezes_clock_and_calendar",state.advance_clock(30,true)==0 and same(before,state.capture()))
	check("stale_sleep_after_midnight_does_not_repeat",state.sleep_once(105).reason==&"stale_day" and same(before,state.capture()))
	snapshot=World.new_game().capture();snapshot.day=168;state=World.from_snapshot(snapshot).world
	check("day168_is_not_year_boundary",date_is(state.calendar_date(),2,&"grain_in_ear",7))
	check("168_elapsed_days_return_to_next_xiazhi",state.sleep_once(168).ok and state.day==169 and date_is(state.calendar_date(),2,&"summer_solstice",1))
	var store: RefCounted=Slot.new("calendar_backup_"+str(OS.get_process_id()))
	snapshot=World.new_game().capture();snapshot.day=105
	var saved: Dictionary=store.save_snapshot(snapshot,"")
	check("unchanged_v2_save_format_accepts_old_fields",saved.ok and JSON.parse_string(FileAccess.get_file_as_string(store.path)).version==2)
	var read: Dictionary=store.load_snapshot()
	check("old_v2_day_interpreted_same_xiazhi_origin",read.ok and date_is(read.world.calendar_date(),1,&"major_cold",7) and same(read.world.capture(),snapshot))
	var repeat_ok := true
	for i in 3:
		var repeated: Dictionary=store.load_snapshot();repeat_ok=repeat_ok and repeated.ok and same(repeated.world.capture(),snapshot)
	check("repeated_load_no_grants_or_date_advancement",repeat_ok)
	var next: Dictionary=snapshot.duplicate(true);next.day=106
	var second: Dictionary=store.save_snapshot(next,saved.token)
	check("saved_new_year_then_backup_retains_previous_date",second.ok and date_is(store.load_snapshot().world.calendar_date(),2,&"beginning_of_spring",1))
	var backup_text: String=FileAccess.get_file_as_string(store.path+".bak")
	write_text(store.path,"{broken")
	var recovered: Dictionary=store.load_snapshot()
	check("damaged_primary_backup_calendar_matches_snapshot",recovered.ok and recovered.source=="backup" and recovered.world.day==105 and date_is(recovered.world.calendar_date(),1,&"major_cold",7))
	check("backup_inspection_does_not_repair_or_change_files",FileAccess.get_file_as_string(store.path)=="{broken" and FileAccess.get_file_as_string(store.path+".bak")==backup_text)
	var legacy: RefCounted=Slot.new("calendar_legacy_"+str(OS.get_process_id()))
	var old: Dictionary=World.new_game().capture();old.day=7;old.erase("home_corner")
	var old_text := packet(old,1);write_text(legacy.path,old_text)
	var migrated: Dictionary=legacy.load_snapshot()
	check("v1_legacy_date_and_corner_compatibility",migrated.ok and migrated.upgraded_corner and migrated.world.day==7 and date_is(migrated.world.calendar_date(),1,&"summer_solstice",7))
	check("legacy_read_does_not_rewrite_slot",FileAccess.get_file_as_string(legacy.path)==old_text)
	game=Scene.instantiate();root.add_child(game);await frames(8)
	game.set_process(false)
	game._update_compact_hud()
	check("actual_scene_new_game_calendar_display",game.compact_hud.term_label.text==Txt.t("calendar.term.summer_solstice") and game.compact_hud.day_label.text==Txt.t("calendar.year",{"year":1}))
	# Routed F7 + real Control click, through unchanged existing restore path.
	game.slot=store;game.disk_token=store.inspect().token;game.phase="idle"
	await key(KEY_F7)
	check("f7_opens_explicit_recovery_confirmation",game.modal_kind=="confirm_load")
	await press_button("confirm");game._update_compact_hud()
	check("confirmed_backup_load_refreshes_calendar_hud",game.world.day==105 and game.compact_hud.term_label.text==Txt.t("calendar.term.major_cold") and game.world.calendar_date().year==1)
	game.phase="idle";game.slot=legacy;game.disk_token=legacy.inspect().token
	await key(KEY_F7);await press_button("confirm");game._update_compact_hud()
	check("f7_legacy_load_refreshes_calendar_hud",game.world.day==7 and game.compact_hud.term_icon.term_id==&"summer_solstice")
	for language: String in ["zh","en"]:
		game.compact_hud.language=language
		var fits := true;var min_font := 26
		for i in 24:
			var date: Dictionary=Calendar.date_for_day(i*7+1)
			game.compact_hud.update_info(date,"08:00",game.region.display_name,false)
			var font_size: int=game.compact_hud.term_label.get_theme_font_size("font_size")
			min_font=mini(min_font,font_size)
			fits=fits and game.font.get_multiline_string_size(game.compact_hud.term_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=134 and game.compact_hud.term_label.text!=("calendar.term."+String(date.term_id))
		check("all_24_term_names_fit_"+language,fits,{"minimum_font":min_font,"available_width":180})
		check("year_and_icon_localized_"+language,game.compact_hud.day_label.text==Txt.t("calendar.year",{"year":2},language) and game.compact_hud.term_icon.term_id==&"grain_in_ear")
	var failures := 0
	for c: Dictionary in checks:
		if not c.passed:failures+=1
	var report := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,"native_input":false,"method":"derived date/state/save fixtures plus headless Input.parse_input_event F7 and Control confirmation; not native Windows tests","user_dir":OS.get_user_data_dir()}
	var file := FileAccess.open("res://.local-data/evidence/calendar-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(report,"\t"));file.close()
	print("CALENDAR_TEST=",JSON.stringify(report))
	game.free();quit(0 if failures==0 else 1)

