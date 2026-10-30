extends SceneTree
const Main = preload("res://main.tscn")
const World = preload("res://scripts/run_state.gd")
const Layout = preload("res://scripts/layout.gd")
const Params = preload("res://scripts/test_config.gd")
const Art = preload("res://scripts/farm_patch_art.gd")
func _initialize() -> void:_run.call_deferred()
func _run() -> void:
	root.unfocusable=true
	var game := Main.instantiate();root.add_child(game)
	for i in 5:await process_frame
	var state: Dictionary=game.world.capture();state.region="farm";state.day=2
	var feet := Layout.tile_center(1)+Vector2(-95,-15)
	state.position=[feet.x,feet.y];state.inventory.selected=1
	state.plots=[{"cell":[1,0],"tilled":true,"seed_id":"","watered":false,"growth":0},
		{"cell":[2,0],"tilled":true,"seed_id":"","watered":true,"growth":0},
		{"cell":[0,1],"tilled":true,"seed_id":String(Params.SEED),"watered":false,"growth":0},
		{"cell":[1,1],"tilled":true,"seed_id":String(Params.SEED),"watered":true,"growth":0},
		{"cell":[2,1],"tilled":true,"seed_id":String(Params.SEED),"watered":false,"growth":1}]
	var decoded: Dictionary=World.from_snapshot(state)
	if not decoded.ok:print(decoded);quit(2);return
	game._bind_world(decoded.world);game._load_region("farm",true)
	for i in 10:await process_frame
	game.set_process(false)
	var event := InputEventMouseMotion.new()
	event.position=root.get_final_transform()*(root.get_canvas_transform()*Layout.tile_center(4))
	Input.parse_input_event(event);Input.flush_buffered_events();game._update_compact_hud()
	RenderingServer.force_draw();await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png(OS.get_environment("BP_HUD_RENDER_OUTPUT"))
	var states: Array=[]
	for i in 6:states.append(Art.presentation(game.world.plot(i),game.world.bridge.farm.is_mature(game.world.plot(i))))
	print("PATCH_RENDER=",JSON.stringify({"build":Params.BUILD,"states":states,"size":[image.get_width(),image.get_height()],"target":game.region.target_tile,"error":error,"native_input":false,"fixture":true}))
	game.free();quit(0 if error==OK else 3)
