extends SceneTree

const Main = preload("res://scripts/main.gd")
const L = preload("res://scripts/layout.gd")
const Geo = preload("res://scripts/geometry.gd")
var scene: Node2D
var checks: Array[Dictionary] = []
var contacts: Array[String] = []
var samples := 0

func _initialize() -> void:
	_run.call_deferred()

func record(label: String, passed: bool, details: Dictionary = {}) -> void:
	checks.append({"test": label, "passed": passed, "details": details})
	print("%s %s %s" % ["PASS" if passed else "FAIL", label, JSON.stringify(details)])

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func move_to(target: Vector2, max_ticks := 1400) -> bool:
	var destination := Geo.project(target)
	for i in max_ticks:
		if scene.player.position.distance_to(destination) < 4:
			scene.player.drive_vector = Vector2.ZERO
			await ticks(1)
			return true
		scene.player.drive_vector = (destination - scene.player.position).normalized()
		await ticks(1)
		samples += 1
		for n in scene.player.get_slide_collision_count():
			var id: String = scene.player.get_slide_collision(n).get_collider().get_meta("obstacle_id", "unknown")
			if id not in contacts:
				contacts.append(id)
	scene.player.drive_vector = Vector2.ZERO
	return false

func route(label: String, points: Array) -> void:
	scene.player.reset_to(Geo.project(points[0]))
	scene.player.driven = true
	contacts.clear()
	samples = 0
	await ticks(2)
	var reached := true
	var failed_point := -1
	for i in range(1, points.size()):
		if not await move_to(points[i]):
			reached = false
			failed_point = i
			break
	var distance: float = scene.player.travel_distance
	record(label, reached and contacts.is_empty(), {"waypoints": points.size(), "failed_point": failed_point, "physics_samples": samples, "contacts": contacts.duplicate(), "distance_px": snappedf(distance, 0.1), "seconds_at_155px_s": snappedf(distance / 155.0, 0.01), "end_ground": str(Geo.unproject(scene.player.position))})

func probe(id: String, start: Vector2, target: Vector2) -> void:
	scene.player.reset_to(Geo.project(start))
	scene.player.driven = true
	contacts.clear()
	await ticks(2)
	var reached := await move_to(target, 220)
	var before: Vector2 = scene.player.position
	await move_to(target, 30)
	var stable: bool = before.distance_to(scene.player.position) < 2
	record("blocks_" + id, not reached and id in contacts and stable, {"hits": contacts.duplicate(), "stable": stable, "stopped_ground": str(Geo.unproject(scene.player.position))})

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	scene = Main.new()
	root.add_child(scene)
	await ticks(3)
	var village := L.VILLAGE_ROUTE.duplicate()
	for i in range(L.VILLAGE_ROUTE.size() - 2, -1, -1):
		village.append(L.VILLAGE_ROUTE[i])
	await route("V2_home_grand_market_round_trip", village)
	await route("V2_home_farm_animal_round_trip", L.PRODUCTION_ROUTE)
	# Two-way crossing with shoulder lanes: actual collisions, not a navigation graph.
	for gate in [{"id": "main", "p": L.HOME_GATE, "vertical": false}, {"id": "production", "p": L.PRODUCTION_GATE, "vertical": true}, {"id": "grand", "p": L.GRAND_GATE, "vertical": false}, {"id": "animal", "p": L.ANIMAL_GATE, "vertical": true}]:
		for offset in [-20, 0, 20]:
			var across := Vector2(75, 0) if gate.vertical else Vector2(0, 75)
			var shoulder := Vector2(0, offset) if gate.vertical else Vector2(offset, 0)
			var a: Vector2 = gate.p + shoulder - across
			var b: Vector2 = gate.p + shoulder + across
			await route("gate_%s_lane_%d_both_ways" % [gate.id, offset], [a, b, a])
	await probe("home_building", Vector2(315, 390), Vector2(315, 260))
	await probe("grand_building", Vector2(1615, 545), Vector2(1615, 430))
	await probe("home_wall", Vector2(340, 710), Vector2(340, 880))
	await probe("grand_wall", Vector2(1730, 600), Vector2(1900, 600))
	await probe("animal_fence", Vector2(1100, 640), Vector2(1100, 450))
	await probe("river", Vector2(1300, 1100), Vector2(1300, 1400))
	await probe("stall_west", Vector2(2150, 1030), Vector2(2150, 930))
	await route("house_reserve_dashes_walkable", [Vector2(550, 360), Vector2(550, 265), Vector2(730, 265)])
	await route("yard_reserve_access_and_dashes_walkable", [Vector2(615, 880), Vector2(500, 900), Vector2(50, 900), Vector2(-80, 750), Vector2(-80, 450), Vector2(-220, 450)])
	await route("farm_unlock_reserve_dashes_walkable", [Vector2(1120, 340), Vector2(1100, 165), Vector2(1100, 80), Vector2(1100, -60)])
	await route("interfaces_reachable_without_map_switch", [Vector2(2270, 1075), Vector2(2500, 1120), Vector2(2670, 1120), L.WATER_INTERFACE, Vector2(2670, 1120), Vector2(2590, 1120), Vector2(2670, 870), L.WORKSHOP_INTERFACE])
	await route("walk_behind_house", [L.SPAWN, Vector2(165, 390), Vector2(165, 170), Vector2(315, 170)])
	await process_frame
	await process_frame
	record("V2_roof_fades_on_actual_walkable_back_path", scene.props[0].ghosted)
	var independent := true
	for poly in [L.FARM, L.ANIMAL_YARD]:
		independent = independent and Geometry2D.intersect_polygons(Geo.points(poly), Geo.points(L.HOME_YARD)).is_empty()
	record("production_zones_outside_living_courtyard", independent)
	scene.reset_player()
	var before: Vector2 = scene.player.position
	Input.action_press("right")
	await ticks(30)
	Input.action_release("right")
	record("V2_movement_input", scene.player.position.x > before.x + 60)
	key(KEY_R)
	record("V2_reset", scene.player.position.distance_to(Geo.project(L.SPAWN)) < 0.1 and not scene.demo_running and scene.player.velocity == Vector2.ZERO)
	var z: float = scene.camera.zoom.x
	key(KEY_EQUAL)
	record("V2_zoom", scene.camera.zoom.x > z)
	key(KEY_TAB)
	record("V2_global_overview", scene.camera_mode == "map" and scene.camera.zoom.x < z)
	key(KEY_F3)
	record("V2_homestead_overview", scene.camera_mode == "home" and scene.camera.zoom.x < z)
	key(KEY_F3)
	key(KEY_F1)
	record("V2_collision_overlay", scene.show_collisions)
	for point in [L.SPAWN, Vector2(1120, 340), Vector2(1100, 655), Vector2(1615, 545), Vector2(2270, 1075), Vector2(1300, 1100)]:
		scene.player.position = Geo.project(point)
		scene._update_camera()
		scene.camera.force_update_scroll()
		var screen_point: Vector2 = scene.get_viewport_transform() * scene.player.position
		record("V2_follow_camera_" + str(point), Rect2(25, 145, 1230, 560).has_point(screen_point), {"screen": str(screen_point)})
	key(KEY_F2)
	for i in 9500:
		if not scene.demo_running:
			break
		await ticks(1)
	record("V2_delivered_F2_full_round_trip", not scene.demo_running and scene.message == "V2 完整往返演示完成" and scene.player.position.distance_to(Geo.project(L.SPAWN)) < 6, {"distance_px": scene.player.travel_distance})
	key(KEY_F2)
	Input.action_press("left")
	await ticks(2)
	Input.action_release("left")
	record("V2_demo_manual_takeover", not scene.demo_running and not scene.player.driven)
	var passed := true
	for check in checks:
		passed = passed and check.passed
	var hashes := {}
	for path in ["project.godot", "main.tscn", "scripts/main.gd", "scripts/layout.gd", "scripts/geometry.gd", "scripts/actor.gd", "scripts/prop.gd", "scripts/tree.gd", "tests/run_tests.gd"]:
		hashes[path] = FileAccess.get_sha256("res://" + path)
	var result := {"prototype": "V2 homestead space candidate", "engine": Engine.get_version_info().string, "passed": passed, "checks": checks, "source_sha256": hashes, "method": "Final V2 scene, continuous CharacterBody2D physics; no reuse of V1 test results"}
	var output := FileAccess.open("res://evidence/behavior-tests.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(result, "  "))
	output.close()
	print("V2 RESULT: %s (%d checks)" % ["PASS" if passed else "FAIL", checks.size()])
	quit(0 if passed else 1)
