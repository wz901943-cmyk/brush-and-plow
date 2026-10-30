extends "res://scripts/base_actor.gd"
## Whole-character candidate. No separate runtime can/hoe sprite or idle tool.
const B_ANCHOR := Vector2(222,441)
const B_SCALE := 72.0/426.0
const B_CYCLE := 0.8
var b_frames: Array[Texture2D]=[]
var b_age := 0.0
var b_walking := false
var b_direction := ""
var action_data: Dictionary={}
var action_frames: Dictionary={}
var whole_kind := ""
var whole_direction := ""
var whole_frame := 0
var whole_age := 0.0
var whole_target := Vector2.ZERO
var whole_spec: Dictionary={}
var whole_textures: Array=[]
var texture_bounds: Dictionary={}
var water_alpha: Dictionary={}

func _ready() -> void:
	super._ready()
	for i in 8:b_frames.append(load("res://assets/walk-b/frame-%02d.png"%i))
	for texture: Texture2D in b_frames:texture_bounds[texture]=texture.get_image().get_used_rect()
	var side: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/whole-actions/actions.json"))
	var fb: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/whole-actions/front-back.json")).groups
	var water_edit: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/water-separation-v02/manifest.json"))
	for direction: String in ["left","right","down","up"]:
		action_data[direction]={};action_frames[direction]={}
		for kind: String in ["water","till"]:
			var source_kind := "water" if kind=="water" else "hoe"
			var is_side := direction in ["left","right"]
			var group := "front" if direction=="down" else "back"
			var spec: Dictionary=(side[source_kind] if is_side else fb[group][source_kind]).duplicate(true)
			spec["stream_start_ms"]=int(side.water.stream_start_ms) if is_side else int(spec.events.spout_water_on_ms) if kind=="water" else 0
			spec["stream_end_ms"]=int(side.water.stream_end_ms) if is_side else int(spec.events.water_off_ms) if kind=="water" else 0
			spec["baked_water"]=not is_side and kind=="water"
			if not is_side and kind=="water":
				var override: Dictionary=water_edit.runtime_overrides[spec.source_group]
				for key: String in ["effect_ms","stream_start_ms","stream_end_ms"]:spec[key]=override[key]
				spec["baked_water"]=false;spec["nozzles"]={}
				for cell: Dictionary in water_edit.cells:
					if cell.group==spec.source_group:spec.nozzles[str(int(cell.frame))]=cell.nozzle_exit_px
			if is_side and kind=="water":spec["contact_point"]=side.hoe.contact_point
			action_data[direction][kind]=spec
			var textures: Array=[]
			for i in 6:
				var path := "res://assets/whole-actions/side/%s/frame-%02d.png"%[source_kind,i] if is_side else "res://assets/whole-actions/front-back/%s/frame-%02d.png"%[spec.source_group,i]
				if not is_side and kind=="water" and i in [2,3]:path="res://assets/whole-actions/front-back-water-clean/%s/frame-%02d.png"%[spec.source_group,i]
				textures.append(load(path))
			action_frames[direction][kind]=textures
			for texture: Texture2D in textures:
				if not texture_bounds.has(texture):texture_bounds[texture]=texture.get_image().get_used_rect()
				if direction=="up" and kind=="water":water_alpha[texture]=texture.get_image()

func _physics_process(delta: float) -> void:
	var previous := b_walking
	var old_direction := b_direction
	walk_cycle=float(walk_definition.loop_duration_ms)/1000.0
	super._physics_process(delta)
	if not whole_kind.is_empty():
		b_walking=false;_show_whole();return
	var focused := DisplayServer.get_name()=="headless" or get_window().has_focus()
	if facing in ["left","right"] and actual_speed>WALK_MIN_SPEED and raw_input_vector().length_squared()>0.001 and not movement_locked and focused:
		b_walking=true;b_direction=facing
		b_age=fmod(b_age+delta,B_CYCLE) if previous and old_direction==facing else 0.0
		walking=true;walk_age=b_age;walk_cycle=B_CYCLE;walk_frame=mini(7,int(b_age/0.1))
		sprite.region_enabled=false;sprite.texture=b_frames[walk_frame];sprite.flip_h=facing=="right"
		sprite.scale=Vector2.ONE*B_SCALE;sprite.position=-B_ANCHOR*B_SCALE
	else:b_walking=false;b_age=0

func apply_facing(force := false) -> void:
	if not whole_kind.is_empty():_show_whole();return
	super.apply_facing(force)
	if is_instance_valid(sprite):sprite.flip_h=false

func begin_whole(kind: StringName,target: Vector2) -> void:
	if kind not in [&"water",&"till"]:return
	stop_walk();b_walking=false;b_age=0
	last_direction=target-global_position;facing=direction_for(last_direction)
	whole_kind=String(kind);whole_direction=facing;whole_age=0;whole_frame=0;whole_target=target
	whole_spec=action_data[facing][whole_kind];whole_textures=action_frames[facing][whole_kind].duplicate()
	velocity=Vector2.ZERO;movement_locked=true;_show_whole()

func pose_whole(age: float) -> void:
	if whole_kind.is_empty():return
	whole_age=age
	whole_frame=frame_index_at(age)
	_show_whole()

func frame_index_at(age: float) -> int:
	var remaining := maxf(0,age)*1000.0
	for i in 6:
		if remaining<float(whole_spec.durations_ms[i]):return i
		remaining-=float(whole_spec.durations_ms[i])
	return 5

func _show_whole() -> void:
	if not is_instance_valid(sprite) or whole_spec.is_empty():return
	sprite.region_enabled=false;sprite.texture=whole_textures[whole_frame]
	sprite.flip_h=whole_direction=="right"
	var anchor: Array=whole_spec.anchor
	sprite.scale=Vector2.ONE*float(whole_spec.world_scale)
	sprite.position=-Vector2(anchor[0],anchor[1])*sprite.scale.x
	walking=false;walk_frame=-1

func end_whole() -> void:
	whole_kind="";whole_spec={};whole_textures.clear();whole_age=0;whole_frame=0
	b_walking=false;b_age=0
	apply_facing(true)

func timing_for(kind: StringName) -> Vector2:
	if not whole_kind.is_empty() and String(kind)==whole_kind:return Vector2(float(whole_spec.effect_ms),float(whole_spec.action_ms))/1000.0
	return Vector2.ZERO

func painted_contact() -> Vector2:
	# Original fixed source contact for diagnostics; retargeted water uses the
	# feedback droplets' actual landing positions, not this legacy source sample.
	if whole_kind.is_empty():return global_position
	var p: Array=whole_spec.contact_point;var a: Array=whole_spec.anchor
	var offset := Vector2(p[0]-a[0],p[1]-a[1])*float(whole_spec.world_scale)
	if whole_direction=="right":offset.x=-offset.x
	return global_position+offset

func has_baked_water() -> bool:
	return whole_kind=="water" and bool(whole_spec.get("baked_water",false))

func get_can_nozzle_world() -> Vector2:
	return get_can_nozzle_world_at(whole_age)

func get_can_nozzle_world_at(age: float) -> Vector2:
	if whole_kind!="water":return global_position
	var key := "2" if frame_index_at(age)<3 else "3"
	var nozzle: Array=whole_spec.nozzles[key];var anchor: Array=whole_spec.anchor
	var p:=Vector2(nozzle[0]-anchor[0],nozzle[1]-anchor[1])*float(whole_spec.world_scale)
	if whole_direction=="right":p.x=-p.x
	return to_global(p)

func occludes_water_point(point: Vector2) -> bool:
	if whole_kind!="water" or whole_direction!="up" or not water_alpha.has(sprite.texture):return false
	var pixel:=Vector2i(sprite.to_local(point))
	var alpha: Image=water_alpha[sprite.texture]
	if pixel.x<0 or pixel.y<0 or pixel.x>=alpha.get_width() or pixel.y>=alpha.get_height():return false
	return alpha.get_pixelv(pixel).a>0.25

func get_visual_rect_world() -> Rect2:
	if not whole_kind.is_empty() or b_walking:
		var bounds: Rect2i=texture_bounds[sprite.texture]
		var a := -sprite.position/sprite.scale
		var r := Rect2((Vector2(bounds.position)-a)*sprite.scale,Vector2(bounds.size)*sprite.scale)
		if sprite.flip_h:r.position.x=-r.end.x
		return get_global_transform()*r
	return super.get_visual_rect_world()

func sample_info() -> Dictionary:
	var info := super.sample_info()
	if b_walking or not whole_kind.is_empty():
		var anchor := B_ANCHOR if b_walking else Vector2(whole_spec.anchor[0],whole_spec.anchor[1])
		info.anchor_original=[anchor.x,anchor.y];info.anchor_region=[anchor.x,anchor.y]
		info.anchor_error=sprite.to_global(anchor).distance_to(global_position)
		info.walk_cycle=B_CYCLE if b_walking else walk_cycle
		info.static_body=false;info["whole_action"]=whole_kind
	return info

func _draw_overlays() -> void:
	# Existing tea/debug drawing is retained. Tools appear only inside whole frames.
	var old_can := can_equipped;var old_tool := held_action
	can_equipped=false;held_action=&""
	super._draw_overlays()
	can_equipped=old_can;held_action=old_tool
