extends SceneTree
const Main = preload("res://main.tscn")
const World = preload("res://scripts/run_state.gd")
const Layout = preload("res://scripts/layout.gd")
const Params = preload("res://scripts/test_config.gd")
func _initialize() -> void:_run.call_deferred()
func _run() -> void:
	root.unfocusable=true
	var game := Main.instantiate();root.add_child(game)
	for i in 5:await process_frame
	var example := OS.get_environment("BP_FEEDBACK_RENDER_CASE")
	var state: Dictionary=game.world.capture();state.region="farm"
	state.facing=example.trim_prefix("pour-") if example.begins_with("pour-") else "down"
	var feet := Layout.tile_center(0)-Vector2(0,60)
	state.position=[feet.x,feet.y];state.inventory.selected=1
	if example=="harvest":state.day=2;state.plots[0].growth=1
	var decoded: Dictionary=World.from_snapshot(state)
	if not decoded.ok:quit(2);return
	game._bind_world(decoded.world);game._load_region("farm",true)
	for i in 8:await process_frame
	game.set_process(false)
	var point: Vector2=root.get_final_transform()*(root.get_canvas_transform()*Layout.tile_center(0))
	var motion := InputEventMouseMotion.new();motion.position=point;motion.global_position=point
	Input.parse_input_event(motion);Input.flush_buffered_events()
	var press := InputEventMouseButton.new();press.position=point;press.global_position=point;press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true
	Input.parse_input_event(press);Input.flush_buffered_events()
	var release: InputEventMouseButton=press.duplicate();release.pressed=false;Input.parse_input_event(release);Input.flush_buffered_events()
	# Drive only this fixture's real action update at fixed deltas; no desktop input.
	var duration := 0.42 if example=="pour-down" else (0.30 if example!="harvest" else 0.34)
	for i in ceili(duration*60):
		game._advance_action(1.0/60.0)
		var landing: Vector2=game.region.to_global(game.region.tile_center(game.feedback_tile)) if game.feedback_tile>=0 else Vector2.ZERO
		game.region.feedback.advance_frame(1.0/60.0,false,"idle",game.player,game.watering_age,game.feedback_tile,landing,game.POUR_START,float(game.ACTIONS[&"water"][0]))
		await process_frame
	game._update_compact_hud()
	RenderingServer.force_draw();await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(OS.get_environment("BP_HUD_RENDER_OUTPUT"))
	var fx: Node2D=game.region.feedback
	print("FEEDBACK_RENDER=",JSON.stringify({"case":example,"build":Params.BUILD,"facing":game.player.facing,"nozzle":game.player.get_can_nozzle_world(),"water_drops":fx.drops.size(),"harvest_proxies":fx.harvests.size(),"crop_present":game.world.plot(0).seed_id!=&"","wet":game.world.plot(0).watered,"produce":game.world.total(Params.PRODUCE),"error":error,"native_input":false,"fixture":true}))
	game.free();quit(0 if error==OK else 3)
