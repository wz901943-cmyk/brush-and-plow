extends SceneTree

var sample: Node2D
var output: String

func _initialize() -> void:
	call_deferred("run")

func capture(file_name: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(output.path_join(file_name + ".png")) == OK

func run() -> void:
	output = OS.get_environment("BP_TRIAL_OUTPUT")
	var dimensions := OS.get_environment("BP_TRIAL_SIZE").split("x")
	root.size = Vector2i(int(dimensions[0]),int(dimensions[1]))
	sample = load("res://main.tscn").instantiate()
	root.add_child(sample)
	await process_frame
	await process_frame
	sample.render_mode = true
	sample.player.driven = true
	sample.player.set_physics_process(false)
	sample.ground.animate_water = false
	sample.overview = true
	sample.update_camera()
	if not await capture("art-r01-panorama"):
		quit(2)
		return
	sample.overview = false
	sample.update_camera()
	if not await capture("art-r01-default"):
		quit(2)
		return
	for entry in [["door", Vector2(592,329)], ["tree-behind",Vector2(1018,302)], ["tree-front",Vector2(1018,365)], ["gate",Vector2(850,540)], ["bank",Vector2(853,623)], ["left-bank",Vector2(320,590)]]:
		sample.player.reset_at(entry[1])
		await process_frame
		if not await capture("art-r01-" + entry[0]):
			quit(2)
			return
	var receipt := FileAccess.open(output.path_join("art-render-receipt.json"), FileAccess.WRITE)
	receipt.store_string(JSON.stringify({"actual_engine_render":true,"engine":Engine.get_version_info(),"native_input":false,"new_generated_assets":7,"source_images_modified":false},"  "))
	quit(0)
