extends Node2D

const Geo = preload("res://scripts/geometry.gd")
var player: Node2D
var radius := 23.0

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var alpha := 0.3 if position.distance_to(player.position + Vector2(0, 28)) < 45 else 1.0
	draw_line(Vector2.ZERO, Vector2(0, -32), Geo.INK, 9)
	for center in [Vector2(-12, -35), Vector2(12, -39), Vector2(0, -53)]:
		draw_circle(center, radius, Color(Geo.INK, alpha))
		draw_circle(center, radius - 2, Color(Color("aeb7a0"), alpha))
		draw_arc(center, radius * 0.5, PI * 1.1, PI * 1.7, 9, Color(Geo.INK, alpha * 0.35), 1.5)
