extends CharacterBody2D

const Geo = preload("res://scripts/geometry.gd")
const TEXTURE = preload("res://assets/heroine/lu-zhiqing-four-directions-v0.3.png")
const WALK_TEXTURES = {"down": [preload("res://assets/walk-soft/down/frame-00.png"), preload("res://assets/walk-soft/down/frame-01.png"), preload("res://assets/walk-soft/down/frame-02.png"), preload("res://assets/walk-soft/down/frame-03.png"), preload("res://assets/walk-soft/down/frame-04.png"), preload("res://assets/walk-soft/down/frame-05.png")], "up": [preload("res://assets/walk-soft/up/frame-00.png"), preload("res://assets/walk-soft/up/frame-01.png"), preload("res://assets/walk-soft/up/frame-02.png"), preload("res://assets/walk-soft/up/frame-03.png"), preload("res://assets/walk-soft/up/frame-04.png"), preload("res://assets/walk-soft/up/frame-05.png")]}
const Params = preload("res://scripts/test_config.gd")
const SPEED := Params.WALK_SPEED
const RADIUS := Params.BODY_RADIUS
const VISIBLE_HEIGHT := Params.VISIBLE_HEIGHT
const WALK_REFERENCE_HEIGHT := 484.0
const WALK_SCALE := VISIBLE_HEIGHT / WALK_REFERENCE_HEIGHT
const WALK_ANCHOR := Vector2(150, 485)
const WALK_MIN_SPEED := SPEED * 0.10 # Ignore collision-solver micro-sliding; do not change physical movement.
var walk_definition: Dictionary = {}
var walking := false
var walk_age := 0.0
var walk_frame := -1
var actual_move := 0.0
var actual_speed := 0.0
var walk_cycle := 0.76
var frames: Dictionary = {}
var facing := "down"
var frame: Dictionary = {}
var art_scale := 1.0
var foot_anchor := Vector2.ZERO
var silhouette := Rect2()
var driven := false
var drive_vector := Vector2.ZERO
var movement_locked := false
var travel_distance := 0.0
var last_direction := Vector2.DOWN
var held_action: StringName = &"till"
var tool_age := -1.0
var can_equipped := false
var pour_age := -1.0
var tea_age := -1.0
var pour_target := Vector2.ZERO
var debug_contact := false
var sprite: Sprite2D
var overlays: Node2D

func _init() -> void:
	name = "Player"
	collision_layer = 2
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	collider.shape = circle
	add_child(collider)

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.name = "OriginalFourDirectionPNG"
	sprite.texture = TEXTURE
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(sprite)
	var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/heroine/directions.json"))
	for entry: Dictionary in metadata.frames:
		frames[entry.direction] = entry
	walk_definition = JSON.parse_string(FileAccess.get_file_as_string("res://assets/walk-soft/animation.json"))
	walk_cycle = float(walk_definition.loop_duration_ms) / 1000.0
	apply_facing()
	# Draw only the placeholder tool/contact marks over the original body image.
	# No generated body, arm, replacement character or image deformation.
	overlays = Node2D.new()
	overlays.name = "ToolAndContactOverlay"
	add_child(overlays)
	overlays.draw.connect(_draw_overlays)

func _physics_process(delta: float) -> void:
	var focused := DisplayServer.get_name() == "headless" or get_window().has_focus()
	var axis := Vector2.ZERO if movement_locked or not focused else raw_input_vector()
	velocity = axis.limit_length() * SPEED
	var before := position
	move_and_slide()
	actual_move = position.distance_to(before)
	actual_speed = actual_move / delta if delta > 0 else 0.0
	travel_distance += actual_move
	if velocity.length_squared() > 1:
		last_direction = axis
	var was_walking := walking
	var chosen := direction_for(last_direction)
	var should_walk := chosen in ["down", "up"] and actual_speed > WALK_MIN_SPEED and axis.length_squared() > 0.001 and not movement_locked and focused
	if should_walk:
		walk_age = fmod(walk_age + delta, walk_cycle) if was_walking and chosen == facing else 0.0
		walking = true
		facing = chosen
		frame = frames[facing]
		var remaining := walk_age
		walk_frame = 5
		for i in 6:
			var duration := float(walk_definition.frame_durations_ms[i]) / 1000.0
			if remaining < duration:
				walk_frame = i
				break
			remaining -= duration
		sprite.region_enabled = false
		sprite.texture = WALK_TEXTURES[facing][walk_frame]
		sprite.scale = Vector2.ONE * WALK_SCALE
		sprite.position = -WALK_ANCHOR * WALK_SCALE
	else:
		apply_facing(was_walking)
	queue_redraw()
	if is_instance_valid(overlays):
		overlays.queue_redraw()

func raw_input_vector() -> Vector2:
	return drive_vector if driven else Input.get_vector("left", "right", "up", "down")

func reset_to(point: Vector2) -> void:
	position = point
	velocity = Vector2.ZERO
	drive_vector = Vector2.ZERO
	travel_distance = 0.0

func get_visual_rect_world() -> Rect2:
	if walking:
		var box: Array = walk_definition.directions[facing].frames[walk_frame].alpha128_bbox
		return get_global_transform() * Rect2((Vector2(box[0], box[1]) - WALK_ANCHOR) * WALK_SCALE, Vector2(box[2] - box[0], box[3] - box[1]) * WALK_SCALE)
	return get_global_transform() * Rect2((silhouette.position - foot_anchor) * art_scale, silhouette.size * art_scale)

func direction_for(axis: Vector2) -> String:
	if axis.length_squared() < 0.001:
		return facing
	# Dominant screen axis; exact diagonal ties use vertical. No idle cycling.
	if absf(axis.x) > absf(axis.y):
		return "right" if axis.x > 0 else "left"
	return "down" if axis.y > 0 else "up"

func apply_facing(force := false) -> void:
	walking = false
	walk_age = 0.0
	walk_frame = -1
	var chosen := direction_for(last_direction)
	if chosen == facing and not frame.is_empty() and not force and sprite.texture == TEXTURE:
		return
	facing = chosen
	frame = frames[facing]
	var r: Array = frame.region_xywh
	var anchor: Array = frame.ground_anchor_region_xy
	var bbox: Array = frame.alpha128_bbox_xyxy
	foot_anchor = Vector2(anchor[0], anchor[1])
	art_scale = VISIBLE_HEIGHT / float(frame.visual_height_px)
	silhouette = Rect2(Vector2(bbox[0] - r[0], bbox[1] - r[1]), Vector2(bbox[2] - bbox[0], bbox[3] - bbox[1]))
	sprite.texture = TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = Rect2(r[0], r[1], r[2], r[3])
	sprite.scale = Vector2.ONE * art_scale
	sprite.position = -foot_anchor * art_scale

func stop_walk() -> void:
	apply_facing(true)

func sample_info() -> Dictionary:
	var sole_offsets: Array = []
	var source_anchor: Array = frame.ground_anchor_source_xy
	for sole: Array in frame.sole_contact_estimates_source_xy:
		var offset := (Vector2(sole[0], sole[1]) - Vector2(source_anchor[0], source_anchor[1])) * art_scale
		sole_offsets.append([offset.x, offset.y])
	var anchor := WALK_ANCHOR if walking else foot_anchor
	return {"static_body": not walking, "walk_animation": true, "walking": walking, "walk_frame": walk_frame, "walk_age": walk_age, "walk_cycle": walk_cycle, "walk_scale": WALK_SCALE, "walk_anchor": [WALK_ANCHOR.x, WALK_ANCHOR.y], "frame_offset_applied": [0, 0], "frame_scale_applied": 1, "actual_move": actual_move, "actual_speed": actual_speed, "cardinal_count": 4, "direction": facing, "visible_height": VISIBLE_HEIGHT, "rendered_height": get_visual_rect_world().size.y, "scale": sprite.scale.x, "anchor_original": [150, 485] if walking else source_anchor, "anchor_region": [anchor.x, anchor.y], "anchor_error": sprite.to_global(anchor).distance_to(global_position), "texture_size": [sprite.texture.get_width(), sprite.texture.get_height()], "collision_radius": RADIUS, "visual_top": get_visual_rect_world().position.y - global_position.y, "region_xywh": frame.region_xywh, "sole_offsets": [] if walking else sole_offsets, "diagonal_policy": "dominant-axis-vertical-ties"}

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.40))
	draw_circle(Vector2.ZERO, 13, Color(0.24, 0.25, 0.20, 0.20))
	draw_set_transform(Vector2.ZERO)

func _draw_overlays() -> void:
	if tea_age >= 0:
		var lift := smoothstep(0.1,0.8,tea_age)*(1.0-smoothstep(Params.TEA_SECONDS-0.5,Params.TEA_SECONDS,tea_age))
		var hand := Vector2(10,-28-10*lift)
		overlays.draw_line(Vector2(16,-28),hand,Color("e4c6b3"),3)
		overlays.draw_rect(Rect2(hand-Vector2(5,4),Vector2(10,9)),Color("eee5ce"))
		overlays.draw_rect(Rect2(hand-Vector2(5,4),Vector2(10,9)),Color("78654f"),false,1.5)
		overlays.draw_line(hand+Vector2(-4,-3),hand+Vector2(4,-3),Color("a28b61"),2)
		overlays.draw_arc(hand+Vector2(6,0),3,-PI/2,PI/2,12,Color("78654f"),1.4)
		return
	if debug_contact:
		overlays.draw_arc(Vector2.ZERO, RADIUS, 0, TAU, 32, Color("f5d982"), 1.5)
		overlays.draw_line(Vector2(-5, 0), Vector2(5, 0), Color("f5d982"), 1)
		overlays.draw_line(Vector2(0, -5), Vector2(0, 5), Color("f5d982"), 1)
		for sole: Array in sample_info().sole_offsets:
			overlays.draw_circle(Vector2(sole[0], sole[1]), 1.7, Color("8ed6ce"))
	if held_action == &"till":
		var side := -1.0 if facing == "left" else 1.0
		var angle := -0.4 + sin(clampf(tool_age / 0.38, 0, 1) * PI) * 1.0 if tool_age >= 0 else -0.4
		overlays.draw_set_transform(Vector2(13 * side, -16), angle * side, Vector2(side, 1))
		overlays.draw_line(Vector2.ZERO, Vector2(13, 15), Color("927550"), 3)
		overlays.draw_line(Vector2(7, 16), Vector2(21, 11), Color("7a8585"), 5)
		overlays.draw_set_transform(Vector2.ZERO)
	if not can_equipped:
		return
	var pose := can_pose()
	overlays.draw_set_transform(pose.anchor, pose.angle * pose.side, Vector2(pose.side, 1))
	overlays.draw_style_box(_can_body(), Rect2(-7, -5, 16, 14))
	overlays.draw_arc(Vector2(-2, -6), 7, PI, TAU, 18, Color("4b7879"), 3)
	overlays.draw_colored_polygon(PackedVector2Array([Vector2(7, -2), Vector2(22, -10), Vector2(24, -5), Vector2(8, 3)]), Color("82aaab"))
	overlays.draw_polyline(PackedVector2Array([Vector2(7, -2), Vector2(22, -10), Vector2(24, -5)]), Color("4b7879"), 2)
	overlays.draw_circle(Vector2(24, -8), 4.5, Color("4b7879"))
	for point in [Vector2(23, -10), Vector2(25, -8), Vector2(23, -6)]:
		overlays.draw_circle(point, 0.8, Color("d6e2d6"))
	overlays.draw_set_transform(Vector2.ZERO)

func can_pose() -> Dictionary:
	var side := (-1.0 if facing == "left" else 1.0) if pour_age < 0 else (1.0 if pour_target.x >= global_position.x else -1.0)
	var weight := 0.0
	if pour_age >= 0:
		weight = smoothstep(0, 0.16, pour_age) * (1.0 - smoothstep(0.68, 0.90, pour_age))
	var reach := (pour_target - global_position).limit_length(6) * weight if pour_age >= 0 else Vector2.ZERO
	return {"side": side, "anchor": Vector2(14 * side, -22 - 3 * weight) + reach, "angle": 0.90 * weight}

func get_can_nozzle_world() -> Vector2:
	# Exactly the rosette centre drawn by _draw_overlays, including mirror/tilt.
	var pose := can_pose()
	return to_global(pose.anchor+Vector2(24*pose.side,-8).rotated(pose.angle*pose.side))

func _can_body() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("82aaab")
	box.border_color = Color("4b7879")
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	return box
