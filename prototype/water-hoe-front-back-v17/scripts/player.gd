extends "res://scripts/side_player.gd"
var selected_direction:String="left"
var front_back:Dictionary={}
var front_back_textures:Dictionary={}
var neutrals:Dictionary={}
var side_specs:Dictionary={}
var side_textures:Dictionary={}

func _ready()->void:
	super._ready()
	side_specs=specs.duplicate(true);side_textures=action_textures.duplicate()
	front_back=JSON.parse_string(FileAccess.get_file_as_string("res://source/front-back.json")).groups
	for direction in ["front","back"]:
		front_back_textures[direction]={}
		for kind in ["water","hoe"]:
			var group:String=front_back[direction][kind].source_group
			var textures:Array[Texture2D]=[]
			for i in range(6):textures.append(load("res://assets/front-back/%s/frame-%02d.png"%[group,i]))
			front_back_textures[direction][kind]=textures
		neutrals[direction]=front_back_textures[direction].water[0]
	select_direction("front")

func is_front_back()->bool:return selected_direction=="front" or selected_direction=="back"

func select_direction(direction:String)->Error:
	if action!="":return ERR_BUSY
	if direction not in ["left","right","front","back"]:return ERR_INVALID_PARAMETER
	selected_direction=direction
	if is_front_back():
		specs=front_back[direction].duplicate(true);action_textures=front_back_textures[direction].duplicate();facing_right=false
	else:
		specs=side_specs.duplicate(true);action_textures=side_textures.duplicate();facing_right=direction=="right"
	visual.flip_h=facing_right;show_neutral();return OK

func show_neutral()->void:
	if is_front_back():
		var meta:Dictionary=specs.water
		visual.texture=neutrals[selected_direction];visual.offset=-Vector2(meta.anchor[0],meta.anchor[1]);visual.scale=Vector2.ONE*float(meta.world_scale);visual.flip_h=false
	else:
		visual.offset=-SOURCE_ANCHOR;visual.scale=Vector2.ONE*SOURCE_SCALE;visual.texture=frames[0];visual.flip_h=facing_right

func face(direction:float)->void:
	if is_front_back():facing_right=false;visual.flip_h=false
	else:
		super.face(direction)
		if direction!=0:selected_direction="right" if direction>0 else "left"

func contact_for(kind:String)->Vector2:
	if not is_front_back():return super.demo_target(1 if selected_direction=="right" else -1)
	var meta:Dictionary=specs[kind]
	return global_position+Vector2(meta.contact_point[0]-meta.anchor[0],meta.contact_point[1]-meta.anchor[1])*float(meta.world_scale)

func direction_reference()->Vector2:
	var vector:Vector2={"front":Vector2.DOWN,"back":Vector2.UP,"left":Vector2.LEFT,"right":Vector2.RIGHT}[selected_direction]
	return global_position+vector*28.0

func demo_target(_side:float=0)->Vector2:return contact_for("water")

func advance_action(delta:float)->void:
	if not is_front_back():super.advance_action(delta);return
	if action=="" or demo_paused or not focused:return
	var meta:Dictionary=specs[action];var duration:float=float(meta.action_ms)/1000.0
	action_age=minf(duration,action_age+maxf(delta,0));particles.clear()
	if not effect_done and action_age+0.0000001>=float(meta.effect_ms)/1000.0:
		effect_done=true;effects[action]+=1;effect_applied.emit(action,action_target)
	if action_age>=duration-0.0000001:finish_action();return
	var end:float=0
	for i in range(6):
		end+=float(meta.durations_ms[i])/1000.0
		if action_age<end-0.0000001:action_frame=i;break
	show_action_frame();queue_redraw()

func finish_action()->void:
	super.finish_action();show_neutral()

func reset_at(point:Vector2)->void:
	super.reset_at(point);show_neutral()

func _physics_process(delta:float)->void:
	if action=="" and is_front_back() and focused and not demo_paused:
		var input_direction:float=Input.get_axis("b_left","b_right")
		if input_direction!=0:select_direction("right" if input_direction>0 else "left")
	super._physics_process(delta)
	if action=="" and not moving and is_front_back():show_neutral()

func draw_effects(canvas:CanvasItem)->void:
	if is_front_back():return # Source PNGs already contain all water/chips.
	super.draw_effects(canvas)
