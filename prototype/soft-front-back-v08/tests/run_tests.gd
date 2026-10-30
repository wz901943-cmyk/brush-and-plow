extends SceneTree

const Main = preload("res://scripts/main.gd")
const Geo = preload("res://scripts/geometry.gd")
const Region = preload("res://scripts/region.gd")
var scene: Node2D
var checks: Array[Dictionary] = []
var path_samples := 0

func _initialize() -> void:
	_run.call_deferred()

func record(label: String, okay: bool, details: Dictionary = {}) -> void:
	checks.append({"test": label, "passed": okay, "details": details})
	print("%s %s %s" % ["PASS" if okay else "FAIL", label, JSON.stringify(details)])

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func ready() -> bool:
	for i in 180:
		if scene.phase == "idle" and not scene.player.movement_locked:
			return true
		await ticks(1)
	return false

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_key_input(event)
	await ticks(3)

func walk(point: Vector2) -> bool:
	scene.player.driven = true
	var goal := Geo.project(point)
	for i in 1000:
		if scene.phase != "idle":
			return false
		if scene.player.position.distance_to(goal) < 3:
			scene.player.drive_vector = Vector2.ZERO
			await ticks(2)
			return true
		scene.player.drive_vector = (goal - scene.player.position).normalized()
		await ticks(1)
		path_samples += 1
	return false

func route(label: String, points: Array) -> void:
	var okay := true
	for p in points:
		okay = (await walk(p)) and okay
	record(label, okay)

func hover(world: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = scene.get_viewport_transform() * world
	Input.parse_input_event(event)
	await ticks(2)

func click(world: Vector2, button := MOUSE_BUTTON_LEFT, finish_action := true) -> void:
	await hover(world)
	var event := InputEventMouseButton.new()
	event.position = scene.get_viewport_transform() * world
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await ticks(2)
	if finish_action:
		for i in 90:
			if scene.watering_age < 0:
				break
			await ticks(1)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await ticks(2)

func crossing(label: String, axis_override := Vector2.ZERO) -> void:
	var from_id: String = scene.region.region_id
	var destination := "farm" if from_id == "courtyard" else "courtyard"
	var before: int = scene.transition_count
	var old: Node = scene.region
	var axis := axis_override if axis_override != Vector2.ZERO else (Vector2.DOWN if from_id == "courtyard" else Vector2.UP)
	scene.player.driven = true
	scene.player.drive_vector = axis.normalized()
	for i in 350:
		if scene.phase == "fade_out":
			break
		await ticks(1)
	var frozen: Vector2 = scene.player.position
	var successes: int = scene.water_successes
	await click(scene.player.position)
	var busy: bool = scene.last_action == "busy" and scene.water_successes == successes
	for i in 10:
		scene.try_exit()
	var locked: bool = scene.player.movement_locked and not scene.player.walking and scene.player.position.distance_to(frozen) < 0.1
	for i in 180:
		if scene.region.region_id == destination and scene.phase == "fade_in":
			break
		await ticks(1)
	var landed: Vector2 = scene.player.position
	var free: bool = scene.is_position_free(landed) and not scene.region.portal_rect.has_point(landed)
	var facing: bool = scene.player.last_direction == scene.region.arrival_facing
	var correct: bool = landed.distance_to(scene.region.arrival) < 0.1
	await ready()
	await ticks(35)
	var continued: float = (scene.player.position - landed).dot(axis.normalized())
	var screen: Vector2 = scene.get_viewport_transform() * scene.player.position
	var okay: bool = scene.region.region_id == destination and scene.transition_count == before + 1 and scene.phase == "idle" and not scene.player.movement_locked and continued > 50 and free and correct and facing and locked and busy and not is_instance_valid(old) and Rect2(15, 115, 1250, 580).has_point(screen)
	scene.player.drive_vector = Vector2.ZERO
	record(label, okay, {"count": scene.transition_count, "to": destination, "held_continues_px": continued, "free_arrival": free, "input_during_fade_rejected": busy, "arrival_facing": facing, "old_scene_freed": not is_instance_valid(old)})
	await walk(Region.FARM_ARRIVAL if destination == "farm" else Region.COURT_ARRIVAL)

func probe(id: String, target: Vector2) -> void:
	var contacts: Array[String] = []
	scene.player.driven = true
	for i in 180:
		scene.player.drive_vector = (Geo.project(target) - scene.player.position).normalized()
		await ticks(1)
		for n in scene.player.get_slide_collision_count():
			var found: String = scene.player.get_slide_collision(n).get_collider().get_meta("obstacle_id", "unknown")
			if found not in contacts:
				contacts.append(found)
	var p: Vector2 = scene.player.position
	await ticks(30)
	var stable: bool = scene.player.position.distance_to(p) < 2
	scene.player.drive_vector = Vector2.ZERO
	record("blocks_" + id, id in contacts and stable and not scene.player.walking, {"contacts": contacts, "stable": stable, "walking_while_blocked": scene.player.walking, "actual_speed": scene.player.actual_speed, "actual_move": scene.player.actual_move})

func direction_checks() -> void:
	var player: CharacterBody2D = scene.player
	var origin: Vector2 = player.position
	var shape: CollisionShape2D = player.get_child(0)
	var collider_id := shape.get_instance_id()
	player.movement_locked = true
	var all_heights := true
	var all_anchors := true
	var fixed_body := true
	var fixed_collider := true
	var sole_midpoints := true
	var bounds: Dictionary = {}
	for direction: String in ["down", "up", "left", "right"]:
		player.last_direction = {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}[direction]
		await ticks(3)
		var info: Dictionary = player.sample_info()
		all_heights = all_heights and absf(player.get_visual_rect_world().size.y - 72) < 0.001
		all_anchors = all_anchors and info.anchor_error < 0.001 and info.direction == direction
		fixed_body = fixed_body and player.position.distance_to(origin) < 0.001
		fixed_collider = fixed_collider and shape.get_instance_id() == collider_id and shape.position == Vector2.ZERO and shape.shape.radius == 9 and player.scale == Vector2.ONE
		var soles: Array = info.sole_offsets
		sole_midpoints = sole_midpoints and (Vector2(soles[0][0], soles[0][1]) + Vector2(soles[1][0], soles[1][1])).length() < 0.001
		bounds[direction] = {"scale": info.scale, "visual_top": info.visual_top, "sole_offsets": soles}
	record("all_four_cardinal_regions_normalize_to_72", all_heights, bounds)
	record("all_four_feet_anchors_map_to_physics_origin", all_anchors and sole_midpoints)
	record("fixed_position_turns_do_not_move_ground_or_collider", fixed_body and fixed_collider)
	player.movement_locked = false
	for item: Array in [["down", "down"], ["up", "up"], ["left", "left"], ["right", "right"]]:
		Input.action_press(item[0])
		await ticks(5)
		Input.action_release(item[0])
		await ticks(7)
		record("movement_and_idle_keep_" + item[1], player.facing == item[1] and player.velocity == Vector2.ZERO)
	var stable := true
	Input.action_press("left")
	Input.action_press("up")
	for i in 15:
		await ticks(1)
		stable = stable and player.facing == "up"
	Input.action_release("left")
	Input.action_release("up")
	await ticks(5)
	record("diagonal_vertical_tie_stable_and_idle_persists", stable and player.facing == "up")
	var rapid := true
	for direction: String in ["right", "left", "down", "up", "left", "right"]:
		Input.action_press(direction)
		await ticks(3)
		rapid = rapid and player.facing == direction
		Input.action_release(direction)
		await ticks(2)
	record("rapid_native_inputmap_turns_choose_correct_cardinal", rapid)
	await key(KEY_R)
	await ready()

func walk_animation_checks() -> void:
	var player: CharacterBody2D = scene.player
	var source_hashes := true
	for direction: String in ["down", "up"]:
		for item: Dictionary in player.walk_definition.directions[direction].frames:
			source_hashes = source_hashes and FileAccess.get_sha256("res://assets/walk-soft/" + item.file) == item.sha256
	record("all_twelve_soft_source_frames_byte_identical", source_hashes)
	record("original_common_direction_scales_and_pivots", player.walk_definition.directions.down.scale_selected_preview == 1 and player.walk_definition.directions.up.scale_selected_preview == 1 and player.walk_definition.directions.down.constant_pivot_px == [150.0, 485.0] and player.walk_definition.directions.up.constant_pivot_px == [150.0, 485.0])
	player.driven = true
	for direction: String in ["down", "up"]:
		player.drive_vector = Vector2.DOWN if direction == "down" else Vector2.UP
		var origin: Vector2 = player.position
		var seen: Array[int] = []
		var sequence: Array[int] = []
		var consistent := true
		for i in 105:
			await ticks(1)
			if player.walking:
				if player.walk_frame not in seen:
					seen.append(player.walk_frame)
				if sequence.is_empty() or sequence[-1] != player.walk_frame:
					sequence.append(player.walk_frame)
				consistent = consistent and player.sprite.position.distance_to(-player.WALK_ANCHOR * player.WALK_SCALE) < 0.001 and player.sprite.scale.distance_to(Vector2.ONE * player.WALK_SCALE) < 0.001 and player.sample_info().anchor_error < 0.001 and player.facing == direction
		var ordered := sequence.size() >= 10
		for i in range(1, sequence.size()):
			ordered = ordered and sequence[i] == (sequence[i - 1] + 1) % 6
		record(direction + "_motion_cycles_all_six_in_selected_order", seen.size() == 6 and ordered, {"sequence": sequence})
		record(direction + "_single_scale_and_anchor_for_entire_cycle", consistent and absf(player.WALK_SCALE - 72.0 / 484.0) < 0.00001)
		record(direction + "_unchanged_move_speed_and_original_cycle", player.position.distance_to(origin) > 250 and player.SPEED == 155 and absf(player.walk_cycle - 0.760) < 0.001, {"travel": player.position.distance_to(origin), "cycle_distance": player.SPEED * player.walk_cycle})
		player.drive_vector = Vector2.ZERO
		await ticks(3)
		record(direction + "_stop_restores_existing_static_pose", not player.walking and player.walk_frame == -1 and player.sprite.texture == player.TEXTURE and player.facing == direction)
	for item: Array in [[Vector2.LEFT, "left"], [Vector2.RIGHT, "right"]]:
		player.drive_vector = item[0]
		await ticks(5)
		record("side_direction_remains_static_" + item[1], not player.walking and player.facing == item[1] and player.sprite.texture == player.TEXTURE)
	for direction: String in ["down", "up"]:
		player.drive_vector = Vector2(1, 1) if direction == "down" else Vector2(-1, -1)
		await ticks(10)
		record(direction + "_diagonal_uses_vertical_walk", player.walking and player.facing == direction)
	player.drive_vector = Vector2.RIGHT
	await ticks(3)
	record("turn_to_side_stops_walk_immediately", not player.walking and player.facing == "right")
	player.drive_vector = Vector2.DOWN
	await ticks(4)
	player.drive_vector = Vector2.UP
	await ticks(2)
	record("front_to_back_turn_selects_new_set_cleanly", player.walking and player.facing == "up" and player.walk_age < 0.06)
	player.movement_locked = true
	var frozen: Vector2 = player.position
	await ticks(8)
	record("locked_movement_does_not_walk_in_place", not player.walking and player.position.distance_to(frozen) < 0.001)
	player.movement_locked = false
	player.drive_vector = Vector2.ZERO
	await key(KEY_R)
	await ready()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	scene = Main.new()
	root.add_child(scene)
	await ticks(12)
	record("starts_home_dry_patch_no_tool", scene.region.region_id == "courtyard" and not scene.can_equipped and scene.wet_tiles.count(true) == 0 and scene.MAPS.size() == 2)
	record("original_heroine_png_hash", FileAccess.get_sha256("res://assets/heroine/lu-zhiqing-four-directions-v0.3.png") == "b4b112fa8ffe2442b5be26d99d6262d2593addc0e24dbe8ce7daf3ed906796a6")
	record("heroine_texture_original_canvas", scene.player.sprite.texture.get_width() == 2100 and scene.player.sprite.texture.get_height() == 749)
	record("visible_size_uses_alpha_silhouette", absf(scene.player.get_visual_rect_world().size.y - 72) < 0.001 and scene.player.art_scale < 0.11)
	record("original_canvas_foot_anchor_maps_to_body_origin", scene.player.sprite.to_global(scene.player.foot_anchor).distance_to(scene.player.global_position) < 0.001)
	record("static_image_not_rotated_or_mirrored", scene.player.sprite.rotation == 0 and not scene.player.sprite.flip_h and not scene.player.sprite.flip_v and scene.player.sample_info().walk_animation and not scene.player.walking)
	var foot_shape: CollisionShape2D = scene.player.get_child(0)
	record("only_feet_define_actor_collision", foot_shape.shape is CircleShape2D and foot_shape.shape.radius == 9 and foot_shape.position == Vector2.ZERO and scene.player.scale == Vector2.ONE)
	await direction_checks()
	await walk_animation_checks()
	var expected_audio := "procedural-fallback" if "--procedural-water-audio" in OS.get_cmdline_user_args() else "selected-04"
	record("requested_audio_profile_loaded", scene.audio_profile == expected_audio)
	record("watering_stream_single_voice_no_loop", scene.water_sound.max_polyphony == 1 and scene.water_sound.stream.loop_mode == AudioStreamWAV.LOOP_DISABLED)
	if expected_audio == "selected-04":
		record("selected04_clip_resource_and_duration", scene.water_sound.stream.resource_path == "res://assets/audio/watering-04-trial-v01.wav" and absf(scene.water_sound.stream.get_length() - 0.70) < 0.001)
	await key(KEY_E)
	record("no_pickup_from_home", not scene.can_equipped and scene.pickup_count == 0)
	var initial: Vector2 = scene.player.position
	Input.action_press("right")
	await ticks(25)
	Input.action_release("right")
	record("normal_InputMap_movement", scene.player.position.x > initial.x + 45)
	await key(KEY_R)
	await ready()
	await probe("home_building", Vector2(315, 260))
	await route("static_heroine_front_of_house", [Region.COURT_SPAWN])
	record("front_of_house_draws_heroine_in_front", not scene.region.props[0].ghosted and scene.player.position.y > scene.region.props[0].position.y)
	await route("static_heroine_walks_behind_house", [Vector2(155, 390), Vector2(155, 170), Vector2(315, 170)])
	record("roof_fades_for_full_heroine_silhouette", scene.region.props[0].ghosted and scene.region.sorted.y_sort_enabled and scene.player.position.y < scene.region.props[0].position.y)
	await route("static_heroine_returns_in_front", [Vector2(155, 170), Vector2(155, 390), Region.COURT_SPAWN])
	record("feet_free_when_visible_body_overlaps_house", scene.is_position_free(scene.player.position) and not scene.region.props[0].ghosted and scene.player.get_visual_rect_world().position.y < 300)
	await route("walk_away_from_home", [Region.COURT_SPAWN, Vector2(220, 600)])
	await probe("home_wall", Vector2(-50, 600))
	await route("home_to_farm_gate", [Vector2(250, 600), Vector2(510, 635), Region.COURT_ARRIVAL])
	await crossing("held_home_to_farm")
	await click(scene.region.tile_center(0))
	record("tile_click_without_tool_rejected", scene.last_action == "no_tool" and scene.water_successes == 0 and scene.water_sound_count == 0)
	await key(KEY_E)
	record("E_outside_pickup_range_rejected", not scene.can_equipped and scene.last_action == "pickup_far")
	await route("walk_to_can_near_farm_entry", [Region.CAN_POINT])
	await key(KEY_E)
	record("E_picks_and_equips_once", scene.can_equipped and scene.player.can_equipped and scene.pickup_count == 1)
	for i in 5:
		await key(KEY_E)
	record("duplicate_pickup_idempotent", scene.pickup_count == 1 and scene.last_action == "already_equipped")
	var stationary: Vector2 = scene.player.position
	await click(scene.region.tile_center(0))
	await ticks(30)
	record("far_click_hint_no_water_no_auto_walk", scene.last_action == "far" and scene.hint.contains("靠近") and scene.water_successes == 0 and scene.water_sound_count == 0 and scene.player.position.distance_to(stationary) < 0.1)
	await click(Geo.project(Vector2(400, 500)))
	record("invalid_ground_target_no_effect", scene.last_action == "invalid" and scene.water_successes == 0)
	await route("walk_near_first_tile", [Vector2(480, 530)])
	await hover(scene.region.tile_center(0))
	record("mouse_highlight_matches_tile", scene.region.target_tile == 0)
	await click(scene.region.tile_center(0), MOUSE_BUTTON_LEFT, false)
	record("tilt_starts_before_soil_changes", scene.watering_age >= 0 and not scene.wet_tiles[0] and scene.player.can_pose().angle > 0 and not scene.player.movement_locked)
	await click(scene.region.tile_center(3), MOUSE_BUTTON_LEFT, false)
	record("nearby_click_during_pour_is_not_queued", scene.watering_tile == 0 and scene.water_successes == 0 and scene.last_action == "pouring")
	await ticks(5)
	record("pour_has_tilt_and_sound_before_first_landing", scene.player.can_pose().angle > 0.7 and scene.water_sound_count == 1 and not scene.wet_tiles[0])
	var during_pour: Vector2 = scene.player.position
	scene.player.drive_vector = Vector2.LEFT
	await ticks(4)
	scene.player.drive_vector = Vector2.ZERO
	record("ordinary_physical_movement_remains_available_during_pour", scene.player.position.distance_to(during_pour) > 5 and not scene.player.movement_locked)
	await ticks(6)
	record("first_drop_landing_commits_only_original_tile", scene.wet_tiles[0] and not scene.wet_tiles[1] and not scene.wet_tiles[3] and scene.water_successes == 1)
	await ticks(45)
	record("pour_recovers_upright_without_locking_movement", scene.watering_age < 0 and scene.player.can_pose().angle == 0 and not scene.player.movement_locked)
	record("left_click_wets_only_selected_tile", scene.wet_tiles[0] and scene.wet_tiles.count(true) == 1 and scene.water_successes == 1 and scene.water_sound_count == 1)
	record("watering_clip_fits_action_window", scene.water_sound.stream is AudioStreamWAV and absf(scene.water_sound.stream.get_length() - 0.70) < 0.001 and scene.POUR_START + scene.water_sound.stream.get_length() < scene.POUR_DURATION)
	for i in 10:
		await click(scene.region.tile_center(0))
	record("repeated_clicks_wet_tile_no_extra_sound_or_work", scene.water_successes == 1 and scene.water_sound_count == 1 and scene.wet_tiles.count(true) == 1 and scene.last_action == "already_wet")
	await click(scene.region.tile_center(1), MOUSE_BUTTON_RIGHT)
	record("right_button_does_not_water", scene.water_successes == 1)
	var ui := InputEventMouseButton.new()
	ui.position = Vector2(640, 60)
	ui.button_index = MOUSE_BUTTON_LEFT
	ui.pressed = true
	Input.parse_input_event(ui)
	await ticks(3)
	record("HUD_click_ignored_as_target", scene.last_action == "invalid" and scene.water_successes == 1)
	ui.pressed = false
	Input.parse_input_event(ui)
	var saved: int = scene.water_successes
	var p: Vector2 = scene.region.tile_center(4)
	await key(KEY_EQUAL)
	await hover(p)
	record("aim_after_zoom_uses_world_transform", scene.region.target_tile == 4 and scene.camera.zoom.x > 1.1)
	await key(KEY_TAB)
	await hover(p)
	record("aim_after_overview_uses_world_transform", scene.overview and scene.region.target_tile == 4)
	await key(KEY_TAB)
	await key(KEY_MINUS)
	var edge: Vector2 = Geo.project(Region.PLOT.end + Vector2(0.1, 0.1))
	record("outside_plot_edge_has_no_tile", scene.region.tile_at(edge) == -1)
	# Leave while five tiles are still dry: completion must never gate the exit.
	await route("depart_with_only_one_tile_cared_for", [Vector2(400, 550), Region.CAN_POINT, Region.FARM_ARRIVAL])
	await crossing("partial_care_can_leave_without_completion")
	record("partial_care_exact_mixed_state_at_home", scene.can_equipped and scene.wet_tiles == [true, false, false, false, false, false] and scene.water_successes == 1)
	await crossing("partial_care_reenter_farm")
	record("partial_care_exact_mixed_state_after_return", scene.can_equipped and scene.wet_tiles == [true, false, false, false, false, false] and scene.pickup_count == 1)
	for i in 6:
		await walk(scene.region.tile_ground(i) + Vector2(0, 65))
		await click(scene.region.tile_center(i))
	record("all_placeholder_tiles_individually_reachable", scene.wet_tiles.count(true) == 6 and scene.water_successes == 6 and scene.water_sound_count == 6 and saved == 1)
	await route("approach_farm_shed", [Vector2(760, 600), Vector2(760, 430)])
	await probe("farm_shed", Vector2(900, 290))
	await route("approach_farm_fence", [Vector2(760, 600), Vector2(500, 780)])
	await probe("farm_boundary", Vector2(500, 1050))
	await route("free_departure_without_harvest", [Vector2(500, 680), Vector2(400, 550), Region.CAN_POINT, Region.FARM_ARRIVAL])
	await crossing("held_return_home")
	record("tool_and_plots_persist_in_home", scene.can_equipped and scene.wet_tiles.count(true) == 6 and scene.pickup_count == 1 and scene.player.can_equipped)
	await crossing("held_reenter_farm")
	record("recreated_farm_retains_session_state", scene.can_equipped and scene.wet_tiles.count(true) == 6 and scene.region.scene_file_path == "res://regions/farm.tscn")
	for i in 4:
		await crossing("repeat_exit_without_release_%d" % i)
	await key(KEY_R)
	await ready()
	record("R_recovers_home_preserves_care", scene.region.region_id == "courtyard" and scene.player.position.distance_to(Geo.project(Region.COURT_SPAWN)) < 0.1 and scene.can_equipped and scene.wet_tiles.count(true) == 6)
	await route("return_to_gate_after_R", Region.COURT_PATH)
	scene.player.drive_vector = Vector2.DOWN
	for i in 150:
		if scene.phase == "fade_out":
			break
		await ticks(1)
	var transitions: int = scene.transition_count
	await key(KEY_F5)
	await ticks(90)
	record("F5_cancels_transition_and_clears_session", scene.phase == "idle" and scene.region.region_id == "courtyard" and scene.transition_count == transitions and not scene.can_equipped and scene.wet_tiles.count(true) == 0 and scene.pickup_count == 0 and scene.water_sound_count == 0)
	Input.action_press("down")
	await key(KEY_R)
	await ticks(40)
	Input.action_release("down")
	record("held_movement_survives_R", scene.phase == "idle" and not scene.player.movement_locked and scene.player.position.distance_to(Geo.project(Region.COURT_SPAWN)) > 65)
	await route("restart_home_to_farm_path", Region.COURT_PATH)
	await crossing("new_session_transition_still_works")
	await key(KEY_F1)
	record("debug_collision_toggle", scene.show_collisions and scene.region.show_collisions)
	record("two_candidate_regions_six_session_tiles", scene.wet_tiles.size() == 6 and scene.MAPS.keys().size() == 2)
	await walk(Region.CAN_POINT)
	await key(KEY_E)
	await walk(Vector2(480, 530))
	await click(scene.region.tile_center(0), MOUSE_BUTTON_LEFT, false)
	await key(KEY_R)
	await ticks(70)
	record("R_before_landing_cancels_delayed_wet_state", scene.region.region_id == "courtyard" and scene.wet_tiles.count(true) == 0 and scene.water_successes == 0 and scene.watering_age < 0)
	record("cancelled_action_has_no_residual_playback", not scene.water_sound.playing)
	var transition_total: int = scene.transition_count
	scene.free()
	scene = Main.new()
	root.add_child(scene)
	await ticks(10)
	record("fresh_scene_starts_new_unsaved_session", not scene.can_equipped and scene.wet_tiles.count(true) == 0 and scene.region.region_id == "courtyard")
	var hashes := {}
	for path in ["project.godot", "main.tscn", "regions/courtyard.tscn", "regions/farm.tscn", "assets/audio/watering-04-trial-v01.wav", "assets/heroine/lu-zhiqing-four-directions-v0.3.png", "assets/heroine/directions.json", "assets/walk-soft/animation.json", "assets/walk-soft/down/frame-00.png", "assets/walk-soft/down/frame-01.png", "assets/walk-soft/down/frame-02.png", "assets/walk-soft/down/frame-03.png", "assets/walk-soft/down/frame-04.png", "assets/walk-soft/down/frame-05.png", "assets/walk-soft/up/frame-00.png", "assets/walk-soft/up/frame-01.png", "assets/walk-soft/up/frame-02.png", "assets/walk-soft/up/frame-03.png", "assets/walk-soft/up/frame-04.png", "assets/walk-soft/up/frame-05.png", "scripts/main.gd", "scripts/region.gd", "scripts/actor.gd", "scripts/water_audio.gd", "scripts/geometry.gd", "scripts/prop.gd", "scripts/tree.gd", "tests/run_tests.gd", "tools/run.ps1", "launch.cmd"]:
		hashes[path] = FileAccess.get_sha256("res://" + path)
	var passed := true
	for c in checks:
		passed = passed and c.passed
	var report := {"prototype": "V08 soft front back walk", "audio_profile": expected_audio, "engine": Engine.get_version_info().string, "passed": passed, "checks": checks, "source_sha256": hashes, "transitions_completed": transition_total, "physics_path_samples": path_samples, "method": "Final scenes and selected/fallback audio setup; physical paths and viewport mouse events; audio timing and cancellation; no claim of auditory quality"}
	var result_path := "res://evidence/behavior-tests-procedural.json" if expected_audio == "procedural-fallback" else "res://evidence/behavior-tests.json"
	var file := FileAccess.open(result_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print("V08 RESULT: %s (%d checks, %d transitions)" % ["PASS" if passed else "FAIL", checks.size(), transition_total])
	quit(0 if passed else 1)
