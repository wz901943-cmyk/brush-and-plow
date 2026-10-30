extends SceneTree
const Sample=preload("res://scripts/sample.gd")
const M=preload("res://scripts/left_motion.gd")
var app:Node2D
var checks:Array=[]

func _initialize()->void:call_deferred("run")

func check(label:String,passed:bool)->void:
	checks.append({"name":label,"passed":passed})
	if not passed:push_error(label)

func frames(n:int)->void:
	for i in range(n):await physics_frame

func key(code:int,down:bool)->void:
	var event=InputEventKey.new();event.physical_keycode=code;event.keycode=code;event.pressed=down
	Input.parse_input_event(event)
	await process_frame

func tap(code:int)->void:
	await key(code,true);await key(code,false)

func click(position:Vector2)->void:
	var motion=InputEventMouseMotion.new();motion.position=position;motion.global_position=position
	root.push_input(motion,true)
	for down in [true,false]:
		var event=InputEventMouseButton.new();event.position=position;event.global_position=position;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,true)
		await process_frame

func run()->void:
	app=Sample.new();root.add_child(app);await frames(3)
	check("two presets share 155/72",M.SPEED==155.0 and M.HEIGHT==72.0 and app.rig.outfit==0)
	check("approved audio loaded",app.audio.stream!=null)
	var initial:Vector2=app.actor.position
	await key(KEY_A,true);await frames(20)
	check("normal key route moves left",app.actor.position.x<initial.x-35.0 and app.rig.walking)
	var phase:float=app.rig.phase
	app.rig.set_outfit(1)
	check("outfit switch preserves walk phase",app.rig.phase==phase and app.rig.outfit==1)
	await key(KEY_A,false);await frames(10)
	phase=app.rig.phase;await frames(5)
	check("release settles with no idle stepping",not app.rig.walking and app.rig.locomotion_weight==0.0 and app.rig.phase==phase)
	await tap(KEY_R);await frames(2)
	check("R position reset keeps chosen outfit",app.actor.position==Vector2.ZERO and app.rig.outfit==1)
	var water:int=app.water_count;var sound:int=app.sound_count
	check("empty target rejected",not app.request_water(-1))
	check("out of range rejected",not app.request_water(2))
	check("invalid attempts have no side effects",app.water_count==water and app.sound_count==sound and app.age<0)
	await tap(KEY_SPACE);await frames(12)
	check("space normal route starts action",app.age>0 and app.sound_count==sound+1 and app.water_count==water)
	var age:float=app.age;var arm:Dictionary=app.rig.arm_pose()
	app.rig.set_outfit(0)
	check("switch during pour preserves clock and hand",app.age==age and app.rig.arm_pose().grip==arm.grip and app.sound_count==sound+1)
	check("duplicate action refused",not app.request_water(0))
	await tap(KEY_P);age=app.age
	app._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(4)
	check("combined pause freezes action",app.age==age and app.audio.stream_paused)
	await tap(KEY_P);await frames(3)
	check("focus still keeps audio paused",app.age==age and app.audio.stream_paused)
	app._notification(NOTIFICATION_APPLICATION_FOCUS_IN);await frames(50)
	check("resume commits once and clears sound",app.age<0 and app.water_count==water+1 and app.sound_count==sound+1 and app.wet.has(0) and not app.audio.playing)
	for outfit in [0,1]:
		app.rig.set_outfit(outfit)
		for i in range(91):
			app.rig.action_age=i/100.0
			var p:Dictionary=app.rig.arm_pose()
			if not p.reachable:check("arm reachable outfit %d at %d"%[outfit,i],false)
			if p.nozzle.distance_to(p.grip+((app.rig.CAN_NOZZLE-app.rig.CAN_GRIP)*app.rig.CAN_SCALE).rotated(p.can_angle))>0.0001:check("muzzle mismatch",false)
	app.rig.action_age=-1.0
	check("both sleeves reachable through full pour",not checks.any(func(x):return not x.passed))
	check("no residual particles after pour",Sample.droplets(Vector2.ZERO,Vector2(-60,12),-1.0).is_empty() and Sample.droplets(Vector2.ZERO,Vector2(-60,12),0.90).is_empty())
	check("first emitted droplet starts at real muzzle",Sample.droplets(Vector2(-25,-20),Vector2(-60,12),Sample.SOUND_START)[0]==Vector2(-25,-20))
	await tap(KEY_R);await frames(2)
	var attempts:int=app.input_water_attempts
	var button:Button=app.toolbar.get_child(0)
	await click(button.get_global_rect().get_center());await frames(2)
	check("button selects outfit without world click",app.rig.outfit==0 and app.input_water_attempts==attempts and app.age<0)
	var world_position:Vector2=app.patches[0]
	await click(app.get_canvas_transform()*world_position);await frames(3)
	check("pointer click hits soil through canvas transform",app.age>=0.0 and app.input_water_attempts==attempts+1)
	age=app.age;var selected:int=app.target
	await click(app.get_canvas_transform()*world_position)
	check("rapid second click does not restart",app.age>=age and app.target==selected)
	await frames(57)
	check("repeated clicks add one landing",app.water_count==water+2)
	await tap(KEY_TAB);await frames(2)
	await click(app.get_canvas_transform()*world_position);await frames(2)
	check("3x camera pointer route works",app.age>=0.0 and app.camera.zoom==Vector2.ONE*3.3)
	await tap(KEY_R);await frames(2)
	check("reset cancels before landing",app.age<0 and app.water_count==water+2 and not app.audio.playing)
	await key(KEY_A,true);await frames(160);phase=app.rig.phase;await frames(12)
	check("wall blocks actor",app.actor.position.x>-356.6 and app.actor.position.x<-350.0)
	check("blocked movement does not animate",not app.rig.walking and app.rig.phase==phase and app.rig.locomotion_weight==0.0)
	await key(KEY_A,false)
	await tap(KEY_R);await frames(2)
	for dimensions in [Vector2i(1600,900),Vector2i(900,900)]:
		root.size=dimensions;app._sync_camera();await frames(3)
		attempts=app.input_water_attempts
		await click(app.get_canvas_transform()*app.patches[0]);await frames(2)
		check("resized viewport soil click %s"%dimensions,app.age>=0 and app.input_water_attempts==attempts+1)
		await tap(KEY_R);await frames(2)
	app.rig.set_outfit(0)
	var first_pose:Dictionary=app.rig.pose();var first_arm:Dictionary=app.rig.arm_pose()
	var first_root:Vector2=app.actor.position;var first_phase:float=app.rig.phase
	app.rig.set_outfit(1)
	check("outfit root and foot sockets identical",app.rig.pose()==first_pose and app.rig.arm_pose()==first_arm and app.actor.position==first_root and app.rig.phase==first_phase)
	var failed:int=checks.filter(func(x):return not x.passed).size()
	var result:Dictionary={"passed":checks.size()-failed,"failed":failed,"checks":checks,"input":"Godot InputEvent key + viewport pointer injection; not native OS control","scope":"only V14 sample; no production gameplay/calendar/save tests"}
	FileAccess.open("res://.local-data/evidence/sample-check.json",FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print(JSON.stringify(result))
	app.queue_free();await process_frame
	quit(0 if failed==0 else 1)
