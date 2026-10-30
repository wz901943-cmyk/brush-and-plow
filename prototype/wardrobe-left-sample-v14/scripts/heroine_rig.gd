extends Node2D
const Motion=preload("res://scripts/left_motion.gd")
const PARTS={"torso":Rect2(120,73,372,371),"sleeve":Rect2(657,43,216,421),"skirt":Rect2(984,155,474,298),"skin":Rect2(207,509,201,468),"pants":Rect2(669,500,222,483),"waist":Rect2(1066,614,364,227)}
const CAN_SCALE:=22.0/1223.0
const CAN_GRIP:=Vector2(1100,376)
const CAN_NOZZLE:=Vector2(79,567)
var phase:=0.0
var walking:=false
var locomotion_weight:=0.0
var outfit:=0
var action_age:=-1.0
var texture:Texture2D
var parts:Texture2D
var can_texture:Texture2D
var carrying_can:=false
var debug_feet:=false
var draw_state:Dictionary={}

func _ready()->void:
	texture=ImageTexture.create_from_image(Image.load_from_file("res://assets/source/approved-left-canvas.png"))
	parts=ImageTexture.create_from_image(Image.load_from_file("res://assets/source/rig-parts-v01.png"))
	can_texture=ImageTexture.create_from_image(Image.load_from_file("res://assets/source/watering-can-v02.png"))
	queue_redraw()

func set_outfit(value:int)->void:
	if value in [0,1]:
		outfit=value
		queue_redraw()

func sample_pose(p:float,moving:bool)->void:
	phase=fposmod(p,1.0)
	walking=moving
	locomotion_weight=1.0 if moving else 0.0
	queue_redraw()

func pose()->Dictionary:
	var result:Dictionary=Motion.pose(phase,true)
	for side in ["near","far"]:
		var rest:Dictionary=Motion.NEAR if side=="near" else Motion.FAR
		var hip:Vector2=Motion.world(rest.hip)+Vector2(0,Motion.WALK_DROP*locomotion_weight)
		var sole:Vector2=Motion.world(rest.sole).lerp(result[side].sole,locomotion_weight)
		var ankle:Vector2=sole-(rest.sole-rest.ankle)*Motion.SCALE
		result[side]=Motion.ik(hip,ankle,rest.hip.distance_to(rest.knee)*Motion.SCALE,rest.knee.distance_to(rest.ankle)*Motion.SCALE)
		result[side].sole=sole
		result[side].stance=walking and fposmod(phase+(0.5 if side=="far" else 0.0),1.0)<0.5
	result.body_offset=Vector2(0,Motion.WALK_DROP*locomotion_weight)
	return result

func _textured(uv:Array,vertices:Array,material:Texture2D=null)->void:
	if material==null:material=texture
	var normalized_uv:=PackedVector2Array()
	for point in uv:normalized_uv.append(point/Vector2(material.get_size()))
	draw_polygon(PackedVector2Array(vertices),PackedColorArray([Color.WHITE]),normalized_uv,material)

func _source(uv:Array,offset:Vector2=Vector2.ZERO)->void:
	var v:Array=[]
	for point in uv:v.append(Motion.world(point)+offset)
	_textured(uv,v)

func _piece(name:String,destination:Rect2,offset:Vector2)->void:
	var rect:Rect2=PARTS[name]
	var uv:Array=[rect.position,rect.position+Vector2(rect.size.x,0),rect.end,rect.position+Vector2(0,rect.size.y)]
	var src:Array=[destination.position,destination.position+Vector2(destination.size.x,0),destination.end,destination.position+Vector2(0,destination.size.y)]
	var v:Array=[]
	for point in src:v.append(Motion.world(point)+offset)
	_textured(uv,v,parts)

func _limb(name:String,rest:Dictionary,p:Dictionary,width:float,joint_fraction:float)->void:
	var rect:Rect2=PARTS[name]
	var rows:Array=[0.0,0.12,0.25,0.38,joint_fraction-0.07,joint_fraction,joint_fraction+0.07,0.76,0.88,1.0]
	rows.sort()
	var points:Array=[]
	var uvs:Array=[]
	for v in rows:
		var rest_center:Vector2=rest.hip.lerp(rest.knee,v/joint_fraction) if v<=joint_fraction else rest.knee.lerp(rest.ankle,(v-joint_fraction)/(1.0-joint_fraction))
		var lower_weight:float=smoothstep(joint_fraction-0.07,joint_fraction+0.07,v)
		for x in [0.0,0.5,1.0]:
			var src:Vector2=rest_center+Vector2((x-0.5)*width,0)
			var upper:Vector2=Motion.rigid(src,rest.hip,rest.knee,p.hip,p.knee)
			var lower:Vector2=Motion.rigid(src,rest.knee,rest.ankle,p.knee,p.ankle)
			points.append(upper.lerp(lower,lower_weight))
			uvs.append(rect.position+Vector2(x,v)*rect.size)
	for row in range(rows.size()-1):
		for col in range(2):
			var a:int=row*3+col
			for triangle in [[a,a+1,a+4],[a,a+4,a+3]]:
				_textured([uvs[triangle[0]],uvs[triangle[1]],uvs[triangle[2]]],[points[triangle[0]],points[triangle[1]],points[triangle[2]]],parts)

func _leg(p:Dictionary,far:bool)->void:
	var rest:Dictionary=Motion.FAR if far else Motion.NEAR
	_limb("skin" if outfit==0 else "pants",rest,p,(64.0 if outfit==0 else 78.0)*(0.78 if far else 1.0),0.55)
	var shoe:Array=[Vector2(286,594),Vector2(348,574),Vector2(375,583),Vector2(381,620),Vector2(377,642),Vector2(336,648),Vector2(294,648),Vector2(279,634),Vector2(280,611)] if far else [Vector2(295,650),Vector2(370,635),Vector2(428,648),Vector2(458,669),Vector2(465,708),Vector2(449,722),Vector2(315,722),Vector2(292,710),Vector2(290,683)]
	var vertices:Array=[]
	for u in shoe:vertices.append(p.sole+(u-rest.sole)*Motion.SCALE)
	_textured(shoe,vertices)

func pour_amount()->float:
	if action_age<0:return 0.0
	return smoothstep(0.0,0.16,action_age)*(1.0-smoothstep(0.68,0.90,action_age))

func arm_pose(far:bool=false)->Dictionary:
	var offset:Vector2=Vector2(0,Motion.WALK_DROP*locomotion_weight)
	var rest:Dictionary={"hip":Vector2(344,373),"knee":Vector2(352,448),"ankle":Vector2(340,518)} if far else {"hip":Vector2(426,373),"knee":Vector2(445,451),"ankle":Vector2(414,524)}
	var shoulder:Vector2=Motion.world(rest.hip)+offset
	var amount:float=0.0 if far else pour_amount()
	var wave:float=cos(TAU*phase)
	var sway:float=sin(TAU*phase)
	var holding:bool=not far and (carrying_can or action_age>=0.0)
	var hand_rest:Vector2=Motion.world(rest.ankle+Vector2(-8,16))+offset
	var target_grip:Vector2=hand_rest
	var hand_angle:=0.0
	var can_angle:=-0.08
	if holding:
		target_grip+=Vector2(0,-3.2)+Vector2(0.65*wave,-0.2*absf(sway))*locomotion_weight
		can_angle+=0.015*sway*locomotion_weight
		target_grip=target_grip.lerp(Vector2(-9.5,-24.0),amount)
		can_angle=lerpf(can_angle,-0.73,amount)
		hand_angle=can_angle
	else:
		# Opposite arm/leg phases; both arms settle with the actual locomotion weight.
		target_grip+=Vector2((-4.2 if far else 3.6)*wave,-1.4-0.5*absf(sway))*locomotion_weight
		hand_angle=-0.10*wave*locomotion_weight
	var wrist:Vector2=target_grip-(Vector2(-8,16)*Motion.SCALE).rotated(hand_angle)
	var p:Dictionary=Motion.ik(shoulder,wrist,rest.hip.distance_to(rest.knee)*Motion.SCALE,rest.knee.distance_to(rest.ankle)*Motion.SCALE)
	p.rest=rest
	p.grip=target_grip
	p.hand_angle=hand_angle
	p.can_angle=can_angle
	p.nozzle=target_grip+((CAN_NOZZLE-CAN_GRIP)*CAN_SCALE).rotated(can_angle)
	p.holding=holding
	return p

func _can(p:Dictionary)->void:
	if can_texture==null:return
	draw_set_transform(p.grip,p.can_angle)
	draw_texture_rect(can_texture,Rect2(-CAN_GRIP*CAN_SCALE,Vector2(can_texture.get_size())*CAN_SCALE),false)
	draw_set_transform(Vector2.ZERO)

func _arm(p:Dictionary,far:bool)->void:
	_limb("sleeve",p.rest,p,81.0 if far else 99.0,0.52)
	var hand_uv:Array=[Vector2(371,523),Vector2(433,523),Vector2(432,544),Vector2(422,558),Vector2(399,562),Vector2(378,554),Vector2(368,540)]
	var hand_vertices:Array=[]
	for point in hand_uv:hand_vertices.append(p.grip+((point-Vector2(406,540))*Motion.SCALE*(0.82 if far else 1.0)).rotated(p.hand_angle))
	_textured(hand_uv,hand_vertices)

func _draw()->void:
	if texture==null or parts==null:return
	draw_state=pose()
	draw_set_transform(Vector2(0,2),0,Vector2(1,0.32))
	draw_circle(Vector2.ZERO,12,Color(0.30,0.25,0.20,0.13))
	draw_set_transform(Vector2.ZERO)
	_arm(arm_pose(true),true)
	_leg(draw_state.far,true)
	_leg(draw_state.near,false)
	var body:Vector2=draw_state.body_offset
	if outfit==0:_piece("skirt",Rect2(274,466,229,89),body)
	else:_piece("waist",Rect2(333,466,124,62),body)
	_piece("torso",Rect2(294,341,190,154),body)
	var arm:Dictionary=arm_pose()
	if carrying_can or action_age>=0:_can(arm)
	_arm(arm,false)
	_source([Vector2(180,24),Vector2(590,24),Vector2(590,348),Vector2(180,348)],body)
	_source([Vector2(477,305),Vector2(481,334),Vector2(468,370),Vector2(446,393),Vector2(424,418),Vector2(410,452),Vector2(381,462),Vector2(354,445),Vector2(355,420),Vector2(368,397),Vector2(375,382),Vector2(373,362),Vector2(384,346),Vector2(399,327)],body)
	if debug_feet:
		for side in ["near","far"]:
			var p:Dictionary=draw_state[side]
			draw_circle(p.sole,0.7,Color("418d79") if p.stance else Color("c36c78"))
