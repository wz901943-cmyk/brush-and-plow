extends Node2D
const Actor=preload("res://scripts/player.gd")
var player
var mouse_down:Dictionary={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
var marks:Array=[]
var hint:String="点近侧示意格：左键浇水 / 右键锄地"

class HUD extends Node2D:
	var world
	var font:SystemFont
	func _ready()->void:
		font=SystemFont.new();font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Arial"])
	func txt(p:Vector2,t:String,s:int=18)->void:draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,s,Color("594536"))
	func _process(_dt:float)->void:queue_redraw()
	func _draw()->void:
		if world.player==null:return
		var a=world.player;var size:=get_viewport_rect().size
		txt(Vector2(24,36),"晴耕雨画 · V16 · 整人浇水 / 锄地动作样片",24)
		txt(Vector2(24,68),"工具包含在整人帧里；日常走路不拿工具。示意格/计数仅验证动作，不是农事结算。",17)
		txt(Vector2(24,100),world.hint,19)
		txt(Vector2(24,132),"状态：%s  编号%02d  浇水生效%d / 锄地生效%d  · 右下3倍观察"%["暂停" if a.demo_paused else ("走路/停帧" if a.action=="" else a.action),a.action_frame,a.effects.water,a.effects.hoe],17)
		txt(Vector2(24,size.y-65),"A/D 或 ←/→ 移动   近侧格左键浇水 / 右键锄地   P暂停   R重置   Esc取消动作/退出",17)
		txt(Vector2(24,size.y-33),"浇水1200ms，首落水520ms；锄地900ms，接地520ms。右向镜像，无新右向图。",16)
		var centre:=Vector2(size.x-170,size.y-28)
		var box:=StyleBoxFlat.new();box.bg_color=Color("f8f3e8");box.border_color=Color("b9a68c");box.set_border_width_all(1);box.set_corner_radius_all(10)
		draw_style_box(box,Rect2(size.x-320,size.y-335,300,315))
		var scale:float=a.visual.scale.x*3.3
		var anchor:Vector2=-a.visual.offset
		draw_set_transform(centre,0,Vector2(-scale if a.facing_right else scale,scale));draw_texture(a.visual.texture,-anchor);draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		draw_set_transform(centre,0,Vector2.ONE*3.3);a.draw_effects(self);draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _ready()->void:
	var camera:=Camera2D.new();camera.position=Vector2(640,400);camera.zoom=Vector2.ONE*1.1;add_child(camera)
	for x in [100.0,1180.0]:
		var wall:=StaticBody2D.new();wall.position=Vector2(x,445);var shape:=CollisionShape2D.new();var rect:=RectangleShape2D.new();rect.size=Vector2(20,150);shape.shape=rect;wall.add_child(shape);add_child(wall)
	player=Actor.new();player.position=Vector2(640,450);add_child(player);player.effect_applied.connect(_effect)
	var layer:=CanvasLayer.new();var hud:=HUD.new();hud.world=self;layer.add_child(hud);add_child(layer)

func _process(_dt:float)->void:queue_redraw()
func _draw()->void:
	draw_rect(Rect2(-3000,-2000,7000,5000),Color("eee8d8"));draw_rect(Rect2(70,365,1140,165),Color("e1d4b9"))
	for x in range(-1000,3001,31):draw_line(Vector2(x,450),Vector2(x+12,454),Color("b8a58a"),1,true)
	if player==null or player.specs.is_empty():return
	for side in [-1,1]:
		var pos:Vector2=player.demo_target(side)
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-10,0),pos+Vector2(0,-5),pos+Vector2(10,0),pos+Vector2(0,5)]),Color("c6b28e"))
		draw_polyline(PackedVector2Array([pos+Vector2(-10,0),pos+Vector2(0,-5),pos+Vector2(10,0),pos+Vector2(0,5),pos+Vector2(-10,0)]),Color("8e7657"),1,true)
	for m in marks:
		draw_circle(m.point,3.5,Color("8aa7a4") if m.kind=="water" else Color("92795b"))

func _effect(kind:String,point:Vector2)->void:
	marks.append({"kind":kind,"point":point});hint="%s关键帧生效一次"%("首滴落地" if kind=="water" else "锄头接地")

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventMouseButton and mouse_down.has(event.button_index):
		if not event.pressed:mouse_down[event.button_index]=false;return
		if mouse_down[event.button_index]:return
		mouse_down[event.button_index]=true
		var point:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		var target:Vector2=player.demo_target(1 if point.x>=player.global_position.x else -1)
		if point.distance_to(target)>20:hint="请点人物近侧示意格，不自动寻路";return
		var kind:String="water" if event.button_index==MOUSE_BUTTON_LEFT else "hoe"
		var result:int=player.begin_action(kind,target)
		hint="正在%s；动作中重复点击不会重触发"%("浇水" if kind=="water" else "锄地") if result==OK else "动作忙碌/暂停，本次未触发"

func _unhandled_key_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_P:player.demo_paused=not player.demo_paused
		elif event.keycode==KEY_R:player.reset_at(Vector2(640,450));marks.clear();mouse_down={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false};hint="样片已重置"
		elif event.keycode==KEY_ESCAPE:
			if player.action!="":player.cancel_action();hint="已取消动作；未到关键帧不生效"
			else:get_tree().quit()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:mouse_down={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
