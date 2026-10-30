extends CharacterBody2D
const SPEED:float=155.0
const SOURCE_ANCHOR:=Vector2(222,441)
const SOURCE_SCALE:float=72.0/426.0
const CYCLE:float=0.8
const HOLD:float=0.1
var frames:Array[Texture2D]=[]
var visual:Sprite2D
var foot_shape:CollisionShape2D
var facing_right:=false
var walk_age:float=0.0
var frame_index:int=0
var moving:=false
var focused:=true

func _ready()->void:
	ensure_actions()
	for i in range(8):
		var texture:Texture2D=load("res://assets/walk-b/frame-%02d.png"%i)
		assert(texture!=null)
		frames.append(texture)
	visual=Sprite2D.new();visual.centered=false;visual.offset=-SOURCE_ANCHOR
	visual.scale=Vector2.ONE*SOURCE_SCALE;visual.texture=frames[0];add_child(visual)
	foot_shape=CollisionShape2D.new();var circle:=CircleShape2D.new();circle.radius=6.0
	foot_shape.shape=circle;foot_shape.position=Vector2(0,-4);add_child(foot_shape)
	collision_layer=1;collision_mask=1

static func ensure_actions()->void:
	for data in [["b_left",KEY_A,KEY_LEFT],["b_right",KEY_D,KEY_RIGHT]]:
		if not InputMap.has_action(data[0]):
			InputMap.add_action(data[0])
			for code in [data[1],data[2]]:
				var key:=InputEventKey.new();key.physical_keycode=code;InputMap.action_add_event(data[0],key)

func face(direction:float)->void:
	if direction!=0:
		facing_right=direction>0
		visual.flip_h=facing_right

func advance_pose(delta:float,actually_moving:bool)->void:
	moving=actually_moving
	if moving:
		walk_age=fposmod(walk_age+delta,CYCLE)
		if walk_age>=CYCLE-0.0000001:walk_age=0.0
		frame_index=int(floor((walk_age+0.0000001)/HOLD))%8
	else:
		walk_age=0;frame_index=0
	visual.texture=frames[frame_index]

func _physics_process(delta:float)->void:
	var direction:float=Input.get_axis("b_left","b_right") if focused else 0.0
	face(direction)
	velocity=Vector2(direction*SPEED,0)
	var before:=global_position
	move_and_slide()
	advance_pose(delta,absf(global_position.x-before.x)>0.001)

func reset_at(point:Vector2)->void:
	global_position=point;velocity=Vector2.ZERO;advance_pose(0,false)

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused=false;Input.action_release("b_left");Input.action_release("b_right")
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:focused=true
