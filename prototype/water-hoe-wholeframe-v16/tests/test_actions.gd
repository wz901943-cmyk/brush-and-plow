extends SceneTree
var checks:Array=[]
func check(name:String,ok:bool)->void:
	checks.append({"name":name,"passed":ok});print(("PASS " if ok else "FAIL ")+name)
func ticks(n:int)->void:
	for i in range(n):await physics_frame;await process_frame
func key(code:int,pressed:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=pressed;Input.parse_input_event(e)
func mouse(scene,button:int,pressed:bool,world:Vector2)->void:
	var e:=InputEventMouseButton.new();e.button_index=button;e.pressed=pressed;e.position=scene.get_global_transform_with_canvas()*world;e.global_position=e.position;Input.parse_input_event(e)
func _initialize()->void:call_deferred("run")
func run()->void:
	root.size=Vector2i(1280,800)
	var scene=load("res://main.tscn").instantiate();root.add_child(scene);await ticks(3)
	var p=scene.player;p.set_physics_process(false)
	var collider_id=p.foot_shape.shape.get_instance_id();var foot_transform=p.foot_shape.transform
	var right=p.demo_target(1);var left=p.demo_target(-1)
	check("six whole textures per action and central foot anchor",p.action_textures.water.size()==6 and p.action_textures.hoe.size()==6 and Vector2(p.specs.water.canvas[0],p.specs.water.canvas[1])==Vector2(1024,896) and Vector2(p.specs.water.anchor[0],p.specs.water.anchor[1])==Vector2(512,820) and Vector2(p.specs.hoe.anchor[0],p.specs.hoe.anchor[1])==Vector2(512,820))
	check("water and hoe have independent 1200/900ms durations",p.specs.water.action_ms==1200 and p.specs.hoe.action_ms==900 and p.specs.water.effect_ms==520 and p.specs.hoe.effect_ms==520)
	check("unknown action and far target rejected without effect",p.begin_action("bad",left)==ERR_INVALID_PARAMETER and p.begin_action("water",Vector2(9999,9999))==ERR_INVALID_PARAMETER and p.effects.water==0)
	check("water begin succeeds and repeats rejected",p.begin_action("water",left)==OK and p.begin_action("water",left)==ERR_BUSY and p.begin_action("hoe",left)==ERR_BUSY)
	p.advance_action(0.34)
	check("first water particles start at painted nozzle in frame02",p.action_frame==2 and p.particles.size()==1 and p.particles[0].from.distance_to(p.nozzle_at(2))<0.0001 and p.effects.water==0)
	p.advance_action(0.179)
	check("water not applied before first landing",p.effects.water==0)
	p.advance_action(0.001)
	check("water applies exactly once at frame03 520ms",p.effects.water==1 and p.action_frame==3 and scene.marks.size()==1)
	p.advance_action(0.10);p.advance_action(0)
	check("water repeated updates do not settle twice",p.effects.water==1)
	var frozen:float=p.action_age;var count:int=p.particles.size();p.demo_paused=true;p.advance_action(0.3)
	p.focused=false;p.demo_paused=false;p.advance_action(0.3)
	check("pause and focus conditions both freeze action and drops",p.action_age==frozen and p.particles.size()==count and p.effects.water==1)
	p.demo_paused=true;p.focused=true;p.advance_action(0.3)
	check("focus return cannot clear manual pause",p.action_age==frozen)
	p.demo_paused=false;p.advance_action(0.7)
	check("water ends tool-free and clears particles",p.action=="" and p.visual.texture==p.frames[0] and p.visual.offset==Vector2(-222,-441) and p.particles.is_empty() and p.effects.water==1)
	p.begin_action("water",left);p.advance_action(0.3);p.cancel_action()
	check("cancel before effect does not apply",p.effects.water==1 and p.action=="" and p.particles.is_empty())
	p.begin_action("hoe",right);p.advance_action(0.519)
	check("hoe right direction uses same full-frame textures",p.visual.flip_h and p.visual.offset==Vector2(-512,-820) and p.visual.get_rect().size==Vector2(1024,896) and p.effects.hoe==0)
	p.advance_action(0.001)
	check("hoe contact frame04 applies once at520ms",p.effects.hoe==1 and p.action_frame==4)
	p.cancel_action();p.advance_action(1)
	check("cancel after contact never repeats or reverses effect",p.effects.hoe==1 and p.action=="" and p.visual.texture==p.frames[0])
	check("actions keep same foot collider root and speed",p.foot_shape.shape.get_instance_id()==collider_id and p.foot_shape.transform==foot_transform and is_equal_approx(p.SPEED,155))
	# Normal viewport mouse input, with no OS pointer movement.
	p.reset_at(Vector2(640,450));scene.marks.clear();scene.mouse_down={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
	mouse(scene,MOUSE_BUTTON_LEFT,true,Vector2(20,20));await ticks(1)
	check("invalid viewport click does not begin action",p.action=="" and p.effects.water==0)
	mouse(scene,MOUSE_BUTTON_LEFT,false,Vector2(20,20));mouse(scene,MOUSE_BUTTON_LEFT,true,p.demo_target(-1));await ticks(1)
	check("normal left click on displayed tile begins water",p.action=="water")
	var before:float=p.action_age;mouse(scene,MOUSE_BUTTON_LEFT,true,p.demo_target(-1));await ticks(1)
	check("held duplicate mouse-down does not restart",p.action_age==before)
	p.advance_action(1.2);mouse(scene,MOUSE_BUTTON_LEFT,true,p.demo_target(-1));await ticks(1)
	check("held button cannot restart after action ends",p.action=="" and p.effects.water==1)
	mouse(scene,MOUSE_BUTTON_LEFT,false,p.demo_target(-1));mouse(scene,MOUSE_BUTTON_RIGHT,true,p.demo_target(1));await ticks(1)
	check("normal right click begins mirrored hoe",p.action=="hoe" and p.facing_right)
	var hoe_started:bool=p.action=="hoe"
	if hoe_started:key(KEY_ESCAPE,true);await ticks(1);key(KEY_ESCAPE,false)
	check("Esc normal input cancels without new effect",hoe_started and p.action=="" and p.effects.hoe==0)
	mouse(scene,MOUSE_BUTTON_RIGHT,false,p.demo_target(1));p.reset_at(Vector2(640,450));scene.mouse_down={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
	p.set_physics_process(true);key(KEY_D,true);mouse(scene,MOUSE_BUTTON_LEFT,true,p.demo_target(-1));await ticks(3)
	var x:float=p.global_position.x
	check("held movement stays planted during action",p.action=="water" and is_equal_approx(x,640))
	await ticks(78)
	check("held movement resumes after action without releasing",p.action=="" and p.global_position.x>x+1 and p.facing_right and p.visual.texture in p.frames)
	key(KEY_D,false);mouse(scene,MOUSE_BUTTON_LEFT,false,p.demo_target(-1));key(KEY_R,true);await ticks(2);key(KEY_R,false)
	check("R resets current action and demonstration counters",p.action=="" and p.effects.water==0 and p.effects.hoe==0 and p.global_position.distance_to(Vector2(640,450))<0.1 and scene.marks.is_empty())
	check("profile isolated from old games",OS.get_user_data_dir().replace("\\","/").contains("water-hoe-wholeframe-v16/.local-data/profile"))
	var passed:int=checks.filter(func(r):return r.passed).size()
	var result={"passed":passed,"total":checks.size(),"checks":checks,"engine":Engine.get_version_info().string,"native_input":false,"input_route":"Godot synthetic viewport mouse/key events, real physics, action clock boundary checks"}
	var f=FileAccess.open("res://.local-data/evidence/action-tests.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
	print("RESULT %d/%d"%[passed,checks.size()]);quit(0 if passed==checks.size() else 1)
