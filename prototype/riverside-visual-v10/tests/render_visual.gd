extends SceneTree
const Main = preload("res://main.tscn")
var game: Node2D
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	root.unfocusable=true
	game=Main.instantiate();root.add_child(game)
	for i in 8:await process_frame
	var example := OS.get_environment("BP_VISUAL_RENDER_CASE")
	var positions := {"home":Vector2(760,425),"tree_behind":Vector2(930,285),"tree_front":Vector2(930,400),"house_behind":Vector2(630,155),"wall_behind":Vector2(550,506),"wall_front":Vector2(550,620)}
	game.actor.position=game.to_world(positions.get(example,Vector2(760,425)))
	game.actor.last_direction=Vector2.DOWN;game.actor.apply_facing(true)
	game.actor.set_physics_process(false);game.set_process(false)
	game._sync_foregrounds();game._update_hud()
	for i in 3:await process_frame
	RenderingServer.force_draw();await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	var output := OS.get_environment("BP_VISUAL_RENDER_OUTPUT")
	var result := picture.save_png(output)
	var layers := {}
	for id: String in game.foregrounds:
		var p: Dictionary=game.foregrounds[id];layers[id]={"behind":p.behind,"z":p.sprite.z_index,"alpha":p.sprite.modulate.a}
	print("VISUAL_RENDER=",JSON.stringify({"case":example,"path":output,"size":[picture.get_width(),picture.get_height()],"error":result,"layers":layers,"native_input":false,"hidden_noactivate_parent":true,"driver":RenderingServer.get_current_rendering_driver_name()}))
	game.free();quit(0 if result==OK else 3)

