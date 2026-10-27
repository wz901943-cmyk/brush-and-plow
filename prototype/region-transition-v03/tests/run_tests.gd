extends SceneTree

const Main = preload("res://scripts/main.gd")
const Geo = preload("res://scripts/geometry.gd")
const Region = preload("res://scripts/region.gd")
var scene: Node2D
var checks: Array[Dictionary] = []
var samples := 0
var hits: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func record(label: String, passed: bool, details: Dictionary = {}) -> void:
	checks.append({"test": label, "passed": passed, "details": details})
	print("%s %s %s" % ["PASS" if passed else "FAIL", label, JSON.stringify(details)])

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func release_ready() -> bool:
	scene.player.drive_vector = Vector2.ZERO
	for i in 150:
		if scene.phase == "idle" and not scene.player.movement_locked:
			return true
		await ticks(1)
	return false

func walk(target: Vector2, limit := 1500) -> bool:
	scene.player.driven = true
	var point := Geo.project(target)
	for i in limit:
		if scene.phase != "idle":
			return false
		if scene.player.position.distance_to(point) < 4:
			scene.player.drive_vector = Vector2.ZERO
			await ticks(1)
			return true
		scene.player.drive_vector = (point - scene.player.position).normalized()
		await ticks(1)
		samples += 1
		for n in scene.player.get_slide_collision_count():
			var id: String = scene.player.get_slide_collision(n).get_collider().get_meta("obstacle_id", "unknown")
			if id not in hits:
				hits.append(id)
	return false

func route(label: String, points: Array) -> bool:
	hits.clear()
	var before: float = scene.player.travel_distance
	var okay := true
	for point in points:
		if not await walk(point):
			okay = false
			break
	record(label, okay and hits.is_empty(), {"contacts": hits.duplicate(), "distance_px": snappedf(scene.player.travel_distance - before, 0.1), "region": scene.region.region_id})
	return okay

func enter_and_check(label: String, long_hold: bool, axis_override := Vector2.ZERO) -> bool:
	var from_id: String = scene.region.region_id
	var target := "village" if from_id == "courtyard" else "courtyard"
	var old_region: Node2D = scene.region
	var previous_count: int = scene.transition_count
	scene.player.driven = true
	var axis: Vector2 = axis_override.normalized() if not axis_override.is_zero_approx() else (Vector2.DOWN if from_id == "courtyard" else Vector2.UP)
	scene.player.drive_vector = axis
	for i in 550:
		if scene.phase == "fade_out":
			break
		await ticks(1)
	var began: bool = scene.phase == "fade_out"
	var frozen: Vector2 = scene.player.position
	await ticks(3)
	var locked_during_fade: bool = scene.player.movement_locked and scene.player.position.distance_to(frozen) < 0.1
	var rejected_before: int = scene.rejected_requests
	for i in 30:
		scene.try_exit()
	for i in 180:
		if scene.region.region_id == target and scene.phase == "fade_in":
			break
		await ticks(1)
	var arrived: bool = scene.region.region_id == target and scene.phase == "fade_in"
	var expected: Vector2 = scene.region.arrival
	var landed: Vector2 = scene.player.position
	var facing_ok: bool = scene.player.last_direction == scene.region.arrival_facing
	var count_ok: bool = scene.transition_count == previous_count + 1
	var free: bool = scene.is_position_free(landed) and not scene.region.portal_rect.has_point(landed)
	var independent: bool = not is_instance_valid(old_region) and scene.region.scene_file_path == "res://regions/%s.tscn" % target
	scene._update_camera()
	var screen: Vector2 = scene.get_viewport_transform() * landed
	var camera_ok := Rect2(24, 140, 1232, 550).has_point(screen)
	for i in 120:
		if scene.phase == "idle":
			break
		await ticks(1)
	# The raw direction never goes neutral between entrance and this movement.
	await ticks(45 if long_hold else 18)
	var continued: float = (scene.player.position - landed).dot(axis)
	var held_safe: bool = scene.phase == "idle" and not scene.player.movement_locked and continued > (60 if long_hold else 20) and scene.transition_count == previous_count + 1 and scene.player.raw_input_vector() == axis
	scene.player.drive_vector = Vector2.ZERO
	var return_to_approach := await walk(Geo.unproject(expected))
	var okay: bool = began and locked_during_fade and arrived and facing_ok and count_ok and free and independent and held_safe and camera_ok and return_to_approach and landed.distance_to(expected) < 0.1
	record(label, okay, {"from": from_id, "to": target, "count": scene.transition_count, "arrival_error_px": landed.distance_to(expected), "free": free, "arrival_facing_correct": facing_ok, "camera_screen": str(screen), "held_continues_px": snappedf(continued, 0.1), "no_auto_bounce": held_safe, "locked_only_during_fade": locked_during_fade, "old_scene_freed": independent, "duplicate_requests_rejected": scene.rejected_requests - rejected_before})
	return okay

func quick_reverse_without_release() -> void:
	var count_before: int = scene.transition_count
	scene.player.driven = true
	scene.player.drive_vector = Vector2.DOWN
	for i in 250:
		if scene.phase == "fade_out":
			break
		await ticks(1)
	scene.player.drive_vector = Vector2.UP
	var frames := 0
	for i in 700:
		frames += 1
		if scene.transition_count == count_before + 2 and scene.region.region_id == "courtyard":
			break
		await ticks(1)
	await ticks(85)
	var okay: bool = scene.transition_count == count_before + 2 and scene.region.region_id == "courtyard" and scene.phase == "idle" and not scene.player.movement_locked and frames > 30 and scene.player.position.distance_to(scene.region.arrival) > 60
	record("immediate_reverse_during_fade_without_neutral_input", okay, {"additional_transitions": scene.transition_count - count_before, "frames_before_legitimate_return": frames, "continued_after_return_px": scene.player.position.distance_to(scene.region.arrival)})
	scene.player.drive_vector = Vector2.ZERO
	await walk(Region.COURT_ARRIVAL)

func rearm_after_waiting_inside() -> void:
	await enter_and_check("enter_village_for_rearm_edge_case", false)
	var before: int = scene.transition_count
	# Extend only this test's portal timer so normal physical walking can reach
	# its unarmed rectangle; no coordinates or movement locks are injected.
	scene.portal_armed = false
	scene.guard_elapsed = -0.8
	scene.player.drive_vector = Vector2.UP
	for i in 140:
		if scene.region.portal_rect.has_point(scene.player.position):
			break
		await ticks(1)
	scene.player.drive_vector = Vector2.ZERO
	await ticks(100)
	record("unarmed_portal_expiry_while_stopped_inside", scene.phase == "idle" and not scene.player.movement_locked and not scene.portal_armed and scene.region.portal_rect.has_point(scene.player.position) and scene.transition_count == before)
	var left := await walk(Region.VILLAGE_ARRIVAL)
	await ticks(20)
	record("physical_exit_beyond_portal_margin_rearms", left and scene.portal_armed and scene.phase == "idle" and not scene.player.movement_locked)
	await enter_and_check("return_after_portal_rearm", false)

func probe(id: String, target: Vector2) -> void:
	scene.player.driven = true
	hits.clear()
	var point := Geo.project(target)
	for i in 180:
		scene.player.drive_vector = (point - scene.player.position).normalized()
		await ticks(1)
		for n in scene.player.get_slide_collision_count():
			var found: String = scene.player.get_slide_collision(n).get_collider().get_meta("obstacle_id", "unknown")
			if found not in hits:
				hits.append(found)
	var before: Vector2 = scene.player.position
	await ticks(30)
	var stable: bool = scene.player.position.distance_to(before) < 2
	scene.player.drive_vector = Vector2.ZERO
	record("blocks_" + id, id in hits and stable and scene.player.position.distance_to(point) > 10, {"contacts": hits.duplicate(), "stable": stable, "position": str(Geo.unproject(scene.player.position))})

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	scene = Main.new()
	root.add_child(scene)
	await ticks(12)
	record("boots_in_independent_courtyard", scene.phase == "idle" and scene.region.region_id == "courtyard" and scene.region.scene_file_path == "res://regions/courtyard.tscn")
	scene.player.driven = false
	var x: float = scene.player.position.x
	Input.action_press("right")
	await ticks(25)
	Input.action_release("right")
	record("normal_movement_input", scene.player.position.x > x + 45)
	await route("walk_to_home_building", [Region.COURT_SPAWN])
	await probe("home_building", Vector2(315, 260))
	await route("walk_away_from_home_then_court_wall", [Region.COURT_SPAWN, Vector2(220, 600)])
	await probe("home_wall", Vector2(-50, 600))
	await route("walk_from_wall_to_exit_approach", [Vector2(250, 600), Vector2(510, 635), Region.COURT_ARRIVAL])
	await enter_and_check("courtyard_to_village_held_input_and_duplicate_guard", true)
	await route("village_normal_street_route", [Vector2(500, 500), Vector2(800, 600), Vector2(1200, 700)])
	await route("approach_village_building", [Vector2(800, 600), Vector2(760, 480)])
	await probe("village_building", Vector2(760, 330))
	await route("approach_short_wall", [Vector2(760, 480), Vector2(800, 600), Vector2(1100, 600)])
	await probe("short_wall", Vector2(1100, 400))
	await route("approach_river", [Vector2(1100, 600), Vector2(800, 800)])
	await probe("river", Vector2(800, 1100))
	await route("walk_back_to_village_exit_approach", [Vector2(800, 800), Vector2(800, 600), Vector2(500, 500), Region.VILLAGE_ARRIVAL])
	await enter_and_check("village_to_courtyard_held_input_and_duplicate_guard", true)
	record("return_is_at_corresponding_gate_not_initial_spawn", scene.player.position.distance_to(Geo.project(Region.COURT_ARRIVAL)) < 6 and scene.player.position.distance_to(Geo.project(Region.COURT_SPAWN)) > 200)
	# Repeated real input crossings; no coordinate injection is used by this runner.
	for i in 8:
		await enter_and_check("repeated_crossing_%02d" % i, false)
	await quick_reverse_without_release()
	await enter_and_check("diagonal_held_exit_continues", true, Vector2(-1, 1))
	await enter_and_check("diagonal_held_return_continues", true, Vector2(1, -1))
	await rearm_after_waiting_inside()
	await ticks(35)
	record("stopped_at_safe_arrival_rearms_without_key_release_rule", scene.portal_armed and not scene.player.movement_locked and scene.phase == "idle")
	await route("leave_home_arrival_after_repeated_return", [Vector2(600, 650), Vector2(510, 635), Vector2(340, 480), Region.COURT_SPAWN])
	key(KEY_R)
	await ticks(12)
	record("reset_returns_to_courtyard_start", scene.region.region_id == "courtyard" and scene.phase == "idle" and scene.player.position.distance_to(Geo.project(Region.COURT_SPAWN)) < 0.1)
	await route("reset_then_walk_to_exit", Region.COURT_EXIT_PATH)
	var before_reset: int = scene.transition_count
	scene.player.drive_vector = Vector2.DOWN
	for i in 150:
		if scene.phase == "fade_out":
			break
		await ticks(1)
	key(KEY_R)
	await ticks(100)
	record("reset_during_fade_cancels_queued_swap", scene.region.region_id == "courtyard" and scene.phase == "idle" and scene.transition_count == before_reset and scene.player.position.distance_to(Geo.project(Region.COURT_SPAWN)) < 0.1)
	# A held InputMap action continues after reset; only scene replacement locks it.
	Input.action_press("down")
	key(KEY_R)
	await ticks(45)
	record("reset_with_held_action_continues_moving", scene.phase == "idle" and not scene.player.movement_locked and scene.player.position.distance_to(Geo.project(Region.COURT_SPAWN)) > 60 and scene.is_position_free(scene.player.position))
	Input.action_release("down")
	await ticks(12)
	await route("walk_exit_after_held_reset", Region.COURT_EXIT_PATH)
	await enter_and_check("transition_after_reset_still_works", false)
	await enter_and_check("return_after_reset_still_works", false)
	var z: float = scene.camera.zoom.x
	key(KEY_EQUAL)
	record("zoom_key", scene.camera.zoom.x > z)
	key(KEY_TAB)
	record("current_region_overview", scene.overview and scene.camera.zoom.x < z)
	key(KEY_TAB)
	key(KEY_F1)
	record("collision_debug_key", scene.show_collisions and scene.region.show_collisions)
	var actual_regions := 0
	for child in scene.get_children():
		if child.get_script() == Region:
			actual_regions += 1
	record("only_one_of_two_actual_region_scenes_loaded", actual_regions == 1 and scene.MAPS.size() == 2)
	var log_valid := true
	for entry in scene.arrival_log:
		log_valid = log_valid and entry.old_instance != entry.new_instance and entry.scene in ["res://regions/courtyard.tscn", "res://regions/village.tscn"]
	record("arrival_history_has_distinct_scene_instances", log_valid and scene.arrival_log.size() == scene.transition_count, {"transitions": scene.transition_count})
	var passed := true
	for check in checks:
		passed = passed and check.passed
	var hashes := {}
	for path in ["project.godot", "main.tscn", "regions/courtyard.tscn", "regions/village.tscn", "scripts/main.gd", "scripts/region.gd", "scripts/actor.gd", "scripts/geometry.gd", "scripts/prop.gd", "scripts/tree.gd", "tests/run_tests.gd"]:
		hashes[path] = FileAccess.get_sha256("res://" + path)
	var result := {"prototype": "V3 continuous held input", "engine": Engine.get_version_info().string, "passed": passed, "checks": checks, "source_sha256": hashes, "transitions_completed": scene.transition_count, "arrival_log": scene.arrival_log, "physics_path_samples": samples, "method": "Final V3 scenes, held movement continues after fade, entrance-only cooldown and physical exit rearming, no coordinate teleporting; GUI not represented by this result"}
	var output := FileAccess.open("res://evidence/behavior-tests.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(result, "  "))
	output.close()
	print("V3 RESULT: %s (%d checks, %d transitions)" % ["PASS" if passed else "FAIL", checks.size(), scene.transition_count])
	quit(0 if passed else 1)
