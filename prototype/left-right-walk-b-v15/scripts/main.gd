extends Node2D
const Player=preload("res://scripts/player.gd")
var player

class Display extends Node2D:
	var actor
	var font:SystemFont
	func _ready()->void:
		font=SystemFont.new();font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Arial"])
	func text(at:Vector2,line:String,size:int=19)->void:draw_string(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("594536"))
	func _process(_delta:float)->void:queue_redraw()
	func _draw()->void:
		if actor==null or actor.visual==null:return
		var size:=get_viewport_rect().size
		text(Vector2(24,36),"晴耕雨画 · V15 · 用户认可B版左右走",25)
		text(Vector2(24,68),"原八帧 · 800ms一轮 · 155世界单位/秒 · 72高度基准 · 右走水平翻转",18)
		text(Vector2(24,size.y-70),"A/D 或 ←/→：左右移动    R：回中间    Esc：关闭本样本",19)
		text(Vector2(24,size.y-38),"停止用00停帧，未制作新待机。红点=共用脚锚点；圆=固定脚部碰撞。",17)
		var root_point:Vector2=actor.get_global_transform_with_canvas()*Vector2.ZERO
		draw_circle(root_point,2.5,Color("c66c73"))
		var centre:Vector2=actor.get_global_transform_with_canvas()*Vector2(0,-4)
		draw_arc(centre,6.6,0,TAU,32,Color("a48369"),1.0,true)
		var panel:=Rect2(size.x-320,size.y-315,300,295)
		draw_style_box(make_box(),panel)
		text(panel.position+Vector2(16,29),"3倍观察 · %s · %02d"%["右翻转" if actor.facing_right else "左原图",actor.frame_index],18)
		var origin:=Vector2(panel.get_center().x,panel.end.y-14)
		var scale:float=Player.SOURCE_SCALE*3.3
		draw_set_transform(origin,0,Vector2(-scale if actor.facing_right else scale,scale))
		draw_texture(actor.frames[actor.frame_index],-Player.SOURCE_ANCHOR)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		draw_circle(origin,2.5,Color("c66c73"))
	static func make_box()->StyleBoxFlat:
		var box:=StyleBoxFlat.new();box.bg_color=Color("f8f3e8");box.border_color=Color("b9a68c")
		box.set_border_width_all(1);box.set_corner_radius_all(12);return box

func _ready()->void:
	var camera:=Camera2D.new();camera.position=Vector2(640,400);camera.zoom=Vector2.ONE*1.1;add_child(camera)
	for x in [100.0,1180.0]:
		var wall:=StaticBody2D.new();wall.position=Vector2(x,445)
		var shape:=CollisionShape2D.new();var rect:=RectangleShape2D.new();rect.size=Vector2(20,150)
		shape.shape=rect;wall.add_child(shape);add_child(wall)
	player=Player.new();player.position=Vector2(640,450);add_child(player)
	var layer:=CanvasLayer.new();var display:=Display.new();display.actor=player;layer.add_child(display);add_child(layer)

func _draw()->void:
	draw_rect(Rect2(-3000,-2000,7000,5000),Color("eee8d8"))
	draw_rect(Rect2(70,370,1140,150),Color("e1d4b9"))
	for x in range(-1000,3001,31):draw_line(Vector2(x,450),Vector2(x+12,454),Color("b8a58a"),1,true)
	for x in [100.0,1180.0]:draw_rect(Rect2(x-10,370,20,150),Color("998774"))

func _unhandled_key_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_R:player.reset_at(Vector2(640,450))
		elif event.keycode==KEY_ESCAPE:get_tree().quit()
