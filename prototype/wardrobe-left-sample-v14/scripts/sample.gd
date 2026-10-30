extends Node2D
const Rig=preload("res://scripts/heroine_rig.gd")
const M=preload("res://scripts/left_motion.gd")
const RANGE:=98.0
const TOTAL:=0.90
const LANDING:=0.34
const SOUND_START:=0.16
var actor:CharacterBody2D
var rig:Node2D
var camera:Camera2D
var audio:AudioStreamPlayer
var toolbar:HBoxContainer
var status:Label
var hint:Label
var focused:=true
var manual_paused:=false
var demo_walk:=false
var age:=-1.0
var target:=-1
var wet:Dictionary={}
var water_count:=0
var sound_count:=0
var sound_started:=false
var landed:=false
var hover:=-1
var patches:Array[Vector2]=[Vector2(-60,12),Vector2(-120,12),Vector2(-190,12)]
var input_water_attempts:=0
var inspection:=false
var pointer_viewport:=Vector2.ZERO

func _ready()->void:
	DisplayServer.window_set_title("晴耕雨画 · V14-left-wardrobe-02 · 摆臂与新水壶")
	actor=CharacterBody2D.new()
	actor.name="SampleActor"
	add_child(actor)
	var shape=CollisionShape2D.new()
	var capsule=CircleShape2D.new();capsule.radius=3.5
	shape.shape=capsule;actor.add_child(shape)
	rig=Rig.new();actor.add_child(rig)
	var wall=StaticBody2D.new();wall.position=Vector2(-360,0);add_child(wall)
	var wall_shape=CollisionShape2D.new();var box=RectangleShape2D.new();box.size=Vector2(8,120)
	wall_shape.shape=box;wall.add_child(wall_shape)
	camera=Camera2D.new();camera.zoom=Vector2.ONE*1.1;add_child(camera)
	audio=AudioStreamPlayer.new();audio.stream=AudioStreamWAV.load_from_file("res://assets/audio/watering-04-trial-v01.wav");audio.volume_db=-7.0;add_child(audio)
	_build_ui()
	_sync_camera()

func _build_ui()->void:
	var layer=CanvasLayer.new();add_child(layer)
	var root_ui=Control.new();root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE;layer.add_child(root_ui)
	var caption=Label.new();caption.text="V14-02 · A/← 行走 · 1/2 换套 · C 空手/持壶 · 空格/点土格浇水 · P 暂停 · Tab 放大 · R 回起点"
	caption.position=Vector2(24,18);caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;root_ui.add_child(caption)
	status=Label.new();status.position=Vector2(24,51);status.mouse_filter=Control.MOUSE_FILTER_IGNORE;root_ui.add_child(status)
	hint=Label.new();hint.position=Vector2(24,82);hint.mouse_filter=Control.MOUSE_FILTER_IGNORE;hint.text="两套衣装共用动作；裤装是技术示例。仅此小样，未接入 V13。";root_ui.add_child(hint)
	toolbar=HBoxContainer.new();toolbar.name="Toolbar";toolbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT);toolbar.position=Vector2(24,-66);toolbar.add_theme_constant_override("separation",10);root_ui.add_child(toolbar)
	for spec in [["短裙套装 1",0],["裤装示例 2",1],["左走 / 停",2],["浇水",3],["暂停 P",4],["回起点 R",5],["空手/持壶 C",6]]:
		var button=Button.new();button.text=spec[0];button.custom_minimum_size=Vector2(120,42);button.focus_mode=Control.FOCUS_NONE
		var action:int=spec[1]
		button.pressed.connect(func():_button(action));toolbar.add_child(button)
	var footer=Label.new();footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT);footer.position=Vector2(24,-22);footer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	footer.text="155 世界单位/秒 · 站立参考高 72 · 普通镜头 1.10×（约79像素） · 放大为3倍检查，不改速度";root_ui.add_child(footer)
	for label in [caption,status,hint,footer]:
		label.add_theme_color_override("font_color",Color("5b4839"));label.add_theme_font_size_override("font_size",17)

func _button(action:int)->void:
	match action:
		0,1:rig.set_outfit(action)
		2:demo_walk=not demo_walk
		3:_water_nearest()
		4:manual_paused=not manual_paused
		5:reset_position()
		6:
			if age<0.0:rig.carrying_can=not rig.carrying_can

func paused()->bool:return manual_paused or not focused

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:focused=false
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:focused=true

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:rig.set_outfit(0)
			KEY_2:rig.set_outfit(1)
			KEY_P:manual_paused=not manual_paused
			KEY_TAB:
				inspection=not inspection;camera.zoom=Vector2.ONE*(3.3 if inspection else 1.1)
			KEY_R:reset_position()
			KEY_SPACE:_water_nearest()
			KEY_C:_button(6)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		input_water_attempts+=1
		request_water(tile_at(get_canvas_transform().affine_inverse()*event.position))

func _input(event:InputEvent)->void:
	if event is InputEventMouse: pointer_viewport=event.position

func tile_at(point:Vector2)->int:
	for i in range(patches.size()):
		if Rect2(patches[i]-Vector2(14,9),Vector2(28,18)).has_point(point):return i
	return -1

func _water_nearest()->void:
	var nearest:=-1
	var distance:=INF
	for i in range(patches.size()):
		var d:float=actor.position.distance_to(patches[i])
		if d<distance:nearest=i;distance=d
	request_water(nearest)

func request_water(index:int)->bool:
	if paused() or age>=0.0 or rig.locomotion_weight>0.001:
		hint.text="先停稳，或结束当前动作后再试。";return false
	if index<0 or index>=patches.size():hint.text="请点左侧土格。";return false
	if actor.position.distance_to(patches[index])>RANGE:hint.text="靠近这块土再浇水。";return false
	rig.carrying_can=true
	age=0.0;target=index;sound_started=false;landed=false;demo_walk=false
	hint.text="抬壶 → 从壶嘴落水 → 收壶；换套装保留当前动作进度。"
	return true

func reset_position()->void:
	actor.position=Vector2.ZERO;actor.velocity=Vector2.ZERO;demo_walk=false
	age=-1.0;target=-1;audio.stop();rig.action_age=-1.0;rig.phase=0.0;rig.walking=false;rig.locomotion_weight=0.0
	_sync_camera()

func _sync_camera()->void:
	camera.position=actor.position+Vector2(0,-60)
	camera.force_update_scroll()

func _physics_process(delta:float)->void:
	if not paused():
		var wants_move:bool=age<0.0 and (demo_walk or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		var before:Vector2=actor.position
		actor.velocity=Vector2(-M.SPEED,0) if wants_move else Vector2.ZERO
		actor.move_and_slide()
		var distance:float=actor.position.distance_to(before)
		rig.walking=distance>0.0001
		if rig.walking:rig.phase=fposmod(rig.phase+distance/M.STRIDE,1.0)
		rig.locomotion_weight=move_toward(rig.locomotion_weight,1.0 if rig.walking else 0.0,delta/0.10)
		if age>=0.0:
			age+=delta
			if not sound_started and age>=SOUND_START:
				sound_started=true;sound_count+=1;audio.play()
			if not landed and age>=LANDING:
				landed=true;wet[target]=true;water_count+=1
			if age>=TOTAL:age=-1.0;target=-1;audio.stop()
	audio.stream_paused=paused()
	rig.action_age=age;rig.queue_redraw()
	_sync_camera()
	hover=tile_at(get_canvas_transform().affine_inverse()*pointer_viewport)
	status.text="%s  |  %s  |  有效落水 %d / 起音 %d  |  %s"%["短裙套装" if rig.outfit==0 else "裤装示例","暂停" if paused() else "浇水中" if age>=0 else "行走" if rig.walking else "站立",water_count,sound_count,"3倍检查" if inspection else "普通镜头"]
	queue_redraw()

func _draw()->void:
	draw_rect(Rect2(-3000,-1500,6000,3000),Color("eee6d6"))
	for j in range(-120,121):
		var x:float=j*M.STRIDE/2.0
		draw_line(Vector2(x,8),Vector2(x-4,10),Color("bdaf98"),0.65,true)
	draw_line(Vector2(-356,-45),Vector2(-356,45),Color("927b65"),4.0,true)
	for i in range(patches.size()):
		var rect:=Rect2(patches[i]-Vector2(14,9),Vector2(28,18))
		draw_style_box(_soil_style(wet.has(i)),rect)
		if i==hover:draw_rect(rect.grow(1),Color("b88c57"),false,1.0,true)
	if age>=SOUND_START and age<0.68 and target>=0:
		var nozzle:Vector2=actor.position+rig.arm_pose().nozzle
		var end:Vector2=patches[target]
		for point in droplets(nozzle,end,age):
			draw_line(point,point+Vector2(0,1.8),Color("83b4bc"),0.8,true)
		if age>=LANDING:
			draw_arc(end+Vector2(0,1),3.5,PI,TAU,12,Color("8ab7bd"),0.6,true)

static func droplets(nozzle:Vector2,end:Vector2,at:float)->Array[Vector2]:
	var points:Array[Vector2]=[]
	if at<SOUND_START or at>=0.68:return points
	for j in range(9):
		var flight:=0.18
		var q:float=fposmod((at-SOUND_START)/flight+j/9.0,1.0)
		if at-SOUND_START<q*flight:continue
		points.append(nozzle.lerp(end+Vector2((j%3-1)*2.0,0),q)+Vector2(0,-5.0*4.0*q*(1.0-q)))
	return points

func _soil_style(is_wet:bool)->StyleBoxFlat:
	var style=StyleBoxFlat.new();style.bg_color=Color("8b7461") if is_wet else Color("c2a688")
	style.border_color=Color("89715a");style.set_border_width_all(1);style.set_corner_radius_all(4)
	return style
