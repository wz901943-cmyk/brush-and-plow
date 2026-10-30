extends "res://scripts/walk_base.gd"
signal effect_applied(kind:String,point:Vector2)
var specs:Dictionary
var action_textures:Dictionary={}
var action:String=""
var action_age:float=0
var action_frame:int=0
var action_target:=Vector2.ZERO
var effect_done:=false
var demo_paused:=false
var effects:Dictionary={"water":0,"hoe":0}
var particles:Array=[]
var next_drop:float=0.34

func _ready()->void:
	super._ready()
	specs=JSON.parse_string(FileAccess.get_file_as_string("res://source/actions.json"))
	for kind in ["water","hoe"]:
		var textures:Array[Texture2D]=[]
		for i in range(6):textures.append(load("res://assets/actions/%s/frame-%02d.png"%[kind,i]))
		action_textures[kind]=textures

func demo_target(side:float)->Vector2:
	var meta:Dictionary=specs.hoe
	var point:=Vector2(meta.contact_point[0]-meta.anchor[0],meta.contact_point[1]-meta.anchor[1])*float(meta.world_scale)
	if side>0:point.x=-point.x
	return global_position+point

func begin_action(kind:String,target:Vector2)->Error:
	if not specs.has(kind) or not target.is_finite():return ERR_INVALID_PARAMETER
	if action!="":return ERR_BUSY
	if demo_paused or not focused:return ERR_UNAVAILABLE
	if global_position.distance_to(target)>80:return ERR_INVALID_PARAMETER
	face(1 if target.x>global_position.x else -1)
	action=kind;action_age=0;action_frame=0;effect_done=false;action_target=target;particles.clear();next_drop=0.34
	velocity=Vector2.ZERO;moving=false;show_action_frame();queue_redraw();return OK

func show_action_frame()->void:
	var meta:Dictionary=specs[action]
	visual.texture=action_textures[action][action_frame]
	visual.offset=-Vector2(meta.anchor[0],meta.anchor[1]);visual.scale=Vector2.ONE*float(meta.world_scale)
	visual.flip_h=facing_right

func nozzle_at(frame:int)->Vector2:
	var meta:Dictionary=specs.water;var point:Array=meta.nozzles[str(frame)]
	var p:=Vector2(point[0]-meta.anchor[0],point[1]-meta.anchor[1])*float(meta.world_scale)
	if facing_right:p.x=-p.x
	return p

func advance_action(delta:float)->void:
	if action=="" or demo_paused or not focused:return
	var meta:Dictionary=specs[action];var duration:float=float(meta.action_ms)/1000.0
	var next_age:float=minf(duration,action_age+delta)
	if action=="water":
		while next_drop<=next_age+0.0000001 and next_drop<0.84-0.0000001:
			var frame:int=2 if next_drop<0.52 else 3
			particles.append({"born":next_drop,"from":nozzle_at(frame),"to":action_target-global_position,"seed":particles.size()})
			next_drop+=0.04
	action_age=next_age
	particles=particles.filter(func(p):return action_age-p.born<0.18 and action_age>=p.born)
	if not effect_done and action_age+0.0000001>=float(meta.effect_ms)/1000.0:
		effect_done=true;effects[action]+=1;effect_applied.emit(action,action_target)
	if action_age>=duration-0.0000001:
		finish_action();return
	var passed:float=0
	for i in range(6):
		passed+=float(meta.durations_ms[i])/1000.0
		if action_age<passed-0.0000001:action_frame=i;break
	show_action_frame();queue_redraw()

func finish_action()->void:
	action="";action_age=0;action_frame=0;particles.clear()
	visual.offset=-SOURCE_ANCHOR;visual.scale=Vector2.ONE*SOURCE_SCALE
	advance_pose(0,false);queue_redraw()

func cancel_action()->void:
	if action!="":finish_action()

func reset_at(point:Vector2)->void:
	cancel_action();demo_paused=false;effects={"water":0,"hoe":0};super.reset_at(point)

func _physics_process(delta:float)->void:
	if demo_paused or not focused:velocity=Vector2.ZERO;return
	if action!="":velocity=Vector2.ZERO;advance_action(delta)
	else:super._physics_process(delta)

func _draw()->void:
	draw_effects(self)

func draw_effects(canvas:CanvasItem)->void:
	for p in particles:
		var t:float=clampf((action_age-p.born)/0.18,0,1)
		var start:Vector2=p.from;var end:Vector2=p.to
		var side:float=1 if facing_right else -1
		var control:Vector2=start+Vector2(side*3.5,-1.8)
		var pos:Vector2=(1-t)*(1-t)*start+2*(1-t)*t*control+t*t*end
		pos+=Vector2(sin(float(p.seed)*2.1)*0.6*t*side,0)
		canvas.draw_line(pos-Vector2(side*0.3,0.8),pos+Vector2(side*0.3,0.8),Color("91bfd0"),1.1,true)
	if effect_done and action!="":
		var age:float=action_age-float(specs[action].effect_ms)/1000.0
		if age>=0 and age<0.16:
			var hit:Vector2=action_target-global_position
			for i in range(5):
				var v:=Vector2((i-2)*1.3,-absf(i-2)*0.7-0.5)*(1+age*5)
				canvas.draw_line(hit+v,hit+v+Vector2((i-2)*0.4,-0.7),Color("9bc4cc") if action=="water" else Color("a28863"),0.8,true)
