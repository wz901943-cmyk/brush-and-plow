extends RefCounted

# Ground-plane projection: horizontal axis slopes down, depth recedes diagonally.
# Exposed here for experiments, NOT an approved angle/pixel specification.
const GROUND_X := Vector2(1.0, 0.18)
const GROUND_Y := Vector2(-0.26, 0.72)
const INK := Color("5c594e")

static func project(p: Vector2) -> Vector2:
	return GROUND_X * p.x + GROUND_Y * p.y

static func unproject(p: Vector2) -> Vector2:
	return Transform2D(GROUND_X, GROUND_Y, Vector2.ZERO).affine_inverse() * p

static func points(source: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in source:
		result.append(project(p))
	return result

static func rect_points(rect: Rect2) -> PackedVector2Array:
	return points([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])
