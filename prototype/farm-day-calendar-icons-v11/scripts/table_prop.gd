extends Node2D
## Small procedural placeholder; heroine source images remain unchanged.
const Geo = preload("res://scripts/geometry.gd")
const Layout = preload("res://scripts/layout.gd")
var session: Node
var front_only := false

func _process(_delta: float) -> void: queue_redraw()

func _draw() -> void:
	if not is_instance_valid(session) or not is_instance_valid(session.world): return
	var stage: int = session.world.home_corner.color
	var top: Color = [Color("eeece4"),Color("d9c9af"),Color("c58c5f")][stage]
	var side: Color = [Color("d9d8d0"),Color("bfb298"),Color("9d6f4b")][stage]
	if front_only:
		# The front of the seat overlaps the lower legs of the existing static
		# pose. It is a seated placeholder, not a newly drawn sitting animation.
		draw_rect(Rect2(-29,-16,58,11),top)
		draw_rect(Rect2(-29,-16,58,11),Geo.INK,false,2)
		for x in [-24,23]: draw_line(Vector2(x,-5),Vector2(x,4),side,4)
		return
	var feet := Geo.rect_points(Layout.OLD_TABLE)
	var raised := PackedVector2Array()
	for p in feet: raised.append(p-position+Vector2(0,-24))
	for i in [0,1,2,3]:
		var foot: Vector2 = feet[i]-position
		var end := foot+Vector2(8,-5) if not session.world.home_corner.repaired and i==2 else foot
		draw_line(raised[i],end,side,5)
		draw_line(raised[i]+Vector2(-2,0),end+Vector2(-2,0),Geo.INK,1)
	draw_colored_polygon(raised,top)
	draw_polyline(raised+PackedVector2Array([raised[0]]),Geo.INK,2)
	for t in [0.3,0.65]: draw_line(raised[0].lerp(raised[3],t),raised[1].lerp(raised[2],t),side,1.5)
	if not session.world.home_corner.repaired:
		var center := (raised[0]+raised[2])/2
		draw_polyline(PackedVector2Array([center+Vector2(-13,-7),center+Vector2(-2,-1),center+Vector2(-7,3),center+Vector2(8,9)]),Geo.INK,2)
	else:
		var center := (raised[0]+raised[2])/2
		draw_circle(center+Vector2(10,0),8,Color("f1ead9"))
		draw_arc(center+Vector2(10,-3),5,0,TAU,16,Geo.INK,1.5)
		draw_line(center+Vector2(6,-3),center+Vector2(6,4),Geo.INK,1.2)
		draw_line(center+Vector2(14,-3),center+Vector2(14,4),Geo.INK,1.2)
