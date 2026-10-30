extends SceneTree
var results:Array=[]
func check(name:String,ok:bool)->void:
	results.append({"name":name,"passed":ok})
	print(("PASS " if ok else "FAIL ")+name)
func key(code:int,pressed:bool)->void:
	var event:=InputEventKey.new();event.physical_keycode=code;event.keycode=code;event.pressed=pressed
	Input.parse_input_event(event)
func ticks(count:int)->void:
	for i in range(count):await physics_frame;await process_frame
func _initialize()->void:call_deferred("run")
func run()->void:
	var scene=load("res://main.tscn").instantiate();root.add_child(scene);await ticks(3)
	var p=scene.player
	var spec=JSON.parse_string(FileAccess.get_file_as_string("res://source/accepted-b.json"))
	check("exact eight accepted B asset hashes",range(8).all(func(i):return FileAccess.get_sha256("res://assets/walk-b/frame-%02d.png"%i)==spec.frame_sha256["frame-%02d.png"%i]))
	check("800ms 155 speed and 72/426 scale",is_equal_approx(p.CYCLE,0.8) and is_equal_approx(p.SPEED,155) and is_equal_approx(p.visual.scale.x,72.0/426.0))
	p.set_physics_process(false)
	var start=p.global_position;var collision_transform=p.foot_shape.transform;var shape_id=p.foot_shape.shape.get_instance_id()
	var original_rect=p.visual.get_rect()
	p.advance_pose(0,false);var indices:Array=[]
	for i in range(8):p.advance_pose(0.1,true);indices.append(p.frame_index)
	check("00..07 order repeats after 8x100ms",indices==[1,2,3,4,5,6,7,0] and is_zero_approx(p.walk_age))
	p.advance_pose(0.35,true);var age=p.walk_age;var texture_id=p.visual.texture.get_instance_id()
	p.face(1)
	check("right uses Sprite2D flip_h same frame and clock",p.visual.flip_h and p.visual.texture.get_instance_id()==texture_id and p.walk_age==age)
	p.face(-1)
	check("left restores original texture without rephasing",not p.visual.flip_h and p.visual.texture.get_instance_id()==texture_id and p.walk_age==age)
	check("shared 222,441 anchor and unchanged drawing rect",p.visual.offset==Vector2(-222,-441) and p.visual.get_rect()==original_rect and original_rect.position==Vector2(-222,-441))
	check("turning keeps foot root collider position shape",p.global_position==start and p.foot_shape.transform==collision_transform and p.foot_shape.shape.get_instance_id()==shape_id and is_equal_approx(p.foot_shape.shape.radius,6))
	p.advance_pose(0,false);p.set_physics_process(true)
	key(KEY_D,true);var x0:float=p.global_position.x;await ticks(24)
	check("physical D input moves right at configured speed",p.global_position.x>x0+45 and p.global_position.x<x0+90 and p.visual.flip_h and p.moving and is_equal_approx(p.velocity.x,155))
	var age_before:float=p.walk_age
	key(KEY_D,false);key(KEY_A,true);var x1:float=p.global_position.x;await ticks(3)
	check("physical A changes direction without resetting walk phase",p.global_position.x<x1 and not p.visual.flip_h and p.walk_age>age_before)
	key(KEY_A,false);await ticks(3);var stopped:float=p.global_position.x
	await ticks(4)
	check("release stops movement and frame playback",is_equal_approx(p.global_position.x,stopped) and not p.moving and p.frame_index==0)
	key(KEY_RIGHT,true);var x2:float=p.global_position.x;await ticks(4)
	check("right arrow maps to the same movement",p.global_position.x>x2 and p.visual.flip_h)
	key(KEY_RIGHT,false);key(KEY_LEFT,true);var x3:float=p.global_position.x;await ticks(4)
	check("left arrow maps to the same movement",p.global_position.x<x3 and not p.visual.flip_h)
	key(KEY_LEFT,false);await ticks(2)
	p.reset_at(Vector2(640,450));key(KEY_A,true);key(KEY_D,true);await ticks(4)
	check("opposite held keys cancel without jitter",is_equal_approx(p.global_position.x,640) and not p.moving)
	key(KEY_A,false);key(KEY_D,false);await ticks(2)
	p.reset_at(Vector2(1160,450));key(KEY_D,true);await ticks(15)
	check("right wall blocks and stops walking in place",p.global_position.x<=1164.1 and p.global_position.x>=1163.5 and not p.moving and p.frame_index==0)
	key(KEY_D,false);p.reset_at(Vector2(120,450));key(KEY_A,true);await ticks(15)
	check("left wall blocks with same collider",p.global_position.x>=115.9 and p.global_position.x<=1164.1 and not p.moving)
	key(KEY_A,false);await ticks(2)
	key(KEY_R,true);await ticks(2);key(KEY_R,false)
	check("R normal key route resets candidate position",p.global_position.distance_to(Vector2(640,450))<0.1)
	check("isolated user data path",OS.get_user_data_dir().replace("\\","/").contains("left-right-walk-b-v15/.local-data/profile"))
	var passed:int=results.filter(func(r):return r.passed).size()
	var receipt={"passed":passed,"total":results.size(),"results":results,"version":Engine.get_version_info().string,"user_dir":OS.get_user_data_dir(),"native_keyboard_tested":false,"input_route":"synthetic InputEventKey via Godot input and real physics loop"}
	var file=FileAccess.open("res://.local-data/evidence/left-right-tests.json",FileAccess.WRITE);file.store_string(JSON.stringify(receipt,"\t"));file.close()
	print("RESULT %d/%d"%[passed,results.size()]);quit(0 if passed==results.size() else 1)
