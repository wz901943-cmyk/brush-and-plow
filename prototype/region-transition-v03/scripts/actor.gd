extends CharacterBody2D

const Geo = preload("res://scripts/geometry.gd")
const SPEED := 155.0 # projected pixels/sec at zoom 1
const RADIUS := 9.0
var driven := false
var drive_vector := Vector2.ZERO
var movement_locked := false
var travel_distance := 0.0
var last_direction := Vector2.DOWN
var step_clock := 0.0

func _init() -> void:
	name = "Player"
	collision_layer = 2
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	collider.shape = circle
	add_child(collider)

func _physics_process(delta: float) -> void:
	var axis := Vector2.ZERO if movement_locked else raw_input_vector()
	velocity = axis.limit_length() * SPEED
	var before := position
	move_and_slide()
	travel_distance += position.distance_to(before)
	if velocity.length_squared() > 1:
		last_direction = axis
		step_clock += delta * 12
	queue_redraw()

func raw_input_vector() -> Vector2:
	return drive_vector if driven else Input.get_vector("left", "right", "up", "down")

func reset_to(point: Vector2) -> void:
	position = point
	velocity = Vector2.ZERO
	drive_vector = Vector2.ZERO
	travel_distance = 0.0

func _draw() -> void:
	# Feet define the actual collision point, not the head/coat.
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.48))
	draw_circle(Vector2.ZERO, 13, Color(0.24, 0.25, 0.20, 0.25))
	draw_set_transform(Vector2.ZERO)
	var step := sin(step_clock) * 2 if velocity.length_squared() > 1 else 0.0
	draw_line(Vector2(-4, -9), Vector2(-5, -2 + step), Geo.INK, 4)
	draw_line(Vector2(4, -9), Vector2(5, -2 - step), Geo.INK, 4)
	draw_style_box(_coat(), Rect2(-8, -24, 16, 17))
	draw_circle(Vector2(0, -31), 8.5, Geo.INK)
	draw_circle(Vector2(0, -30), 6.8, Color("e0c5a3"))
	draw_arc(Vector2(0, -32), 7, PI, TAU, 12, Geo.INK, 4)
	draw_circle(Vector2(sign(last_direction.x) * 2, -30), 1.1, Geo.INK)
	draw_arc(Vector2.ZERO, 10.5, 0, TAU, 28, Color("faf3cd"), 1.5)

func _coat() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("bd7658")
	box.border_color = Geo.INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	return box
