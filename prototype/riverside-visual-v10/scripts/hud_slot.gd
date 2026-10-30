extends Button
## Small native Control; reads inventory state, never grants or consumes items.
const Params = preload("res://scripts/test_config.gd")
var slot_index := 0
var item_id := ""
var quantity := 0
var selected := false
var ink := Color("694a39")

func set_item(index: int, item: Dictionary, active: bool) -> void:
	# BaseButton toggles before pressed is emitted. Always restore authoritative
	# selection, including same-slot and rejected busy clicks with unchanged data.
	set_pressed_no_signal(active)
	if slot_index==index and item_id==String(item.item_id) and quantity==int(item.quantity) and selected==active: return
	slot_index=index; item_id=String(item.item_id); quantity=int(item.quantity); selected=active
	queue_redraw()

func _line(a: Vector2,b: Vector2,width := 1.5,color := Color("694a39")) -> void:
	draw_line(a,b,color,width,true)

func _poly(points: Array,color: Color) -> void:
	var p := PackedVector2Array(points)
	draw_colored_polygon(p,color)
	draw_polyline(p+PackedVector2Array([p[0]]),ink,1.5,true)

func _draw() -> void:
	var f: Font=get_theme_font("font")
	if selected:
		draw_polyline(PackedVector2Array([Vector2(7,1),Vector2(29,0.5),Vector2(53,3),Vector2(59,11),Vector2(59,40),Vector2(54,55),Vector2(30,57),Vector2(8,55),Vector2(1,45),Vector2(1,18),Vector2(5,6)]),Color("91a77a"),1.0,true)
	draw_string(f,Vector2(6,15),str(slot_index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("786e5e"))
	draw_set_transform(Vector2(21,15))
	match item_id:
		String(Params.HOE):
			_line(Vector2(-2,26),Vector2(16,1),3.8,Color("806247"))
			_poly([Vector2(9,2),Vector2(28,8),Vector2(24,16),Vector2(6,9)],Color("bfc6b6"))
		String(Params.CAN):
			draw_arc(Vector2(-3,16),10,PI*0.5,PI*1.5,14,ink,1.5,true)
			_poly([Vector2(-1,7),Vector2(15,7),Vector2(16,26),Vector2(6,29),Vector2(-1,26)],Color("aac8bf"))
			_poly([Vector2(15,12),Vector2(26,5),Vector2(29,9),Vector2(16,22)],Color("c4d4c0"))
			draw_arc(Vector2(8,7),8,PI,TAU,12,ink,1.4,true)
		String(Params.SEED):
			_poly([Vector2(4,5),Vector2(2,-1),Vector2(18,-1),Vector2(16,5),Vector2(24,18),Vector2(21,29),Vector2(11,32),Vector2(0,28),Vector2(-3,18)],Color("e5d1a4"))
			_line(Vector2(2,6),Vector2(19,6),1.2)
			for p in [Vector2(5,17),Vector2(14,17),Vector2(10,24)]: draw_circle(p,2.4,Color("9e8860"))
		String(Params.PRODUCE):
			_line(Vector2(10,30),Vector2(10,6),2,Color("677b57"))
			_poly([Vector2(10,19),Vector2(-2,9),Vector2(0,1),Vector2(10,7)],Color("90a677"))
			_poly([Vector2(10,24),Vector2(25,15),Vector2(24,6),Vector2(12,11)],Color("a8b98a"))
		_:
			for pair in [[Vector2(0,7),Vector2(0,1)],[Vector2(0,1),Vector2(6,1)],[Vector2(22,1),Vector2(28,1)],[Vector2(28,1),Vector2(28,7)],[Vector2(28,25),Vector2(28,31)],[Vector2(28,31),Vector2(22,31)],[Vector2(6,31),Vector2(0,31)],[Vector2(0,31),Vector2(0,25)]]: _line(pair[0],pair[1],1.3,Color("b7ad98"))
	draw_set_transform(Vector2.ZERO)
	if quantity>0 and item_id not in [String(Params.HOE),String(Params.CAN)]:
		var count := str(quantity)
		var width := f.get_string_size(count,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		draw_string(f,Vector2(size.x-width-5,size.y-4),count,HORIZONTAL_ALIGNMENT_LEFT,-1,17,ink)
