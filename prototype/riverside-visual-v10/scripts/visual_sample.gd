extends Node2D
## Temporary concept-terrain study. Actor/HUD/foreground/collision are independent.
const Actor = preload("res://scripts/actor.gd")
const HUD = preload("res://scripts/compact_hud.gd")
const Params = preload("res://scripts/test_config.gd")
const DATA_PATH := "res://assets/environment/layout.json"
var layout: Dictionary = {}
var actor: CharacterBody2D
var camera: Camera2D
var hud: Control
var foregrounds: Dictionary = {}
var collision_nodes: Dictionary = {}
var scale_reference := 1.1
var paused := false
var follow := false
var selected := 1
var click_count := 0
var last_click := Vector2(-1000,-1000)
var last_click_walkable := false
var click_notice := 0.0
var pause_panel: Panel
var ui_font: SystemFont
var language := "zh"

func to_world(pixel: Vector2) -> Vector2:
	return pixel / scale_reference
func to_reference(point: Vector2) -> Vector2:
	return point * scale_reference
func v(pair: Array) -> Vector2:
	return Vector2(float(pair[0]),float(pair[1]))
func points(rows: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for row: Array in rows: result.append(to_world(v(row)))
	return result

func _ready() -> void:
	get_window().title="晴耕雨画 V10 临河视觉样板（独立，不含经营）"
	layout=JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	scale_reference=float(layout.presentation_zoom)
	_configure_input()
	var base := Sprite2D.new()
	base.name="TemporaryEnvironmentReferenceOnly"
	base.texture=load("res://assets/environment/temporary-environment-reference.png")
	base.centered=false;base.scale=Vector2.ONE/scale_reference;base.z_index=-100
	add_child(base)
	_build_collisions()
	for part: Dictionary in layout.parts:
		var layer := Sprite2D.new()
		layer.name=String(part.id);layer.texture=load("res://assets/environment/"+String(part.file))
		layer.centered=false;layer.scale=Vector2.ONE/scale_reference
		layer.position=to_world(Vector2(part.crop[0],part.crop[1]))
		add_child(layer);foregrounds[part.id]={"sprite":layer,"data":part,"behind":false}
	actor=Actor.new();add_child(actor)
	actor.held_action=&"";actor.can_equipped=true
	actor.reset_to(to_world(v(layout.spawn)))
	camera=Camera2D.new();camera.name="AdjustableSampleCamera"
	camera.position=to_world(Vector2(640,400));camera.zoom=Vector2.ONE*scale_reference
	camera.enabled=true;add_child(camera)
	ui_font=SystemFont.new();ui_font.font_names=PackedStringArray(["Microsoft YaHei","SimHei","sans-serif"])
	for arg in OS.get_cmdline_user_args():
		if arg=="--language=en": language="en"
	var canvas := CanvasLayer.new();canvas.name="IndependentHUD";add_child(canvas)
	hud=HUD.new();canvas.add_child(hud);hud.build(ui_font,language)
	hud.slot_selected.connect(_select_slot)
	hud.inventory_requested.connect(toggle_pause)
	hud.menu_requested.connect(toggle_pause)
	_build_help(canvas)
	_update_hud()
	_sync_foregrounds()

func _configure_input() -> void:
	var bindings := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN]}
	for action: String in bindings:
		if not InputMap.has_action(action): InputMap.add_action(action)
		for code: int in bindings[action]:
			var event := InputEventKey.new();event.physical_keycode=code
			if not InputMap.action_has_event(action,event): InputMap.action_add_event(action,event)

func _body(id: String) -> StaticBody2D:
	var body := StaticBody2D.new();body.name=id;body.collision_layer=1;body.collision_mask=2
	add_child(body);collision_nodes[id]=body
	return body
func _polygon(id: String, rows: Array) -> void:
	var shape := CollisionPolygon2D.new();shape.polygon=points(rows);_body(id).add_child(shape)
func _segment(id: String, a: Vector2, b: Vector2, width: float) -> void:
	var start := to_world(a);var end := to_world(b)
	var body := _body(id);body.position=(start+end)/2;body.rotation=(end-start).angle()
	var rectangle := RectangleShape2D.new();rectangle.size=Vector2(start.distance_to(end),width/scale_reference)
	var collider := CollisionShape2D.new();collider.shape=rectangle;body.add_child(collider)
func _build_collisions() -> void:
	for id: String in layout.polygons: _polygon(id,layout.polygons[id])
	for segment: Dictionary in layout.segments:
		_segment(segment.id,v(segment.a),v(segment.b),float(segment.width))
	_polygon("RiverWater",layout.water_polygon)
	var trunk := _body("TreeTrunk");trunk.position=to_world(v(layout.tree_body.center))
	var circle := CircleShape2D.new();circle.radius=float(layout.tree_body.radius)/scale_reference
	var collision := CollisionShape2D.new();collision.shape=circle;trunk.add_child(collision)
	_segment("EdgeTop",Vector2(0,-8),Vector2(1280,-8),16)
	_segment("EdgeRight",Vector2(1288,0),Vector2(1288,800),16)
	_segment("EdgeBottom",Vector2(0,808),Vector2(1280,808),16)
	_segment("EdgeLeft",Vector2(-8,0),Vector2(-8,800),16)

func _build_help(canvas: CanvasLayer) -> void:
	pause_panel=Panel.new();pause_panel.position=Vector2(360,260);pause_panel.size=Vector2(560,250)
	pause_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new();style.bg_color=Color("fff8e8");style.border_color=Color("694a39");style.set_border_width_all(2);style.set_corner_radius_all(12)
	pause_panel.add_theme_stylebox_override("panel",style);canvas.add_child(pause_panel)
	var label := Label.new();label.position=Vector2(22,18);label.size=Vector2(516,214)
	label.add_theme_font_override("font",ui_font);label.add_theme_font_size_override("font_size",18);label.add_theme_color_override("font_color",Color("694a39"))
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text="临河视觉样板 · 当前暂停\nWASD / 方向键：移动　R：回院门附近\nTab：全景　F：跟随　+ / -：缩放\n1 / 2 或工具按钮：切换展示工具\n左键：检查地面指向；Esc / I：关闭本页\n仅验证画面、通路、遮挡与 UI；没有经营或保存。"
	pause_panel.add_child(label);pause_panel.hide()

func _select_slot(index: int) -> void:
	if paused or index<0 or index>1: return
	selected=index;actor.held_action=&"till" if index==0 else &"";actor.can_equipped=index==1
	_update_hud()
func toggle_pause() -> void:
	paused=not paused;actor.movement_locked=paused;pause_panel.visible=paused
	_update_hud()
func reset_player() -> void:
	actor.reset_to(to_world(Vector2(906,610)));actor.last_direction=Vector2.UP;actor.apply_facing(true)
	click_notice=0
func reset_camera() -> void:
	follow=false;camera.position=to_world(Vector2(640,400));camera.zoom=Vector2.ONE*scale_reference
func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo: return
	var code := int(event.physical_keycode) if event.physical_keycode!=0 else int(event.keycode)
	if code in [KEY_ESCAPE,KEY_I]: toggle_pause();get_viewport().set_input_as_handled();return
	if paused: return
	match code:
		KEY_R: reset_player();get_viewport().set_input_as_handled()
		KEY_TAB: reset_camera();get_viewport().set_input_as_handled()
		KEY_F: follow=not follow;get_viewport().set_input_as_handled()
		KEY_EQUAL,KEY_KP_ADD:
			camera.zoom=Vector2.ONE*minf(1.65,camera.zoom.x+0.1);get_viewport().set_input_as_handled()
		KEY_MINUS,KEY_KP_SUBTRACT:
			camera.zoom=Vector2.ONE*maxf(0.8,camera.zoom.x-0.1);get_viewport().set_input_as_handled()
		KEY_1: _select_slot(0);get_viewport().set_input_as_handled()
		KEY_2: _select_slot(1);get_viewport().set_input_as_handled()
func screen_to_world(point: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse()*point
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or event.button_index!=MOUSE_BUTTON_LEFT or not event.pressed or paused: return
	if hud.blocks_world(event.position): return
	click_count+=1;last_click=screen_to_world(event.position)
	last_click_walkable=can_stand(last_click);click_notice=1.4
	queue_redraw()
func can_stand(point: Vector2) -> bool:
	var shape := CircleShape2D.new();shape.radius=Params.BODY_RADIUS
	var query := PhysicsShapeQueryParameters2D.new();query.shape=shape;query.transform=Transform2D(0,point);query.collision_mask=1
	return get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()
func _process(delta: float) -> void:
	if not is_instance_valid(actor): return
	if follow and not paused: camera.position=actor.position
	click_notice=maxf(0,click_notice-delta)
	_sync_foregrounds();_update_hud();queue_redraw()
func _sync_foregrounds() -> void:
	var feet := to_reference(actor.position)
	var actor_rect: Rect2=actor.get_visual_rect_world()
	for id: String in foregrounds:
		var record: Dictionary=foregrounds[id];var part: Dictionary=record.data
		var depth: Array=part.depth
		var t := clampf((feet.x-float(depth[0]))/maxf(1.0,float(depth[2])-float(depth[0])),0,1)
		var boundary := lerpf(float(depth[1]),float(depth[3]),t)
		var behind := feet.y<boundary
		var sprite: Sprite2D=record.sprite
		sprite.z_index=5 if behind else -5
		var box := Rect2(to_world(Vector2(part.crop[0],part.crop[1])),to_world(Vector2(part.crop[2]-part.crop[0],part.crop[3]-part.crop[1])))
		var overlaps := behind and actor_rect.intersects(box)
		sprite.modulate.a=0.42 if overlaps else 1.0
		record.behind=behind;record.faded=overlaps
func _update_hud() -> void:
	if not is_instance_valid(hud): return
	var slots := [{"item_id":Params.HOE,"quantity":0},{"item_id":Params.CAN,"quantity":0},{"item_id":&"","quantity":0},{"item_id":&"","quantity":0}]
	hud.update_inventory({"selected":selected,"slots":slots})
	hud.update_info(1,"08:00","视觉样板" if language=="zh" else "Visual study",paused)
	var reference := to_reference(actor.position)
	var message := "R 回院门 · Tab 全景" if language=="zh" else "R reset · Tab overview"
	if reference.x>980 and reference.y>630: message="农场方向 · 本样板不切图" if language=="zh" else "Farm direction · no transition"
	elif reference.x<220 or (reference.y>590 and reference.x<800): message="岸带可走 · 不可入水" if language=="zh" else "Walk the bank · water blocked"
	if click_notice>0: message="地面指向有效（不自动走路）" if last_click_walkable else "此处不可站立（碰撞区域）"
	hud.set_context("",message,get_viewport().get_canvas_transform()*actor.position)
func _draw() -> void:
	if click_notice<=0: return
	var color := Color("6b8c6b") if last_click_walkable else Color("c28b81")
	draw_arc(last_click,12,0,TAU,32,color,1.8,true)
	draw_line(last_click-Vector2(4,0),last_click+Vector2(4,0),color,1.2,true)
	draw_line(last_click-Vector2(0,4),last_click+Vector2(0,4),color,1.2,true)

