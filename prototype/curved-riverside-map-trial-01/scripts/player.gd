extends CharacterBody2D

const SPEED: float = 155.0
const FOOT_RADIUS: float = 6.0
const FOOT_OFFSET := Vector2(0, -4)
const B_ANCHOR := Vector2(222, 441)
const B_SCALE: float = 72.0 / 426.0
const SOFT_ANCHOR := Vector2(150, 485)
const SOFT_SCALE: float = 72.0 / 484.0
var visual: Sprite2D
var foot_shape: CollisionShape2D
var b_frames: Array[Texture2D] = []
var soft_frames: Dictionary = {}
var soft_durations := [0.13, 0.12, 0.13, 0.12, 0.13, 0.13]
var facing := "down"
var frame_index := 0
var walk_age := 0.0
var moving := false
var actual_speed := 0.0
var focused := true
var driven := false
var drive_vector := Vector2.ZERO
var paused := false

func _ready() -> void:
	name = "AcceptedHeroine"
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	for data in [["left", KEY_A, KEY_LEFT], ["right", KEY_D, KEY_RIGHT], ["up", KEY_W, KEY_UP], ["down", KEY_S, KEY_DOWN]]:
		if not InputMap.has_action(data[0]):
			InputMap.add_action(data[0])
			for code in [data[1], data[2]]:
				var key := InputEventKey.new()
				key.physical_keycode = code
				InputMap.action_add_event(data[0], key)
	for i in range(8):
		b_frames.append(load("res://assets/walk-b/frame-%02d.png" % i))
	for direction in ["up", "down"]:
		var textures: Array[Texture2D] = []
		for i in range(6):
			textures.append(load("res://assets/walk-soft/%s/frame-%02d.png" % [direction, i]))
		soft_frames[direction] = textures
	visual = Sprite2D.new()
	visual.name = "OriginalAcceptedFrames"
	visual.centered = false
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(visual)
	foot_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = FOOT_RADIUS
	foot_shape.shape = circle
	foot_shape.position = FOOT_OFFSET
	add_child(foot_shape)
	apply_pose()

func _physics_process(delta: float) -> void:
	var axis := Vector2.ZERO
	if not paused and (focused or driven):
		axis = drive_vector if driven else Input.get_vector("left", "right", "up", "down")
	axis = axis.limit_length()
	if axis.length_squared() > 0.001:
		var next_direction: String = ("right" if axis.x > 0 else "left") if absf(axis.x) > absf(axis.y) else ("down" if axis.y > 0 else "up")
		if next_direction != facing and not (next_direction in ["left", "right"] and facing in ["left", "right"]):
			walk_age = 0.0
		facing = next_direction
	velocity = axis * SPEED
	var before := global_position
	move_and_slide()
	actual_speed = global_position.distance_to(before) / delta if delta > 0 else 0.0
	moving = axis.length_squared() > 0.001 and actual_speed > SPEED * 0.10
	if moving:
		walk_age = fposmod(walk_age + delta, 0.8 if facing in ["left", "right"] else 0.76)
	else:
		walk_age = 0.0
	apply_pose()

func apply_pose() -> void:
	if not is_instance_valid(visual):
		return
	if facing in ["left", "right"]:
		frame_index = int(floor((walk_age + 0.0000001) / 0.1)) % 8
		visual.texture = b_frames[frame_index]
		visual.offset = -B_ANCHOR
		visual.scale = Vector2.ONE * B_SCALE
		visual.flip_h = facing == "right"
	else:
		var remaining := walk_age
		frame_index = 5
		for i in range(6):
			if remaining < float(soft_durations[i]):
				frame_index = i
				break
			remaining -= float(soft_durations[i])
		visual.texture = soft_frames[facing][frame_index]
		visual.offset = -SOFT_ANCHOR
		visual.scale = Vector2.ONE * SOFT_SCALE
		visual.flip_h = false
	queue_redraw()

func reset_at(point: Vector2) -> void:
	global_position = point
	velocity = Vector2.ZERO
	drive_vector = Vector2.ZERO
	walk_age = 0.0
	moving = false
	apply_pose()

func _draw() -> void:
	draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 13, Color(0.29, 0.34, 0.26, 0.14))
	draw_set_transform(Vector2.ZERO)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		for action in ["left", "right", "up", "down"]:
			if InputMap.has_action(action):
				Input.action_release(action)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
