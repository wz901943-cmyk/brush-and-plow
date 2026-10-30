extends "res://tests/test_scene.gd"
const FocusMain=preload("res://tests/focus_main.gd")
var visual_samples: Array=[]

func fixture(direction: String,kind: StringName,mature := false,full := false) -> void:
	hold([]);game.test_focused=true;game._cancel_action()
	if not game.modal_kind.is_empty():game._close_modal()
	var state: Dictionary=World.new_game().capture()
	state.region="farm";state.facing=direction
	var index := 0 if kind!=&"till" else 1
	var vector: Vector2={"down":Vector2.DOWN,"up":Vector2.UP,"left":Vector2.LEFT,"right":Vector2.RIGHT}[direction]
	var feet := Layout.tile_center(index)-vector*60
	state.position=[feet.x,feet.y];state.inventory.selected=1 if kind==&"water" else 0
	if mature:state.day=2;state.plots[0].growth=1
	if full:
		state.inventory.slots[2]={"item_id":String(Params.SEED),"quantity":99}
		state.inventory.slots[3]={"item_id":String(Params.PRODUCE),"quantity":Params.PRODUCE_STACK}
	var decoded: Dictionary=World.from_snapshot(state);assert(decoded.ok)
	game._bind_world(decoded.world);game._load_region("farm",true);game.phase="idle"
	await frames(4)

func until_end() -> void:
	for i in 120:
		if game.action_age<0:return
		await frames(1)

func _run() -> void:
	game=FocusMain.new();root.add_child(game);await frames(8)
	check("separate_profile",OS.get_user_data_dir().contains("InternalV18WholeActions") and OS.get_user_data_dir().replace("\\","/").begins_with(OS.get_environment("APPDATA").replace("\\","/")+"/"))
	check("owned_can_and_no_idle_tool_animation",game.world.can_picked and game.world.total(Params.CAN)==1 and game.player.whole_kind.is_empty())
	check("normal_key_route_home_to_farm_with_held_portal_input",await to_farm())
	var p=game.player
	hold([KEY_A]);await frames(12)
	check("left_B_actual_motion_800ms_155_72",p.b_walking and p.sprite.texture in p.b_frames and is_equal_approx(p.B_CYCLE,0.8) and is_equal_approx(p.SPEED,155) and is_equal_approx(p.B_SCALE*426,72) and not p.sprite.flip_h)
	var collider=game.player.get_child(0).shape
	hold([KEY_D]);await frames(8)
	check("right_reuses_same_B_textures_with_mirror_and_collider",p.b_walking and p.sprite.texture in p.b_frames and p.sprite.flip_h and collider==p.get_child(0).shape)
	hold([]);await frames(3);check("idle_removes_mirror_and_restores_static_pose",not p.walking and p.sprite.texture==p.TEXTURE and not p.sprite.flip_h)
	for direction: String in ["down","up","left","right"]:
		for kind: StringName in [&"water",&"till"]:
			await fixture(direction,kind)
			var index := 0 if kind==&"water" else 1
			var start: Vector2=p.position
			var count: int=game.counters[String(kind)]
			await world_mouse(Layout.tile_center(index),true)
			check(direction+"_"+String(kind)+"_left_click_selected_tool_starts_whole_frame",p.whole_kind==String(kind) and p.whole_direction==direction and p.sprite.texture in p.whole_textures and p.sprite.flip_h==(direction=="right"))
			var timing: Vector2=game._action_timing(kind)
			var source_hit: Vector2=p.painted_contact()
			if kind!=&"water" or p.has_baked_water():
				visual_samples.append({"direction":direction,"kind":String(kind),"method":"baked_source_contact","target":str(Layout.tile_center(index)),"source_contact":str(source_hit),"gap_world":source_hit.distance_to(Layout.tile_center(index)),"painted_contact_inside_selected_tile":game.region.tile_at(source_hit)==index,"effect_seconds":timing.x,"duration_seconds":timing.y})
			# Movement is held during an action; it must not drag the baked frame.
			hold([KEY_D]);await frames(3)
			check(direction+"_"+String(kind)+"_feet_and_direction_locked_while_busy",p.position.distance_to(start)<0.01 and p.whole_direction==direction)
			await tap(KEY_3);check(direction+"_"+String(kind)+"_busy_tool_change_rejected",game.world.selected_action()==kind)
			hold([]);await until_end()
			check(direction+"_"+String(kind)+"_single_commit_and_empty_hands_after_end",game.counters[String(kind)]==count+1 and p.whole_kind.is_empty() and p.sprite.texture==p.TEXTURE and not game.water_sound.playing)
	await fixture("down",&"water")
	await world_mouse(Layout.tile_center(0),true);await frames(25)
	var age: float=game.action_age;var count_audio: int=game.counters.audio
	await tap(KEY_I);age=game.action_age;await frames(16)
	check("inventory_freezes_full_frame_action_and_audio",game.action_age==age and game.water_sound.stream_paused)
	game.test_focused=false;game._close_modal();await frames(10)
	check("focus_pause_survives_menu_close",game.action_age==age and game.water_sound.stream_paused)
	game.test_focused=true;await frames(3)
	check("resume_does_not_restart_sound",game.action_age>age and game.counters.audio==count_audio)
	await until_end()
	await fixture("down",&"water")
	await world_mouse(Layout.tile_center(0),true);await frames(4);await tap(KEY_R);await frames(6)
	check("reset_before_keyframe_no_wet_or_residual_tool",not game.world.plot(0).watered and p.whole_kind.is_empty() and not game.water_sound.playing)
	await fixture("left",&"till");await world_mouse(Layout.tile_center(1),true);await frames(40)
	check("commit_occurs_at_hoe_contact",game.world.plot(1).tilled)
	await tap(KEY_R);await frames(6)
	check("reset_after_keyframe_keeps_one_committed_till",game.world.plot(1).tilled and p.whole_kind.is_empty())
	await fixture("down",&"water")
	await world_mouse(Layout.tile_center(0),true)
	for i in 5:await world_mouse(Layout.tile_center(0),true)
	var before: int=game.counters.water;await until_end()
	check("rapid_clicks_do_not_duplicate_water_commit",game.counters.water==before+1 and game.world.plot(0).watered)
	await fixture("down",&"water",true,true)
	var original:=JSON.stringify(game.world.capture());await world_mouse(Layout.tile_center(0),true);await frames(30)
	check("full_bag_preserves_mature_crop_without_action",game.world.plot(0).seed_id==Params.SEED and game.world.total(Params.PRODUCE)==Params.PRODUCE_STACK and game.action_age<0 and p.whole_kind.is_empty())
	await fixture("down",&"water",true)
	await world_mouse(Layout.tile_center(0),true);await frames(30)
	check("mature_left_click_still_harvests_once",game.world.total(Params.PRODUCE)==1 and game.world.plot(0).seed_id==&"" and p.whole_kind.is_empty())
	await tap(KEY_F6);var snapshot: Dictionary=game.world.capture();await tap(KEY_F7);await button("confirm");await frames(5)
	check("save_load_preserves_farm_inventory_day_and_no_action_pose",game.world.capture().plots==snapshot.plots and game.world.capture().inventory==snapshot.inventory and game.world.day==snapshot.day and p.whole_kind.is_empty())
	await tap(KEY_F7);await button("confirm");await frames(5)
	check("repeated_load_does_not_duplicate_produce_or_tools",game.world.total(Params.PRODUCE)==1 and game.world.total(Params.CAN)==1)
	var misses := 0
	for row: Dictionary in visual_samples:
		if not row.painted_contact_inside_selected_tile:misses+=1
	var evidence:=FileAccess.open("res://.local-data/evidence/CONTACT_GAPS.json",FileAccess.WRITE)
	evidence.store_string(JSON.stringify({"source_contact_samples":visual_samples,"mismatched_cases":misses,"formal_animation_target_alignment_passed":misses==0,"native_input":false},"\t"));evidence.close()
	_finish()
