extends "res://tests/test_scene.gd"
const FX = preload("res://scripts/farm_feedback.gd")

func fixture(mature: bool=false, full: bool=false, direction: String="down") -> bool:
	if not game.modal_kind.is_empty():game._close_modal()
	game._cancel_action()
	var state: Dictionary=World.new_game().capture();state.region="farm";state.facing=direction
	var feet := Layout.tile_center(0)-Vector2(0,60)
	state.position=[feet.x,feet.y];state.inventory.selected=1
	if mature:state.day=2;state.plots[0].growth=1
	if full:
		state.inventory.slots[2]={"item_id":String(Params.SEED),"quantity":99}
		state.inventory.slots[3]={"item_id":String(Params.PRODUCE),"quantity":Params.PRODUCE_STACK}
	var decoded: Dictionary=World.from_snapshot(state)
	if not decoded.ok:check("valid_feedback_fixture",false);_finish();return false
	game._bind_world(decoded.world);game._load_region("farm",true);game.phase="idle"
	await frames(6)
	return true

func age(value: float) -> void:
	for i in 90:
		if game.action_age>=value or game.action_age<0:return
		await frames(1)

func begin_exit() -> bool:
	# Explicit lifecycle fixture near the existing portal, not a new walking test.
	game.player.position=game.region.portal_rect.get_center();game.portal_armed=true
	return game.try_exit()

func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("v13_profile_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/") and "internalv13farmfeedback" in OS.get_user_data_dir().to_lower())
	if not checks[0].passed:_finish();return
	game=Scene.instantiate();root.add_child(game);await frames(8)
	if not await fixture():return
	var audio_before: int=game.counters.audio
	await world_mouse(Layout.tile_center(0),true);await age(0.23)
	var fx: Node2D=game.region.feedback
	check("water_starts_only_after_tilt",game.action_kind==&"water" and fx.drops.size()>0 and not game.world.plot(0).watered)
	var first: Dictionary=fx.drops[0]
	check("first_drop_from_visible_rosette",first.source.distance_to(game.player.get_can_nozzle_world())<0.01)
	check("arc_starts_at_nozzle_and_ends_at_landing",FX.drop_position(first,0).distance_to(first.source)<0.001 and FX.drop_position(first,1).distance_to(first.landing)<0.001)
	check("short_arc_is_not_straight_jet",FX.drop_position(first,0.5).distance_to(first.source.lerp(first.landing,0.5))>3)
	var contained := true
	for row: Dictionary in fx.drops:
		contained=contained and row.tile==0 and game.region.tile_at(row.landing)==0
	check("all_water_landings_belong_to_selected_cell",contained)
	check("first_drop_duration_matches_existing_wet_cue",is_equal_approx(first.duration,float(game.ACTIONS[&"water"][0])-game.POUR_START))
	await age(0.28)
	check("no_early_wet_change",not game.world.plot(0).watered)
	await age(0.38)
	check("first_arrival_and_wet_state_coincide",game.world.plot(0).watered and fx.drops[0].age>=fx.drops[0].duration and game.counters.audio==audio_before+1)
	await tap(KEY_I)
	var frozen := JSON.stringify(fx.drops);var frozen_age: float=game.action_age
	await frames(20)
	check("inventory_pause_freezes_drops_action_and_audio",JSON.stringify(fx.drops)==frozen and game.action_age==frozen_age and game.water_sound.stream_paused)
	var emit_before: int=fx.next_emit
	await tap(KEY_ESCAPE);await frames(3)
	check("resume_advances_existing_flow_without_restarting_audio",fx.next_emit>=emit_before and game.counters.audio==audio_before+1 and not game.water_sound.stream_paused)
	await frames(65)
	check("normal_pour_end_has_no_residual_particles",game.action_age<0 and fx.drops.is_empty() and not game.water_sound.playing)
	await world_mouse(Layout.tile_center(0),true);await frames(20)
	check("already_wet_repeat_no_new_flow_or_audio",fx.drops.is_empty() and game.counters.audio==audio_before+1)
	# Compare each cardinal's rendered transform with the exposed emitter point.
	for direction: String in ["down","up","left","right"]:
		if not await fixture(false,false,direction):return
		await world_mouse(Layout.tile_center(0),true);await age(0.23)
		fx=game.region.feedback
		var pose: Dictionary=game.player.can_pose()
		var rotation := Transform2D(pose.angle*pose.side,Vector2.ZERO)
		var expected: Vector2=game.player.to_global(pose.anchor+rotation*Vector2(24*pose.side,-8))
		check("nozzle_matches_draw_transform_"+direction,game.player.facing==direction and game.player.get_can_nozzle_world().distance_to(expected)<0.001)
		check("emitted_origin_matches_current_can_"+direction,not fx.drops.is_empty() and fx.drops.back().source.distance_to(expected)<0.01)
	if not await fixture():return
	await world_mouse(Layout.tile_center(0),true);await age(0.24)
	fx=game.region.feedback
	var old_origin: Vector2=fx.drops[0].source
	key(KEY_D,true);await frames(4);key(KEY_D,false);await frames(1)
	check("emitter_follows_moving_visible_can",fx.drops.back().source.distance_to(game.player.get_can_nozzle_world())<6 and fx.drops.back().source.distance_to(old_origin)>2)
	check("old_bead_origin_does_not_teleport_with_player",fx.drops[0].source==old_origin)
	await tap(KEY_R);await frames(6)
	check("reset_clears_flow_without_false_water",game.region.feedback.drops.is_empty() and not game.water_sound.playing)
	if not await fixture(true):return
	var produced: int=game.world.total(Params.PRODUCE)
	await world_mouse(Layout.tile_center(0),true);await age(0.10)
	check("no_harvest_proxy_before_success_cue",game.region.feedback.harvests.is_empty() and game.world.plot(0).seed_id==Params.SEED)
	await age(0.20);fx=game.region.feedback
	check("success_keeps_proxy_while_item_and_plot_commit",fx.harvests.size()==1 and game.world.plot(0).seed_id==&"" and game.world.total(Params.PRODUCE)==produced+1)
	var proxy: Dictionary=fx.harvests[0]
	var pose_now := FX.harvest_pose(proxy)
	check("proxy_lifts_and_shrinks_original_crop",pose_now.center.y<proxy.center.y and pose_now.scale<Art_scale() and pose_now.alpha>0.8)
	await tap(KEY_I);var frozen_proxy := JSON.stringify(fx.harvests);await frames(15)
	check("harvest_visual_pauses_in_menu",JSON.stringify(fx.harvests)==frozen_proxy)
	await tap(KEY_ESCAPE);await frames(4)
	check("action_finishes_while_proxy_can_still_exist",game.action_age<0 and not fx.harvests.is_empty() and not game.player.movement_locked)
	await tap(KEY_1);await world_mouse(Layout.tile_center(1),true)
	check("proxy_does_not_delay_next_valid_input",game.action_kind==&"till" and game.world.inventory.get_selection().slot_index==0)
	await frames(45)
	check("proxy_cleanup_never_grants_second_item",fx.harvests.is_empty() and game.world.total(Params.PRODUCE)==produced+1)
	if not await fixture(true):return
	var harvest_before: int=game.counters.harvest
	await world_mouse(Layout.tile_center(0),true);await world_mouse(Layout.tile_center(0),true);await age(0.20)
	check("rapid_repeat_one_proxy_one_reward",game.region.feedback.harvests.size()==1 and game.world.total(Params.PRODUCE)==1 and game.counters.harvest==harvest_before+1)
	await frames(40)
	check("rapid_repeat_lifecycle_ends_cleanly",game.region.feedback.harvests.is_empty())
	if not await fixture(true,true):return
	var before_inventory := JSON.stringify(game.world.inventory.export_state());var before_plot := JSON.stringify(game.world.plot(0))
	audio_before=game.counters.audio
	await world_mouse(Layout.tile_center(0),true);await frames(25)
	check("full_bag_has_no_fake_harvest_animation",game.region.feedback.harvests.is_empty() and game.action_age<0)
	check("full_bag_preserves_crop_inventory_audio",JSON.stringify(game.world.plot(0))==before_plot and JSON.stringify(game.world.inventory.export_state())==before_inventory and game.counters.audio==audio_before)
	if not await fixture():return
	game.player.position-=Vector2(0,300)
	audio_before=game.counters.audio
	await world_mouse(Layout.tile_center(0),true);await frames(20)
	check("out_of_range_no_flow_audio_or_wet_state",game.region.feedback.drops.is_empty() and game.counters.audio==audio_before and not game.world.plot(0).watered)
	if not await fixture():return
	await world_mouse(Layout.tile_center(0),true);await age(0.24)
	var old_fx: WeakRef = weakref(game.region.feedback)
	check("water_transition_fixture_started",begin_exit())
	await frames(30)
	check("transition_frees_old_flow_and_stops_audio",old_fx.get_ref()==null and game.region.region_id=="courtyard" and game.region.feedback.drops.is_empty() and not game.water_sound.playing)
	check("cancel_before_landing_does_not_water",not game.world.plot(0).watered)
	if not await fixture(true):return
	await world_mouse(Layout.tile_center(0),true);await age(0.20)
	old_fx=weakref(game.region.feedback)
	check("harvest_transition_fixture_started",begin_exit())
	await frames(30)
	check("transition_cleans_proxy_without_new_reward",old_fx.get_ref()==null and game.region.feedback.harvests.is_empty() and game.world.total(Params.PRODUCE)==1)
	check("effects_not_serialized_as_game_state",not game.world.capture().has("feedback") and not game.world.capture().has("drops") and not game.world.capture().has("harvests"))
	_finish()

func Art_scale() -> float:return preload("res://scripts/farm_patch_art.gd").CROP_SCALE

func _finish() -> void:
	for code in held:key(code,false)
	var failures := 0
	for row: Dictionary in checks:
		if not row.passed:failures+=1
	var result := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,"method":"New feedback lifecycle/origin/commit-boundary checks with engine mouse/key events; direct state and portal-position fixtures, no old calendar/save suite or native desktop input","native_input":false}
	var f := FileAccess.open("res://.local-data/evidence/feedback-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(result,"\t"));f.close()
	print("FEEDBACK_TEST=",JSON.stringify(result))
	if is_instance_valid(game):game.free()
	quit(0 if failures==0 else 1)
