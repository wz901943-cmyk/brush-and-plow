extends SceneTree

const Main = preload("res://scripts/main.gd")
const Geo = preload("res://scripts/geometry.gd")
var scene: Node2D
var checks: Array[Dictionary] = []
var route_samples := 0
var collision_ids: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func record(label: String, passed: bool, details: Dictionary = {}) -> void:
	checks.append({"test": label, "passed": passed, "details": details})
	print("%s %s %s" % ["PASS" if passed else "FAIL", label, JSON.stringify(details)])

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func move_to_ground(target: Vector2, max_ticks := 1600) -> bool:
	var destination := Geo.project(target)
	for i in max_ticks:
		var distance: float = scene.player.position.distance_to(destination)
		if distance < 4:
			scene.player.drive_vector = Vector2.ZERO
			await ticks(1)
			return true
		scene.player.drive_vector = (destination - scene.player.position).normalized()
		await ticks(1)
		route_samples += 1
		for n in scene.player.get_slide_collision_count():
			var object: Object = scene.player.get_slide_collision(n).get_collider()
			var id: String = object.get_meta("obstacle_id", "unknown")
			if id not in collision_ids:
				collision_ids.append(id)
	scene.player.drive_vector = Vector2.ZERO
	return false

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)

func probe(id: String, start: Vector2, target: Vector2) -> void:
	scene.player.reset_to(Geo.project(start))
	scene.player.driven = true
	await ticks(2)
	collision_ids.clear()
	var reached := await move_to_ground(target, 170)
	var final_ground := Geo.unproject(scene.player.position)
	var final_position: Vector2 = scene.player.position
	await move_to_ground(target, 30)
	var stable: bool = scene.player.position.distance_to(final_position) < 2
	record("blocks_" + id, not reached and id in collision_ids and stable, {"hit": collision_ids.duplicate(), "stopped_ground": [snappedf(final_ground.x, 0.1), snappedf(final_ground.y, 0.1)], "stable": stable})

func _run() -> void:
	root.size = Vector2i(1280, 800)
	scene = Main.new()
	root.add_child(scene)
	await ticks(3)
	scene.player.driven = true
	var all_reached := true
	var waypoints: Array[Vector2] = []
	for point in Main.ROUTE:
		waypoints.append(point)
	for i in range(Main.ROUTE.size() - 2, -1, -1):
		waypoints.append(Main.ROUTE[i])
	collision_ids.clear()
	for i in waypoints.size():
		if not await move_to_ground(waypoints[i]):
			all_reached = false
			record("route_waypoint_" + str(i), false, {"target": str(waypoints[i]), "actual": str(Geo.unproject(scene.player.position))})
			break
	var distance: float = scene.player.travel_distance
	record("home_grand_market_round_trip", all_reached and collision_ids.is_empty(), {"waypoints": waypoints.size(), "physics_samples": route_samples, "unexpected_contacts": collision_ids.duplicate(), "distance_projected_px": snappedf(distance, 1), "walking_seconds": snappedf(distance / 155.0, 0.01), "home_error_px": scene.player.position.distance_to(Geo.project(Main.SPAWN))})
	# Center and two shoulder lanes through BOTH gates in both directions.
	for gate in [Main.HOME_GATE, Main.GRAND_GATE]:
		for offset in [-25, 0, 25]:
			var upper: Vector2 = gate + Vector2(offset, -65)
			var lower: Vector2 = gate + Vector2(offset, 65)
			scene.player.reset_to(Geo.project(upper))
			scene.player.driven = true
			await ticks(2)
			var out_ok := await move_to_ground(lower)
			var in_ok := await move_to_ground(upper)
			record("gate_%s_lane_%d" % ["home" if gate == Main.HOME_GATE else "grand", offset], out_ok and in_ok)
	await probe("home_building", Vector2(315, 390), Vector2(315, 260))
	await probe("grand_building", Vector2(890, 345), Vector2(890, 215))
	await probe("home_wall", Vector2(300, 445), Vector2(70, 445))
	await probe("grand_wall", Vector2(1000, 350), Vector2(1200, 350))
	await probe("river", Vector2(800, 860), Vector2(800, 1070))
	await probe("stall_west", Vector2(1340, 660), Vector2(1340, 560))
	# Real InputMap action traverses the production actor path, separate from steering.
	scene.reset_player()
	Input.action_press("right")
	var before: Vector2 = scene.player.position
	await ticks(30)
	Input.action_release("right")
	record("movement_input_action", scene.player.position.x > before.x + 60, {"moved_px": scene.player.position.distance_to(before)})
	key(KEY_R)
	record("reset_key_handler", scene.player.position.distance_to(Geo.project(Main.SPAWN)) < 0.1 and not scene.demo_running and scene.player.velocity == Vector2.ZERO)
	var z: float = scene.camera.zoom.x
	key(KEY_EQUAL)
	record("zoom_key_handler", scene.camera.zoom.x > z)
	key(KEY_TAB)
	record("overview_key_handler", scene.overview and scene.camera.zoom.x < z)
	key(KEY_TAB)
	key(KEY_F1)
	record("collision_overlay_key_handler", scene.show_collisions)
	# The actual projected roof covering the actor must become translucent.
	scene.player.position = scene.props[0].position + Vector2(0, -110)
	await process_frame
	await process_frame
	record("roof_occlusion_fade", scene.props[0].ghosted)
	scene.reset_player()
	for point in [Main.SPAWN, Vector2(890, 345), Vector2(1390, 710), Vector2(800, 860)]:
		scene.player.position = Geo.project(point)
		scene._update_camera()
		scene.camera.force_update_scroll()
		var screen_point: Vector2 = scene.get_viewport_transform() * scene.player.position
		record("camera_keeps_player_" + str(point), Rect2(25, 145, 1230, 560).has_point(screen_point), {"screen": str(screen_point)})
	# Run the delivered F2 demonstration itself through completion, including control handoff.
	key(KEY_F2)
	for i in 6000:
		if not scene.demo_running:
			break
		await ticks(1)
	record("delivered_F2_demo_round_trip", not scene.demo_running and scene.demo_message == "演示往返完成" and scene.player.position.distance_to(Geo.project(Main.SPAWN)) < 6)
	key(KEY_F2)
	Input.action_press("left")
	await ticks(2)
	Input.action_release("left")
	record("demo_manual_takeover", not scene.demo_running and not scene.player.driven)
	scene.reset_player()
	var passed := true
	for check in checks:
		passed = passed and check.passed
	var result := {"engine": Engine.get_version_info().string, "passed": passed, "checks": checks, "note": "Actual CharacterBody2D physics on final scene; headless input handlers are not OS keyboard/window verification."}
	DirAccess.make_dir_recursive_absolute("res://evidence")
	var output := FileAccess.open("res://evidence/behavior-tests.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(result, "  "))
	output.close()
	print("RESULT: %s (%d checks)" % ["PASS" if passed else "FAIL", checks.size()])
	quit(0 if passed else 1)
