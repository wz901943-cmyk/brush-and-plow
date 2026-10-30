extends SceneTree

var sample: Node2D
var output: String

func _initialize() -> void:
	call_deferred("run")

func capture(name_value: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(output.path_join(name_value + ".png")) == OK

func run() -> void:
	output = OS.get_environment("BP_TRIAL_OUTPUT")
	if output.is_empty():
		quit(2)
		return
	var dimensions := OS.get_environment("BP_TRIAL_SIZE").split("x")
	root.size = Vector2i(int(dimensions[0]), int(dimensions[1]))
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
	if not await capture("panorama"):
		quit(3)
		return
	sample.overview = false
	sample.update_camera()
	if not await capture("default-view"):
		quit(3)
		return
	for entry in [["tree-behind",Vector2(1018,302)], ["tree-front",Vector2(1018,365)], ["wall-behind",Vector2(585,456)], ["wall-front",Vector2(585,500)], ["bank-close",Vector2(853,623)]]:
		sample.player.reset_at(entry[1])
		await process_frame
		if not await capture(entry[0]):
			quit(3)
			return
	# The walk clip is captured directly from this running Godot viewport.
	# Waypoints drive the same controller and collision solver; no desktop input.
	var movie_dir := output.path_join("walk-frames")
	DirAccess.make_dir_recursive_absolute(movie_dir)
	var trajectory: Array[Dictionary] = []
	sample.player.set_physics_process(true)
	sample.ground.animate_water = true
	sample.start_demo()
	for frame in range(570):
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image.save_png(movie_dir.path_join("frame-%04d.png" % frame)) != OK:
			quit(4)
			return
		if frame % 15 == 0:
			trajectory.append({"frame":frame,"position":[sample.player.position.x,sample.player.position.y],"pose":sample.player.facing,"walk_frame":sample.player.frame_index,"waypoint":sample.demo_index})
	var receipt := FileAccess.open(output.path_join("render-evidence.json"), FileAccess.WRITE)
	receipt.store_string(JSON.stringify({"engine":Engine.get_version_info(),"renderer":RenderingServer.get_video_adapter_name(),"frames":570,"fixed_fps":30,"duration_seconds":19,"native_input":false,"capture":"actual Godot viewport","trajectory":trajectory}, "  "))
	quit(0)
