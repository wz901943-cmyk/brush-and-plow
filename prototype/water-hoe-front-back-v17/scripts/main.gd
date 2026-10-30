extends Node2D
const Actor=preload("res://scripts/player.gd")
var player
var mouse_down:Dictionary={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
var marks:Array=[]
var hint:String="先用1/2/3/4选方向，再点素材实际落点；左键浇水、右键锄地"

class HUD extends Node2D:
	var world
	var font:SystemFont
	func _ready()->void:
		font=SystemFont.new();font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Arial"])
	func txt(p:Vector2,t:String,s:int=18)->void:draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,s,Color("594536"))
	func _process(_dt:float)->void:queue_redraw()
	func _draw()->void:
		if world.player==null:return
		var p=world.player;var size:=get_viewport_rect().size
		var names:Dictionary={"left":"左","right":"右","front":"正面/朝下","back":"背面/朝上"}
		var phase:String="空手" if p.action=="" else ("浇水" if p.action=="water" else "锄地")
		txt(Vector2(24,36),"晴耕雨画 · V17 · 正背动作本地引擎样片",24)
		txt(Vector2(24,68),"1左  2右  3正面  4背面；左右移动复用B。蓝圈=水落点，棕圈=锄落点，灰十字=朝向参考。",17)
		txt(Vector2(24,100),world.hint,18)
		txt(Vector2(24,132),"%s · %s · 帧%02d · 水%d / 锄%d%s"%[names[p.selected_direction],phase,p.action_frame,p.effects.water,p.effects.hoe," · 暂停" if p.demo_paused else ""],18)
		txt(Vector2(24,164),"背向源素材实际落点在前右侧，非正上方格；此处只核对源图，不代表正式目标格适配通过。" if p.selected_direction=="back" else "正背PNG已含水流/土屑；没有再次叠粒子。原脚锚(320,565)，仅按72/485显示。",16)
		var view:Transform2D=world.get_global_transform_with_canvas()
		var reference:Vector2=view*p.direction_reference()
		draw_line(reference+Vector2(-5,0),reference+Vector2(5,0),Color("968f86"),1.2,true);draw_line(reference+Vector2(0,-5),reference+Vector2(0,5),Color("968f86"),1.2,true)
		for kind in ["water","hoe"]:
			var at:Vector2=view*p.contact_for(kind);var colour:=Color("6faaba") if kind=="water" else Color("93704f")
			draw_arc(at,7 if kind=="water" else 10,0,TAU,40,colour,1.2,true)
		var centre:=Vector2(size.x-170,size.y-28)
		var box:=StyleBoxFlat.new();box.bg_color=Color("f8f3e8");box.border_color=Color("b9a68c");box.set_border_width_all(1);box.set_corner_radius_all(10)
		draw_style_box(box,Rect2(size.x-320,size.y-285,300,265))
		txt(Vector2(size.x-302,size.y-260),"2倍观察 · 同一帧",17)
		var scale:float=p.visual.scale.x*2.2;var anchor:Vector2=-p.visual.offset
		draw_set_transform(centre,0,Vector2(-scale if p.facing_right else scale,scale));draw_texture(p.visual.texture,-anchor);draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		draw_set_transform(centre,0,Vector2.ONE*2.2);p.draw_effects(self);draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		txt(Vector2(24,size.y-70),"左键浇水 / 右键锄地（点彩色圈）   A/D左右走   P暂停   R重置   Esc取消/退出",17)
		txt(Vector2(24,size.y-38),"正背水1400ms、锄1040ms；按各自manifest关键时刻仅发一次信号，不扣真实资源。",16)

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
	for kind in ["water","hoe"]:
		var pos:Vector2=player.contact_for(kind)
		draw_colored_polygon(PackedVector2Array([pos+Vector2(-8,0),pos+Vector2(0,-4),pos+Vector2(8,0),pos+Vector2(0,4)]),Color("c6b28e"))
	for m in marks:draw_circle(m.point,3,Color("8aa7a4") if m.kind=="water" else Color("92795b"))

func _effect(kind:String,point:Vector2)->void:
	marks.append({"kind":kind,"point":point});hint="%s按源manifest生效一次；此为样片信号"%("首次清晰落水" if kind=="water" else "锄刃接地")

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventMouseButton and mouse_down.has(event.button_index):
		if not event.pressed:mouse_down[event.button_index]=false;return
		if mouse_down[event.button_index]:return
		mouse_down[event.button_index]=true
		var kind:String="water" if event.button_index==MOUSE_BUTTON_LEFT else "hoe"
		var point:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		var target:Vector2=player.contact_for(kind)
		if point.distance_to(target)>16:hint="请点所选方向的彩色素材落点；灰十字只是方向参考";return
		var result:int=player.begin_action(kind,target)
		hint="动作中，不重触发；关键时刻按源manifest" if result==OK else "忙碌/暂停，动作未启动"

func _unhandled_key_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		var choices:Dictionary={KEY_1:"left",KEY_2:"right",KEY_3:"front",KEY_4:"back"}
		if choices.has(event.keycode):
			var result:int=player.select_direction(choices[event.keycode]);hint="方向已切换；彩色圈是素材实际落点" if result==OK else "动作播放中，结束后再切方向"
		elif event.keycode==KEY_P:player.demo_paused=not player.demo_paused
		elif event.keycode==KEY_R:player.reset_at(Vector2(640,450));marks.clear();mouse_down={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false};hint="样片已重置，仍为空手"
		elif event.keycode==KEY_ESCAPE:
			if player.action!="":player.cancel_action();hint="已取消，恢复当前方向空手"
			else:get_tree().quit()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:mouse_down={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
