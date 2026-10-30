extends SceneTree

var sample: Node2D
var actor: CharacterBody2D
var results: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String, details: Dictionary = {}) -> void:
	results.append({"pass": condition, "check": description, "details": details})
	print(("PASS " if condition else "FAIL ") + description)

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
	await process_frame

func drive_to(target: Vector2, max_frames := 360) -> bool:
	for i in range(max_frames):
		var difference := target - actor.position
		if difference.length() < 4:
			actor.drive_vector = Vector2.ZERO
			await frames(2)
			return true
		actor.drive_vector = difference.normalized()
		await physics_frame
	actor.drive_vector = Vector2.ZERO
	return false

func run() -> void:
	sample = load("res://main.tscn").instantiate()
	root.add_child(sample)
	await frames(3)
	sample.render_mode = true
	actor = sample.player
	actor.driven = true
	check(sample.bank.point_count == 6 and sample.bank.get_baked_points().size() > 150, "Curve2D creates a smooth authored bank")
	check(sample.water_body.get_child(0).polygon == sample.ground.water_polygon, "Water rendering and blocking share one polygon")
	check(sample.plots is TileMapLayer and sample.plots.get_used_cells().size() == 6, "Only the six vegetable cells use TileMapLayer")
	check(actor.foot_shape.shape.radius == 6.0 and actor.foot_shape.position == Vector2(0,-4), "Accepted B foot collider is preserved")
	check(sample.depth.y_sort_enabled and actor.get_parent() == sample.tree.get_parent(), "Actor and scenery share feet-based Y sorting")
	var buttons: Array = sample.hud.find_children("*", "Button", true, false)
	check(buttons.size() == 2 and buttons[0].get_global_rect().position.x >= 0 and buttons[1].get_global_rect().end.x <= 1280, "Overview and reset buttons fit the visible HUD")
	check(actor.visual.scale.is_equal_approx(Vector2.ONE * 72.0 / 484.0), "Front body keeps the inherited 72-unit scale")
	check(await drive_to(Vector2(635,334)), "House doorstep reachable from spawn")
	if "art_definition" in sample:
		check(await drive_to(sample.point(sample.art_definition.house.door_stand)), "Generated house visible doorstep reachable with unchanged collider")
		check(await drive_to(Vector2(635,334)), "Generated doorstep returns to original doorway approach")
	check(await drive_to(Vector2(700,414)), "Return from house doorway to courtyard")
	check(await drive_to(Vector2(847,488)), "Courtyard reaches inner gate approach")
	check(await drive_to(Vector2(852,556)), "Actual body passes outward through gate")
	check(await drive_to(Vector2(858,593)), "Bank trail reachable without entering water")
	var nearest: float = sample.bank.get_closest_offset(Vector2(858,650))
	var left_route_ok := true
	for distance in range(int(nearest) - 65, 200, -65):
		if not await drive_to(sample.bank.sample_baked(distance) + Vector2(0,-57), 100):
			left_route_ok = false
			break
	check(left_route_ok, "Natural left bank can be followed continuously", {"final_position":[actor.position.x,actor.position.y]})
	var return_ok := true
	for distance in range(260, int(nearest), 65):
		if not await drive_to(sample.bank.sample_baked(distance) + Vector2(0,-57), 100):
			return_ok = false
			break
	check(return_ok, "Curved bank return route remains open")
	check(await drive_to(Vector2(852,556)), "Bank returns to outer gate approach")
	check(await drive_to(Vector2(847,488)), "Actual body passes inward through gate")
	for distance in [400.0, 800.0, 1210.0]:
		var shore: Vector2 = sample.bank.sample_baked(distance)
		actor.reset_at(shore + Vector2(0,-30))
		await frames(2)
		actor.drive_vector = Vector2.DOWN
		await frames(90)
		var center: Vector2 = actor.position + actor.FOOT_OFFSET
		check(not Geometry2D.is_point_in_polygon(center, sample.ground.water_polygon) and actor.position.distance_to(shore) < 55, "Water blocks downward movement at curve sample %.0f" % distance, {"position":[actor.position.x,actor.position.y]})
		check(not actor.moving, "Blocked body stops walk cycle at sample %.0f" % distance)
	actor.reset_at(Vector2(690,417))
	actor.drive_vector = Vector2.DOWN
	await frames(85)
	check(actor.position.y < 496, "Visible front wall stops the real foot collider", {"position":[actor.position.x,actor.position.y]})
	actor.reset_at(Vector2(847,488))
	check(await drive_to(Vector2(807,550)), "Gate left shoulder has useful clearance")
	actor.reset_at(Vector2(847,488))
	check(await drive_to(Vector2(892,550)), "Gate right shoulder has useful clearance")
	actor.reset_at(Vector2(1018,302))
	await frames(3)
	check(sample.tree.get_node("SeparateScenerySprite").modulate.a < 0.7, "Tree behind-position reveals occluded actor")
	actor.reset_at(Vector2(1018,365))
	await frames(3)
	check(sample.tree.get_node("SeparateScenerySprite").modulate.a == 1.0, "Tree is opaque when actor walks in front")
	actor.reset_at(Vector2(700,414))
	actor.drive_vector = Vector2.LEFT
	await frames(12)
	check(actor.facing == "left" and not actor.visual.flip_h and is_equal_approx(actor.visual.scale.x, actor.B_SCALE), "Left motion uses original accepted B frames and scale")
	actor.drive_vector = Vector2.RIGHT
	await frames(12)
	check(actor.facing == "right" and actor.visual.flip_h, "Right motion uses Sprite2D horizontal mirror")
	sample.overview = true
	sample.update_camera()
	check(sample.camera.zoom.is_equal_approx(Vector2.ONE * 0.82), "Overview framing is independent of character scale")
	sample.change_zoom(0.2)
	check(not sample.overview and sample.camera.zoom.x <= 1.5 and sample.camera.zoom.x >= 0.9, "User zoom keeps bounded native camera scale")
	var failures := 0
	for result in results:
		if not result.pass:
			failures += 1
	var evidence := OS.get_environment("BP_TRIAL_OUTPUT")
	if not evidence.is_empty():
		var output := FileAccess.open(evidence.path_join("physical-checks.json"), FileAccess.WRITE)
		output.store_string(JSON.stringify({"checks":results,"count":results.size(),"failures":failures,"native_keyboard_mouse":false}, "  "))
	print("CHECKS %d / FAILURES %d" % [results.size(),failures])
	quit(0 if failures == 0 else 1)
