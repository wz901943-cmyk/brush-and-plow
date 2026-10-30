extends SceneTree
const Scene = preload("res://main.tscn")
const World = preload("res://scripts/run_state.gd")
const Layout = preload("res://scripts/layout.gd")
const Params = preload("res://scripts/test_config.gd")
var game: Node2D
var checks: Array=[]
var samples: Array=[]
func _initialize() -> void: _run.call_deferred()
func frames(n: int=3) -> void:
	for i in n:await process_frame
func check(id: String,ok: bool,detail: Variant=null) -> void:
	checks.append({"id":id,"passed":ok,"detail":detail})
	if not ok:print("FAILED ",id," ",detail)
func fixture(mature: bool=false) -> void:
	game._cancel_action()
	if not game.modal_kind.is_empty():game._close_modal()
	var state: Dictionary=World.new_game().capture();state.region="farm"
	var feet := Layout.tile_center(0)-Vector2(0,60);state.position=[feet.x,feet.y];state.inventory.selected=1
	if mature:state.day=2;state.plots[0].growth=1
	var decoded: Dictionary=World.from_snapshot(state)
	game._bind_world(decoded.world);game._load_region("farm",true);game.phase="idle"
	await frames(6)
func motion(logical_point: Vector2) -> void:
	var point: Vector2=root.get_final_transform()*logical_point
	var event := InputEventMouseMotion.new();event.position=point;event.global_position=point
	Input.parse_input_event(event);Input.flush_buffered_events()
func click(logical_point: Vector2) -> void:
	motion(logical_point)
	var point: Vector2=root.get_final_transform()*logical_point
	var event := InputEventMouseButton.new();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=true
	Input.parse_input_event(event);Input.flush_buffered_events()
	var release: InputEventMouseButton=event.duplicate();release.pressed=false
	Input.parse_input_event(release);Input.flush_buffered_events();await frames(65)
func tap(code: int) -> void:
	var e := InputEventKey.new();e.physical_keycode=code;e.pressed=true
	Input.parse_input_event(e);Input.flush_buffered_events();e=e.duplicate();e.pressed=false
	Input.parse_input_event(e);Input.flush_buffered_events();await frames()
func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("isolated_aspect_profile",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/"))
	game=Scene.instantiate();root.add_child(game);await frames(8)
	check("expand_setting_applied",root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_EXPAND)
	for size: Vector2i in [Vector2i(1280,800),Vector2i(2048,1189),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(960,900)]:
		root.size=size;await frames(6);await fixture()
		var transform: Transform2D=root.get_final_transform();var logical: Rect2=root.get_visible_rect();var physical: Rect2=transform*logical
		var id := str(size.x)+"x"+str(size.y)
		var scale := Vector2(transform.x.length(),transform.y.length())
		samples.append({"size":[size.x,size.y],"logical":[logical.size.x,logical.size.y],"offset":[transform.origin.x,transform.origin.y],"scale":[scale.x,scale.y]})
		check("fills_client_no_letterbox_"+id,physical.position.length()<1.1 and physical.size.distance_to(Vector2(size))<2,physical)
		check("uniform_scene_and_camera_scale_"+id,absf(scale.x-scale.y)/maxf(0.01,scale.y)<0.002 and is_equal_approx(game.camera.zoom.x,game.camera.zoom.y),scale)
		var hud: Control=game.compact_hud
		check("hud_anchored_inside_expanded_view_"+id,hud.card.get_global_rect().end.x<=logical.size.x and hud.tool_panel.get_global_rect().end.y<=logical.size.y and hud.card.position.x>0)
		var tile_screen: Vector2=root.get_canvas_transform()*Layout.tile_center(0)
		motion(tile_screen)
		check("hover_target_after_resize_"+id,game.region.target_tile==0)
		await click(tile_screen)
		check("watering_click_after_resize_"+id,game.world.plot(0).watered and game.counters.water>0)
		await fixture(true)
		tile_screen=root.get_canvas_transform()*Layout.tile_center(0)
		await click(tile_screen)
		check("mature_harvest_click_after_resize_"+id,game.world.total(Params.PRODUCE)==1 and game.counters.harvest>0)
		var count: int=game.counters.clicks
		await click(hud.hotbar[0].get_global_rect().get_center())
		check("ui_button_blocks_world_after_resize_"+id,game.world.inventory.get_selection().slot_index==0 and game.counters.clicks==count)
	await click(game.compact_hud.menu_button.get_global_rect().get_center())
	check("menu_input_works_after_ratio_changes",game.modal_kind=="menu")
	await tap(KEY_ESCAPE)
	check("menu_exit_returns_world_input",game.modal_kind.is_empty())
	var failures := 0
	for c: Dictionary in checks:
		if not c.passed:failures+=1
	var result := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,"samples":samples,"method":"headless root Window client-ratio changes + real engine hover/click actions; not native maximize/fullscreen/DPI/focus testing","native_input":false}
	var f := FileAccess.open("res://.local-data/evidence/aspect-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(result,"\t"));f.close()
	print("ASPECT_TEST=",JSON.stringify(result));game.free();quit(0 if failures==0 else 1)

