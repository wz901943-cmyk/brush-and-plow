extends SceneTree
const Scene = preload("res://main.tscn")
var game: Node2D
var checks: Array=[]
func _initialize() -> void: _run.call_deferred()
func check(id: String, passed: bool, detail: Variant=null) -> void:
	checks.append({"id":id,"passed":passed,"detail":detail})
	if not passed: print("FAILED: ",id," ",detail)
func frames(n: int=3) -> void:
	for i in n: await physics_frame
func key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new();e.physical_keycode=code;e.pressed=pressed
	Input.parse_input_event(e);Input.flush_buffered_events()
func click(point: Vector2) -> void:
	var physical: Vector2=root.get_final_transform()*point
	var motion := InputEventMouseMotion.new();motion.position=physical;motion.global_position=physical
	Input.parse_input_event(motion);Input.flush_buffered_events()
	var e := InputEventMouseButton.new();e.position=physical;e.global_position=physical;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true
	Input.parse_input_event(e);Input.flush_buffered_events()
	var up: InputEventMouseButton=e.duplicate();up.pressed=false
	Input.parse_input_event(up);Input.flush_buffered_events()
	await frames()
func walk_to(pixel: Vector2, limit: int=240) -> bool:
	var target: Vector2=game.to_world(pixel)
	game.actor.driven=true
	for i in limit:
		var delta: Vector2=target-game.actor.position
		if delta.length()<3.5:
			game.actor.drive_vector=Vector2.ZERO;await frames();return true
		game.actor.drive_vector=delta.normalized()
		await physics_frame
	game.actor.drive_vector=Vector2.ZERO
	return false
func _run() -> void:
	root.size=Vector2i(1280,800)
	game=Scene.instantiate();root.add_child(game);await frames(6)
	var profile := OS.get_environment("BP_VISUAL_PROFILE_ROOT").replace("\\","/").to_lower()
	check("isolated_user_directory",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/"))
	check("independent_actor_and_hud",game.actor.get_parent()==game and game.hud.get_parent() is CanvasLayer)
	check("source_actor_height_speed_unchanged",game.actor.VISIBLE_HEIGHT==72.0 and game.actor.SPEED==155.0)
	check("foot_anchor_and_ground_contact",game.actor.sample_info().anchor_error<0.01)
	check("spawn_clear",game.can_stand(game.actor.position))
	check("separate_reference_not_composite",game.get_node("TemporaryEnvironmentReferenceOnly").texture.resource_path.ends_with("temporary-environment-reference.png"))
	check("seven_foreground_layers",game.foregrounds.size()==7)
	check("house_body_blocks",not game.can_stand(game.to_world(Vector2(520,230))))
	check("tree_trunk_blocks",not game.can_stand(game.to_world(Vector2(916,324))))
	check("wall_body_blocks",not game.can_stand(game.to_world(Vector2(520,557))))
	check("river_blocks",not game.can_stand(game.to_world(Vector2(80,570))))
	check("gate_and_bank_clear",game.can_stand(game.to_world(Vector2(910,650))) and game.can_stand(game.to_world(Vector2(142,450))))
	var start: Vector2=game.actor.position
	key(KEY_S,true);await frames(12);key(KEY_S,false);await frames(3)
	check("engine_routed_held_key_moves",game.actor.position.y>start.y+20)
	check("released_key_stops",game.actor.velocity.length()<0.1)
	game.actor.reset_to(game.to_world(Vector2(760,425)));await frames()
	var route := [Vector2(895,550),Vector2(908,650),Vector2(870,693),Vector2(737,646),Vector2(600,604),Vector2(450,557),Vector2(300,507),Vector2(204,476),Vector2(142,450),Vector2(120,350)]
	var passed_route := true;var reached: Array=[]
	for point: Vector2 in route:
		if not await walk_to(point): passed_route=false;reached.append([point.x,point.y]);break
	check("walk_spawn_gate_bank_no_teleport",passed_route,reached)
	var passed_return := true
	if passed_route:
		var back := route.duplicate();back.reverse();back.append(Vector2(760,425))
		for point: Vector2 in back:
			if not await walk_to(point): passed_return=false;break
	else: passed_return=false
	check("walk_bank_gate_home_return",passed_return)
	var roof_route := [Vector2(1030,420),Vector2(1070,300),Vector2(1040,220),Vector2(850,200),Vector2(740,160),Vector2(630,155)]
	var roof_pass := true
	for point: Vector2 in roof_route:
		if not await walk_to(point):roof_pass=false;break
	check("walk_around_house_to_rear_clear_ground",roof_pass and game.can_stand(game.actor.position))
	var roof_back := roof_route.duplicate();roof_back.reverse();roof_back.append(Vector2(760,425))
	var roof_return := roof_pass
	if roof_pass:
		for point: Vector2 in roof_back:
			if not await walk_to(point):roof_return=false;break
	check("walk_house_rear_return",roof_return)
	# Physical collision approach from clear land, not only a point-query assertion.
	game.actor.reset_to(game.to_world(Vector2(520,330)));await frames()
	var before: Vector2=game.actor.position
	game.actor.driven=true;game.actor.drive_vector=Vector2.UP;await frames(70);game.actor.drive_vector=Vector2.ZERO;await frames()
	check("move_and_slide_house_collision",game.to_reference(game.actor.position).y>265 and game.actor.position.distance_to(before)>1,game.to_reference(game.actor.position))
	game.actor.reset_to(game.to_world(Vector2(916,390)));game.actor.drive_vector=Vector2.UP;await frames(60);game.actor.drive_vector=Vector2.ZERO;await frames()
	check("move_and_slide_trunk_collision",game.to_reference(game.actor.position).y>350,game.to_reference(game.actor.position))
	game.actor.reset_to(game.to_world(Vector2(550,506)));game.actor.drive_vector=Vector2.DOWN;await frames(60);game.actor.drive_vector=Vector2.ZERO;await frames()
	check("move_and_slide_wall_collision",game.to_reference(game.actor.position).y<558,game.to_reference(game.actor.position))
	game.actor.reset_to(game.to_world(Vector2(150,570)));game.actor.drive_vector=Vector2.LEFT;await frames(65);game.actor.drive_vector=Vector2.ZERO;await frames()
	check("move_and_slide_river_collision",game.to_reference(game.actor.position).x>138,game.to_reference(game.actor.position))
	game.actor.driven=false;game.reset_player();await frames()
	check("reset_safe_near_gate",game.can_stand(game.actor.position) and game.to_reference(game.actor.position).distance_to(Vector2(906,610))<1)
	# Engine input/Control dispatch only; no native mouse or keyboard is touched.
	var n: int=game.click_count
	await click(Vector2(350,680));check("transparent_bottom_area_passes_world",game.click_count==n+1)
	n=game.click_count;await click(game.hud.hotbar[0].get_global_rect().get_center())
	check("actual_tool_button_blocks_world",game.click_count==n)
	check("mouse_tool_selection",game.selected==0 and game.actor.held_action==&"till")
	key(KEY_2,true);key(KEY_2,false);await frames()
	check("keyboard_tool_selection",game.selected==1 and game.actor.can_equipped)
	n=game.click_count;await click(game.hud.card.get_global_rect().position+Vector2(40,25))
	check("decorative_card_passes_world",game.click_count==n+1)
	await click(game.hud.inventory_button.get_global_rect().get_center())
	check("help_control_pauses",game.paused and game.actor.movement_locked)
	var held: Vector2=game.actor.position;n=game.click_count
	key(KEY_D,true);await frames(12);key(KEY_D,false);await click(Vector2(500,340))
	check("pause_blocks_movement_and_world",game.actor.position.distance_to(held)<0.1 and game.click_count==n)
	key(KEY_ESCAPE,true);key(KEY_ESCAPE,false);await frames()
	check("pause_recovers_input",not game.paused and not game.actor.movement_locked)
	game.actor.position=game.to_world(Vector2(930,285));game._sync_foregrounds()
	check("tree_behind_translucent_occlusion",game.foregrounds.tree.behind and game.foregrounds.tree.sprite.z_index>0 and game.foregrounds.tree.sprite.modulate.a<0.5)
	game.actor.position=game.to_world(Vector2(930,400));game._sync_foregrounds()
	check("tree_front_draw_order",not game.foregrounds.tree.behind and game.foregrounds.tree.sprite.z_index<0)
	game.actor.position=game.to_world(Vector2(630,155));game._sync_foregrounds()
	check("house_behind_occlusion",game.can_stand(game.actor.position) and game.foregrounds.house.behind and game.foregrounds.house.sprite.modulate.a<0.5)
	game.actor.position=game.to_world(Vector2(550,506));game._sync_foregrounds()
	check("wall_behind_occlusion",game.foregrounds.front_wall_left.behind and game.foregrounds.front_wall_left.sprite.modulate.a<0.5)
	game.actor.position=game.to_world(Vector2(550,620));game._sync_foregrounds()
	check("wall_front_draw_order",not game.foregrounds.front_wall_left.behind)
	game.reset_camera();game.reset_player();await frames()
	for zoom: float in [0.8,1.1,1.5]:
		game.camera.zoom=Vector2.ONE*zoom;await frames()
		var point: Vector2=game.to_world(Vector2(600,420));var screen: Vector2=root.get_canvas_transform()*point
		n=game.click_count;await click(screen)
		check("zoom_pointer_mapping_"+str(zoom),game.click_count==n+1 and game.last_click.distance_to(point)<0.1)
	game.reset_camera();root.size=Vector2i(1600,1000);await frames(5)
	check("resized_hud_within_viewport",game.hud.card.get_global_rect().end.x<=game.hud.size.x and game.hud.tool_panel.position.y>=0)
	var failures := 0
	for c: Dictionary in checks:
		if not c.passed:failures+=1
	var report := {"build":"V10-riverside-visual-01","count":checks.size(),"failures":failures,"checks":checks,"method":"headless engine input dispatch and physical movement; not native Windows focus/fullscreen/DPI validation","user_dir":OS.get_user_data_dir()}
	var file := FileAccess.open("res://.local-data/evidence/test-"+OS.get_environment("BP_VISUAL_PROFILE")+".json",FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(report,"\t"));file.close()
	print("VISUAL_SAMPLE_TEST=",JSON.stringify(report))
	game.free();quit(0 if failures==0 else 1)

