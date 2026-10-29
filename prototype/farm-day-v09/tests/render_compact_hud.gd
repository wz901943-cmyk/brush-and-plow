extends SceneTree
const Main = preload("res://main.tscn")
const World = preload("res://scripts/run_state.gd")
const Geo = preload("res://scripts/geometry.gd")
const Layout = preload("res://scripts/layout.gd")
var game: Node2D

func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	root.unfocusable=true
	game=Main.instantiate();root.add_child(game)
	for i in 5: await process_frame
	var snapshot: Dictionary=game.world.capture()
	var example := OS.get_environment("BP_HUD_RENDER_CASE")
	if example.is_empty(): example="courtyard"
	var feet := Layout.tile_center(0)-Vector2(0,60) if example=="farm" else Geo.project(Vector2(580,535))
	snapshot.region=example
	snapshot.position=[feet.x,feet.y]
	snapshot.facing="down" if example=="farm" else "up";snapshot.inventory.selected=1
	snapshot.home_corner={"id":"homestead.old_table_corner","repaired":true,"used":true,"color":2}
	var decoded: Dictionary=World.from_snapshot(snapshot)
	if not decoded.ok: quit(2);return
	game._bind_world(decoded.world);game._load_region(example,true)
	for i in 10: await process_frame
	# Freeze this visual fixture after the camera has settled. An invisible
	# parent has no desktop pointer/focus to audition; route only a local event.
	game.set_process(false)
	if example=="farm":
		var event := InputEventMouseMotion.new()
		event.position=root.get_final_transform()*(root.get_canvas_transform()*Layout.tile_center(0))
		Input.parse_input_event(event);Input.flush_buffered_events()
		game._update_compact_hud()
		if game.region.target_tile!=0: game.free();quit(4);return
	RenderingServer.force_draw()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var output := OS.get_environment("BP_HUD_RENDER_OUTPUT")
	var error := image.save_png(output)
	print("HUD_RENDER=",JSON.stringify({"path":output,"case":example,"language":game.language,"size":[image.get_width(),image.get_height()],"error":error,"driver":RenderingServer.get_current_rendering_driver_name(),"native_input":false,"embedded_hidden_parent":true,"term":game.compact_hud.term_label.text}))
	game.free();quit(0 if error==OK else 3)
