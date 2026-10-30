extends Node2D
## Ephemeral display only. No model, inventory, audio or save mutations.
const Art = preload("res://scripts/farm_patch_art.gd")
const Geo = preload("res://scripts/geometry.gd")
const HARVEST_SECONDS := 0.42
const DROP_COUNT := 18
const DROP_INTERVAL := 0.024
const SPLASH_SECONDS := 0.10
var harvests: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var next_emit := 0
var pour_tile := -1
var last_pour_age := -1.0
var water_actor: Node2D

func start_harvest(tile: int, center: Vector2) -> void:
	harvests.append({"tile":tile,"center":center,"age":0.0})
	queue_redraw()

func clear_water() -> void:
	drops.clear()
	next_emit=0;pour_tile=-1;last_pour_age=-1.0
	queue_redraw()

func clear_all() -> void:
	harvests.clear()
	clear_water()

func advance_frame(delta: float, paused: bool, phase: String, actor: Node2D,
		water_age: float, tile: int, target: Vector2, pour_start: float, first_land: float) -> void:
	if phase!="idle":clear_all();return
	if paused:return
	water_actor=actor
	for row: Dictionary in harvests:row.age+=delta
	for i in range(harvests.size()-1,-1,-1):
		if harvests[i].age>=HARVEST_SECONDS:harvests.remove_at(i)
	if water_age<0 or tile<0:
		clear_water();return
	if actor.has_baked_water():
		clear_water();return # Do not double-render the source's baked stream.
	if tile!=pour_tile or water_age<last_pour_age:
		clear_water();pour_tile=tile
	for row: Dictionary in drops:row.age+=delta
	for i in range(drops.size()-1,-1,-1):
		if drops[i].age>=drops[i].duration+SPLASH_SECONDS:drops.remove_at(i)
	while next_emit<DROP_COUNT and water_age>=pour_start+next_emit*DROP_INTERVAL:
		var emitted := pour_start+next_emit*DROP_INTERVAL
		if not actor.whole_kind.is_empty() and emitted>=float(actor.whole_spec.stream_end_ms)/1000.0:
			next_emit=DROP_COUNT;break
		var source: Vector2=actor.get_can_nozzle_world_at(emitted)
		var landing := target+Geo.project(Vector2(sin(next_emit*2.4)*6,cos(next_emit*1.7)*4))
		# First bead arrives at the existing wet-soil commit time. Later beads
		# fan only within this selected tile; no continuous ray/beam is drawn.
		var duration := first_land-pour_start+(next_emit%3)*0.01
		drops.append({"index":next_emit,"tile":tile,"source":source,"landing":landing,
			"control":source.lerp(landing,0.5)+Vector2(0,-10),"age":water_age-emitted,"duration":duration})
		next_emit+=1
	last_pour_age=water_age
	queue_redraw()

static func drop_position(row: Dictionary, fraction: float) -> Vector2:
	var t := clampf(fraction,0,1)
	return row.source*(1-t)*(1-t)+row.control*2*(1-t)*t+row.landing*t*t

static func harvest_pose(row: Dictionary) -> Dictionary:
	var t := clampf(float(row.age)/HARVEST_SECONDS,0,1)
	return {"center":row.center+Vector2(0,-14*sin(t*PI/2)),
		"scale":Art.CROP_SCALE*lerpf(1.0,0.18,t*t),"alpha":1.0-smoothstep(0.42,1.0,t)}

func _draw() -> void:
	for row: Dictionary in harvests:
		var pose := harvest_pose(row)
		var texture: Texture2D=Art.CROPS[&"mature"]
		var center := to_local(pose.center)
		var size: Vector2=texture.get_size()*pose.scale
		draw_texture_rect(texture,Rect2(center-Art.CROP_ANCHOR*pose.scale,size),false,Color(1,1,1,pose.alpha))
		var t := clampf(float(row.age)/HARVEST_SECONDS,0,1)
		for i in 3:
			var leaf := to_local(row.center)+Vector2((i-1)*10*t,-5-12*t+5*t*t)
			var points := PackedVector2Array([leaf+Vector2(-2,0),leaf+Vector2(0,-1.4),leaf+Vector2(2,0),leaf+Vector2(0,1.4)])
			draw_colored_polygon(points,Color(0.63,0.74,0.48,(1-t)*0.7))
	for row: Dictionary in drops:
		var progress: float=row.age/row.duration
		if progress<1:
			var world_point := drop_position(row,progress)
			if is_instance_valid(water_actor) and water_actor.occludes_water_point(world_point):continue
			var point := to_local(world_point)
			var tangent: Vector2=(row.control-row.source)*(1-progress)+(row.landing-row.control)*progress
			tangent=tangent.normalized() if tangent.length_squared()>0.01 else Vector2.DOWN
			draw_line(point-tangent*1.3,point+tangent*1.3,Color("a5cfcc"),1.7,true)
			draw_circle(point,0.8,Color("dfefdf"))
		elif int(row.index)%3==0:
			var t := clampf((row.age-row.duration)/SPLASH_SECONDS,0,1)
			var ring := PackedVector2Array()
			for i in 13:
				var angle := TAU*i/12.0
				ring.append(to_local(row.landing)+Vector2(cos(angle),sin(angle)*0.38)*(1+3*t))
			for i in ring.size()-1:
				var hidden: bool=is_instance_valid(water_actor) and (water_actor.occludes_water_point(to_global(ring[i])) or water_actor.occludes_water_point(to_global(ring[i+1])))
				if not hidden:draw_line(ring[i],ring[i+1],Color(0.66,0.82,0.79,(1-t)*0.7),1,true)
