extends SceneTree
var checks:Array=[]
func check(name:String,ok:bool)->void:
	checks.append({"name":name,"passed":ok});print(("PASS " if ok else "FAIL ")+name)
func ticks(n:int)->void:
	for i in range(n):await physics_frame;await process_frame
func key(code:int,pressed:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=pressed;Input.parse_input_event(e)
func mouse(scene,button:int,pressed:bool,point:Vector2)->void:
	var e:=InputEventMouseButton.new();e.button_index=button;e.pressed=pressed;e.position=scene.get_global_transform_with_canvas()*point;e.global_position=e.position;Input.parse_input_event(e)
func _initialize()->void:call_deferred("run")
func run()->void:
	root.size=Vector2i(1280,800)
	var scene=load("res://main.tscn").instantiate();root.add_child(scene);await ticks(2)
	var p=scene.player;p.set_physics_process(false)
	var collider_id=p.foot_shape.shape.get_instance_id();var foot_transform=p.foot_shape.transform;var point:Vector2=p.global_position
	var manifest=JSON.parse_string(FileAccess.get_file_as_string("res://source/cloud-manifest.json"))
	var hashes_ok:=true
	for group in manifest.animations:
		for f in manifest.animations[group].frames:
			if FileAccess.get_sha256("res://assets/front-back/%s/frame-%02d.png"%[group,f.index])!=f.sha256:hashes_ok=false
	check("24 imported frames byte-identical to verified package",hashes_ok)
	check("default front neutral without mirror",p.selected_direction=="front" and p.visual.texture==p.neutrals.front and not p.visual.flip_h)
	var cases:Array=[]
	for direction in ["front","back"]:
		for kind in ["water","hoe"]:
			p.reset_at(Vector2(640,450));p.select_direction(direction);scene.marks.clear()
			var spec:Dictionary=p.specs[kind];var expected_ms:float=float(spec.effect_ms)
			var target:Vector2=p.contact_for(kind)
			var delta:=Vector2(spec.contact_point[0]-320,spec.contact_point[1]-565)*(72.0/485.0)
			var mapped:bool=target.distance_to(p.global_position+delta)<0.0001
			var started:bool=p.begin_action(kind,target)==OK
			var scale_ok:bool=is_equal_approx(p.visual.scale.x,72.0/485.0) and p.visual.offset==Vector2(-320,-565) and not p.visual.flip_h
			p.advance_action((expected_ms-1)/1000.0)
			var no_early:bool=p.effects[kind]==0
			p.advance_action(0.001)
			var one:bool=p.effects[kind]==1 and scene.marks.size()==1 and scene.marks[0].point.distance_to(target)<0.0001
			var expected_frame:int=2 if direction=="back" and kind=="water" else 3
			var keyframe_ok:bool=p.action_frame==expected_frame
			var locked:bool=p.select_direction("right")==ERR_BUSY and p.selected_direction==direction
			p.advance_action(0);var before:float=p.action_age;p.demo_paused=true;p.advance_action(1.0)
			var frozen:bool=p.action_age==before;p.demo_paused=false
			p.advance_action(2.0)
			var ended:bool=p.action=="" and p.effects[kind]==1 and p.visual.texture==p.neutrals[direction] and p.particles.is_empty()
			var physics_same:bool=p.global_position==point and p.foot_shape.shape.get_instance_id()==collider_id and p.foot_shape.transform==foot_transform
			check(direction+" "+kind+" source scale/anchor and painted contact registration",started and scale_ok and mapped)
			check(direction+" "+kind+" one event at manifest keyframe",no_early and one and keyframe_ok)
			check(direction+" "+kind+" busy lock pause and tool-free ending",locked and frozen and ended and physics_same)
			cases.append({"direction":direction,"kind":kind,"duration_ms":spec.action_ms,"effect_ms":spec.effect_ms,"effect_frame":expected_frame,"relative_contact_world":delta,"scale":72.0/485.0,"world_body_height":485*(72.0/485.0)})
	# Cancellation with the new neutral restore and no duplicated baked effects.
	p.reset_at(point);p.select_direction("back");p.begin_action("water",p.contact_for("water"));p.advance_action(0.2);p.cancel_action()
	check("cancel before keypoint restores back empty hands with no effect",p.action=="" and p.effects.water==0 and p.visual.texture==p.neutrals.back and p.particles.is_empty())
	p.begin_action("hoe",p.contact_for("hoe"));p.advance_action(0.52);p.cancel_action();p.advance_action(1)
	check("cancel after contact preserves exactly one notification",p.effects.hoe==1 and p.action=="" and p.visual.texture==p.neutrals.back)
	# Exercise the new direction keys and click mapping through viewport events.
	p.reset_at(point);scene.marks.clear();scene.mouse_down={MOUSE_BUTTON_LEFT:false,MOUSE_BUTTON_RIGHT:false}
	key(KEY_3,true);await ticks(1);key(KEY_3,false)
	check("key3 selects true front asset",p.selected_direction=="front" and p.visual.texture==p.neutrals.front)
	mouse(scene,MOUSE_BUTTON_LEFT,true,p.contact_for("water"));await ticks(1)
	check("front mouse water starts selected real direction frames",p.action=="water" and p.visual.texture.resource_path.contains("front-watering") and not p.visual.flip_h)
	key(KEY_4,true);await ticks(1);key(KEY_4,false)
	check("direction key cannot switch a busy action",p.selected_direction=="front" and p.action=="water")
	p.advance_action(1.4);mouse(scene,MOUSE_BUTTON_LEFT,true,p.contact_for("water"));await ticks(1)
	check("held mouse cannot replay after tool-free end",p.action=="" and p.effects.water==1)
	mouse(scene,MOUSE_BUTTON_LEFT,false,p.contact_for("water"));key(KEY_4,true);await ticks(1);key(KEY_4,false)
	mouse(scene,MOUSE_BUTTON_RIGHT,true,p.contact_for("hoe"));await ticks(1)
	check("key4 and right mouse use true back hoe frames",p.selected_direction=="back" and p.action=="hoe" and p.visual.texture.resource_path.contains("back-hoeing") and not p.visual.flip_h)
	p.cancel_action();mouse(scene,MOUSE_BUTTON_RIGHT,false,p.contact_for("hoe"))
	check("baked effects add no extra live particles",p.particles.is_empty())
	p.select_direction("front");p.set_physics_process(true);key(KEY_D,true);var start_x:float=p.global_position.x;await ticks(3);key(KEY_D,false);await ticks(1);p.set_physics_process(false)
	check("horizontal movement returns to preserved B side walk",p.selected_direction=="right" and p.global_position.x>start_x and p.visual.texture in p.frames)
	p.reset_at(point);p.select_direction("left");p.begin_action("water",p.contact_for("water"));p.advance_action(0.52)
	check("side action single compatibility smoke unchanged",p.specs.water.action_ms==1200 and p.effects.water==1 and p.visual.texture.resource_path.contains("actions/water"))
	p.cancel_action();p.select_direction("back")
	var back_delta:Vector2=p.contact_for("water")-p.global_position
	check("back forward-right limitation explicitly retained",back_delta.x>25 and back_delta.y<0 and back_delta.y>-15)
	check("isolated V17 profile",OS.get_user_data_dir().replace("\\","/").contains("water-hoe-front-back-v17/.local-data/profile"))
	var passed:int=checks.filter(func(c):return c.passed).size()
	var result={"passed":passed,"total":checks.size(),"checks":checks,"cases":cases,"engine":Engine.get_version_info().string,"native_input_tested":false,"formal_world_tile_mapping_passed":false,"water_effect_times_equal_across_front_back":false,"known_limitations":["Back contact is forward-right, not a straight north world tile.","Front first clear water landing580ms; back380ms, preserved from source manifest."]}
	var f=FileAccess.open("res://.local-data/evidence/front-back-tests.json",FileAccess.WRITE);f.store_string(JSON.stringify(result,"\t"));f.close()
	print("RESULT %d/%d"%[passed,checks.size()]);quit(0 if passed==checks.size() else 1)
