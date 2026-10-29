extends SceneTree
const Scene = preload("res://main.tscn")
const Calendar = preload("res://scripts/calendar.gd")
const World = preload("res://scripts/run_state.gd")
const Layout = preload("res://scripts/layout.gd")
const Icon = preload("res://scripts/solar_term_icon.gd")
const Txt = preload("res://scripts/texts.gd")
const Params = preload("res://scripts/test_config.gd")
var game: Node2D
var checks: Array=[]
func _initialize() -> void: _run.call_deferred()
func frames(count: int=3) -> void:
	for i in count:await process_frame
func check(id: String, ok: bool, detail: Variant=null) -> void:
	checks.append({"id":id,"passed":ok,"detail":detail})
	if not ok:print("FAILED ",id," ",detail)
func click(point: Vector2, tile: int=-1) -> void:
	if tile>=0:
		var transform: Transform2D=root.get_canvas_transform();transform.origin+=point-transform*Layout.tile_center(tile);root.set_canvas_transform(transform)
	var physical: Vector2=root.get_final_transform()*point
	var motion := InputEventMouseMotion.new();motion.position=physical;motion.global_position=physical
	Input.parse_input_event(motion);Input.flush_buffered_events()
	var event := InputEventMouseButton.new();event.position=physical;event.global_position=physical;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
	Input.parse_input_event(event);Input.flush_buffered_events()
	var release: InputEventMouseButton=event.duplicate();release.pressed=false
	Input.parse_input_event(release);Input.flush_buffered_events()
	await frames(65)
func tap(code: int) -> void:
	var event := InputEventKey.new();event.physical_keycode=code;event.pressed=true
	Input.parse_input_event(event);Input.flush_buffered_events()
	event=event.duplicate();event.pressed=false
	Input.parse_input_event(event);Input.flush_buffered_events();await frames()
func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("isolated_icon_profile",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/"))
	var complete := Icon.TEXTURES.size()==24;var digests := {}
	for id: StringName in Calendar.TERM_IDS:
		complete=complete and Icon.TEXTURES.has(id) and Icon.TEXTURES.get(id)!=null
		var file := "res://assets/solar-terms/"+String(id)+".svg"
		if FileAccess.file_exists(file):digests[FileAccess.get_file_as_string(file).sha256_text()]=true
		else:complete=false
	check("all_24_term_ids_have_local_svg_textures",complete)
	check("24_distinct_svg_drawings",digests.size()==24)
	game=Scene.instantiate();root.add_child(game);await frames(7);game.set_process(false)
	check("xiazhi_sun_lotus_icon_at_start",game.compact_hud.term_icon.term_id==&"summer_solstice" and game.compact_hud.term_icon.texture.resource_path.ends_with("summer_solstice.svg"))
	check("removed_term_day_label_control",game.compact_hud.get("term_caption")==null)
	check("shorter_compact_card",game.compact_hud.card.size==Vector2(210,104))
	check("decorative_icon_does_not_capture_mouse",game.compact_hud.term_icon.mouse_filter==Control.MOUSE_FILTER_IGNORE and not game.compact_hud.interactive.has(game.compact_hud.term_icon))
	var before := JSON.stringify(game.world.capture())
	var switched := true
	for i in 24:
		var date: Dictionary=Calendar.date_for_day(i*7+1)
		game.compact_hud.update_info(date,"08:00",game.region.display_name,false)
		switched=switched and game.compact_hud.term_icon.term_id==date.term_id and game.compact_hud.term_icon.texture==Icon.TEXTURES[date.term_id]
	check("date_projection_switches_all_24_icons",switched)
	game.compact_hud.update_info(Calendar.date_for_day(105),"08:00",game.region.display_name,false)
	check("winter_icon_before_year_boundary",game.compact_hud.term_icon.term_id==&"major_cold")
	game.compact_hud.update_info(Calendar.date_for_day(106),"08:00",game.region.display_name,false)
	check("spring_icon_and_year_after_boundary",game.compact_hud.term_icon.term_id==&"beginning_of_spring" and game.compact_hud.day_label.text==Txt.t("calendar.year",{"year":2}))
	check("icon_refresh_has_no_world_or_save_state_side_effect",JSON.stringify(game.world.capture())==before)
	for language: String in ["zh","en"]:
		game.compact_hud.language=language
		var fits := true;var labels_preserved := true;var min_font := 26
		for i in 24:
			var date: Dictionary=Calendar.date_for_day(i*7+1)
			game.compact_hud.update_info(date,"08:02","生活庭院" if language=="zh" else "Homestead",false)
			await frames(1)
			var label: Label=game.compact_hud.term_label
			var font_size: int=label.get_theme_font_size("font_size");min_font=mini(min_font,font_size)
			var measure: Vector2=game.font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
			fits=fits and measure.x<=134 and label.get_rect().end.x<game.compact_hud.term_icon.position.x and label.get_rect().end.y<=game.compact_hud.day_label.position.y
			labels_preserved=labels_preserved and label.text.replace("\n"," ")==Txt.t("calendar.term."+String(date.term_id),{},language) and game.compact_hud.clock_label.text=="08:02" and not game.compact_hud.area_label.text.is_empty()
		check("all_24_names_fit_beside_icon_"+language,fits,{"minimum_font":min_font})
		check("term_text_year_time_area_preserved_"+language,labels_preserved)
	game.compact_hud.language="zh";game.compact_hud.rendered_term_source=""
	game.set_process(true)
	var snapshot: Dictionary=World.new_game().capture();snapshot.region="farm";snapshot.position=[Layout.tile_center(0).x,Layout.tile_center(0).y-60];snapshot.inventory.selected=1
	var decoded: Dictionary=World.from_snapshot(snapshot)
	game._bind_world(decoded.world);game._load_region("farm",true);await frames(6)
	var count: int=game.counters.clicks
	await click(game.compact_hud.term_icon.get_global_rect().get_center(),0)
	check("icon_area_passes_real_world_watering_click",game.counters.clicks==count+1 and game.world.plot(0).watered)
	count=game.counters.clicks;await click(game.hotbar[0].get_global_rect().get_center())
	check("tool_button_still_blocks_world_and_selects",game.counters.clicks==count and game.world.inventory.get_selection().slot_index==0)
	await tap(KEY_2)
	check("keyboard_selection_after_mouse",game.world.inventory.get_selection().slot_index==1)
	count=game.counters.clicks;await click(game.compact_hud.menu_button.get_global_rect().get_center())
	check("moved_esc_button_opens_menu_without_world_click",game.modal_kind=="menu" and game.counters.clicks==count)
	await tap(KEY_ESCAPE)
	check("pause_close_restores_input",game.modal_kind.is_empty())
	var failures := 0
	for c: Dictionary in checks:
		if not c.passed:failures+=1
	var result := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,"method":"SVG resource map, current HUD layout, and headless engine/Control input only; no native Windows input","native_input":false}
	var file := FileAccess.open("res://.local-data/evidence/icons-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(result,"\t"));file.close()
	print("ICON_UI_TEST=",JSON.stringify(result));game.free();quit(0 if failures==0 else 1)

