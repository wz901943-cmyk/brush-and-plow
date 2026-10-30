extends SceneTree
const Rig=preload("res://scripts/heroine_rig.gd")
const M=preload("res://scripts/left_motion.gd")
const Sample=preload("res://scripts/sample.gd")
var checks:Array=[]

func _initialize()->void:call_deferred("run")
func check(label:String,ok:bool)->void:
	checks.append({"name":label,"passed":ok})
	if not ok:push_error(label)
func frames(n:int)->void:
	for i in range(n):await physics_frame
func tap(code:int)->void:
	for down in [true,false]:
		var event=InputEventKey.new();event.physical_keycode=code;event.keycode=code;event.pressed=down
		Input.parse_input_event(event);await process_frame

func run()->void:
	var rig=Rig.new();root.add_child(rig)
	rig.sample_pose(0.0,true)
	var near0:Dictionary=rig.arm_pose();var far0:Dictionary=rig.arm_pose(true)
	rig.sample_pose(0.5,true)
	var near1:Dictionary=rig.arm_pose();var far1:Dictionary=rig.arm_pose(true)
	check("empty near arm visibly alternates",absf(near0.grip.x-near1.grip.x)>7.0)
	check("empty far arm visibly alternates",absf(far0.grip.x-far1.grip.x)>8.0)
	check("near and far arms counterphase",(near0.grip.x-near1.grip.x)*(far0.grip.x-far1.grip.x)<0.0)
	var nearfoot0:float=M.pose(0.0,true).near.sole.x;var nearfoot1:float=M.pose(0.5,true).near.sole.x
	check("near arm opposes near leg",(near0.grip.x-near1.grip.x)*(nearfoot0-nearfoot1)<0.0)
	var all_reachable:=true;var no_stretch:=true;var all_nozzles:=true;var outfit_same:=true
	var empty_range:=Vector2(INF,-INF);var carry_range:=Vector2(INF,-INF)
	for carry in [false,true]:
		rig.carrying_can=carry
		for i in range(241):
			rig.sample_pose(i/240.0,true)
			for far in [false,true]:
				var p:Dictionary=rig.arm_pose(far)
				all_reachable=all_reachable and p.reachable
				no_stretch=no_stretch and absf(p.hip.distance_to(p.knee)-p.lengths.x)<0.0001 and absf(p.knee.distance_to(p.ankle)-p.lengths.y)<0.0001
			var near:Dictionary=rig.arm_pose()
			if carry:carry_range=Vector2(minf(carry_range.x,near.grip.x),maxf(carry_range.y,near.grip.x))
			else:empty_range=Vector2(minf(empty_range.x,near.grip.x),maxf(empty_range.y,near.grip.x))
			rig.set_outfit(0);var p0:Dictionary=rig.arm_pose();var f0:Dictionary=rig.arm_pose(true)
			rig.set_outfit(1);outfit_same=outfit_same and p0==rig.arm_pose() and f0==rig.arm_pose(true)
			rig.set_outfit(0)
			var expected:Vector2=near.grip+((Rig.CAN_NOZZLE-Rig.CAN_GRIP)*Rig.CAN_SCALE).rotated(near.can_angle)
			all_nozzles=all_nozzles and near.nozzle.distance_to(expected)<0.0001
	check("both arms reachable across empty and carry cycles",all_reachable)
	check("arm bones do not stretch",no_stretch)
	check("carried hand sway less than one quarter empty",carry_range.y-carry_range.x<(empty_range.y-empty_range.x)*0.25)
	check("both outfits use identical arm poses",outfit_same)
	check("nozzle follows the illustrated can transform",all_nozzles)
	rig.sample_pose(0.0,false);rig.carrying_can=true
	all_reachable=true;all_nozzles=true
	for i in range(91):
		rig.action_age=i/100.0
		var p:Dictionary=rig.arm_pose()
		all_reachable=all_reachable and p.reachable
		var expected:Vector2=p.grip+((Rig.CAN_NOZZLE-Rig.CAN_GRIP)*Rig.CAN_SCALE).rotated(p.can_angle)
		all_nozzles=all_nozzles and expected.distance_to(p.nozzle)<0.0001
	check("water pose reachable through lift pour recover",all_reachable)
	check("water nozzle stays attached throughout pour",all_nozzles)
	var image=Image.load_from_file("res://assets/source/watering-can-v02.png")
	check("generated prop is transparent RGBA",image.get_format()==Image.FORMAT_RGBA8 and image.get_pixel(0,0).a==0.0)
	check("grip and nozzle anchors land on visible source art",image.get_pixelv(Rig.CAN_GRIP).a>0.5 and image.get_pixelv(Rig.CAN_NOZZLE).a>0.5)
	check("handle opening remains transparent",image.get_pixel(1100,570).a<0.05)
	check("prop source bytes preserved",FileAccess.get_sha256("res://assets/source/watering-can-v02.png")=="b4949a68718f3d9903f58066293783ee76dc93857e6c0a5c73ef307bef8033cb")
	rig.queue_free();await process_frame
	var app=Sample.new();root.add_child(app);await frames(3)
	check("sample initially empty handed",not app.rig.carrying_can)
	await tap(KEY_C);check("C normal route selects carry",app.rig.carrying_can)
	app.demo_walk=true;await frames(12)
	var phase:float=app.rig.phase;var grip:Vector2=app.rig.arm_pose().grip
	app.rig.set_outfit(1)
	check("outfit swap preserves carried walking phase",app.rig.phase==phase and app.rig.arm_pose().grip==grip and app.rig.carrying_can)
	app.manual_paused=true;var arm:Dictionary=app.rig.arm_pose();await frames(5)
	check("pause freezes arm and can pose",app.rig.phase==phase and app.rig.arm_pose()==arm)
	app.manual_paused=false;await tap(KEY_R);await frames(2)
	var count:int=app.water_count;var sound:int=app.sound_count
	await tap(KEY_SPACE);await frames(12)
	check("water normal route starts illustrated can action",app.age>=0 and app.rig.carrying_can and app.rig.arm_pose().holding)
	var before_age:float=app.age;await tap(KEY_C)
	check("carry toggle cannot hide can during pour",app.rig.carrying_can and app.age>=before_age)
	check("duplicate pour still refused",not app.request_water(0))
	app.rig.set_outfit(0);await frames(50)
	check("new arm can action commits and sounds once",app.water_count==count+1 and app.sound_count==sound+1 and app.age<0 and not app.audio.playing)
	check("no lingering water after action",Sample.droplets(app.rig.arm_pose().nozzle,app.patches[0],app.age).is_empty())
	var attempts:int=app.input_water_attempts
	var button:Button=app.toolbar.get_child(6)
	for down in [true,false]:
		var event=InputEventMouseButton.new();event.position=button.get_global_rect().get_center();event.global_position=event.position;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,true);await process_frame
	check("new carry button handles input without soil action",not app.rig.carrying_can and app.input_water_attempts==attempts)
	var failed:int=checks.filter(func(x):return not x.passed).size()
	var result:Dictionary={"passed":checks.size()-failed,"failed":failed,"checks":checks,"empty_near_hand_world_excursion":empty_range.y-empty_range.x,"carried_near_hand_world_excursion":carry_range.y-carry_range.x,"input":"Godot key/viewport events only; no native OS control","scope":"V14-02 arm/can difference; naturalness not certified"}
	FileAccess.open("res://.local-data/evidence/arms-can-check.json",FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print(JSON.stringify(result));app.queue_free();await process_frame;quit(0 if failed==0 else 1)
