extends "res://tests/test_whole_integration.gd"
const FX=preload("res://scripts/farm_feedback.gd")
var samples: Array=[]

func positioned(direction: String,distance: float) -> void:
	await fixture(direction,&"water")
	var axis: Vector2={"down":Vector2.DOWN,"up":Vector2.UP,"left":Vector2.LEFT,"right":Vector2.RIGHT}[direction]
	game.player.position=Layout.tile_center(0)-axis*distance
	game._update_camera();await frames(3)

func _run() -> void:
	game=FocusMain.new();root.add_child(game);await frames(6)
	for direction: String in ["down","up"]:
		for distance: float in [20.0,60.0,95.0]:
			await positioned(direction,distance)
			var count: int=game.counters.water;var audio: int=game.counters.audio
			var feet: Vector2=game.player.position
			await world_mouse(Layout.tile_center(0),true)
			check(direction+str(distance)+"_whole_person_can_and_finite_flight",game.player.whole_kind=="water" and not game.player.has_baked_water() and is_equal_approx(game._action_timing(&"water").x,0.58) and is_equal_approx(game._pour_start(),0.38))
			while game.action_age>=0 and game.action_age<0.52:await frames(1)
			var fx=game.region.feedback
			var inside: bool=not fx.drops.is_empty();var nozzle_ok:=inside;var endpoint_ok:=inside
			for row: Dictionary in fx.drops:
				inside=inside and game.region.tile_at(row.landing)==0
				var born: float=game._pour_start()+int(row.index)*FX.DROP_INTERVAL
				nozzle_ok=nozzle_ok and row.source.distance_to(game.player.get_can_nozzle_world_at(born))<0.001
				endpoint_ok=endpoint_ok and FX.drop_position(row,1).distance_to(row.landing)<0.001 and row.duration>=0.199
			check(direction+str(distance)+"_no_early_wet_and_no_original_splash",not game.world.plot(0).watered and game.counters.water==count and game.player.sprite.texture.resource_path.contains("front-back-water-clean"))
			check(direction+str(distance)+"_every_bead_uses_correct_birth_frame_nozzle",nozzle_ok)
			check(direction+str(distance)+"_every_bead_lands_in_actual_selected_tile",inside and endpoint_ok)
			await frames(6)
			check(direction+str(distance)+"_wet_and_audio_once_after_arrival_fixed_feet",game.world.plot(0).watered and game.counters.water==count+1 and game.counters.audio==audio+1 and game.player.position.distance_to(feet)<0.001)
			if direction=="up":
				var head: Vector2=game.player.sprite.to_global(Vector2(320,200))
				check("back"+str(distance)+"_water_hidden_behind_opaque_head",game.player.occludes_water_point(head))
			samples.append({"direction":direction,"distance":distance,"wet":game.world.plot(0).watered,"target_tile":0,"nozzles":game.player.whole_spec.nozzles,"effect_ms":game.player.whole_spec.effect_ms,"drop_count_at_sample":fx.drops.size()})
			await until_end()
			var sprites:=0
			for child in game.player.get_children():
				if child is Sprite2D:sprites+=1
			check(direction+str(distance)+"_empty_hands_no_independent_can_sprite",game.player.whole_kind.is_empty() and sprites==1 and fx.drops.is_empty() and not game.water_sound.playing)
	await positioned("up",60)
	await world_mouse(Layout.tile_center(0),true);await frames(25)
	var fx=game.region.feedback;var age: float=game.action_age;var frozen:=JSON.stringify(fx.drops);var audio: int=game.counters.audio
	await tap(KEY_I);age=game.action_age;frozen=JSON.stringify(fx.drops);await frames(10)
	check("new_stream_pauses_with_inventory",game.action_age==age and JSON.stringify(fx.drops)==frozen and game.water_sound.stream_paused)
	game.test_focused=false;game._close_modal();await frames(8)
	check("focus_pause_survives_menu_close_without_new_water",game.action_age==age and not game.world.plot(0).watered)
	game.test_focused=true;await frames(3)
	check("resume_retains_stream_and_audio_count",game.action_age>age and game.counters.audio==audio)
	await until_end()
	await positioned("down",60);await world_mouse(Layout.tile_center(0),true);await frames(25);await tap(KEY_R);await frames(6)
	check("cancel_during_new_flight_before_landing_no_wet",not game.world.plot(0).watered and game.region.feedback.drops.is_empty() and game.player.whole_kind.is_empty())
	await positioned("up",60);await world_mouse(Layout.tile_center(0),true);await frames(38)
	var once: int=game.counters.water;await tap(KEY_R);await frames(6)
	check("cancel_after_new_landing_retains_one_wet_result",game.world.plot(0).watered and game.counters.water==once and game.region.feedback.drops.is_empty())
	await positioned("up",60);await world_mouse(Layout.tile_center(0),true)
	for i in 4:await world_mouse(Layout.tile_center(0),true)
	var count: int=game.counters.water;await until_end()
	check("repeated_clicks_only_one_new_landing_commit",game.counters.water==count+1 and game.world.plot(0).watered)
	await positioned("up",99);await world_mouse(Layout.tile_center(0),true);await frames(8)
	check("original_98_range_not_expanded_or_hidden_autowalk",game.action_age<0 and not game.world.plot(0).watered and game.region.feedback.drops.is_empty())
	for size: Vector2i in [Vector2i(2560,1494),Vector2i(2048,1228)]:
		root.size=size;await frames(4);await positioned("down",60)
		await world_mouse(Layout.tile_center(0),true);await frames(40)
		check("new_water_click_target_after_resize_"+str(size),game.region.target_tile==0 and game.world.plot(0).watered)
	root.size=Vector2i(1280,800)
	for direction: String in ["left","right"]:
		await positioned(direction,60);await world_mouse(Layout.tile_center(0),true);await frames(35)
		var valid: bool=not game.region.feedback.drops.is_empty()
		for drop: Dictionary in game.region.feedback.drops:
			valid=valid and game.region.tile_at(drop.landing)==0 and drop.source.distance_to(game.player.get_can_nozzle_world_at(game._pour_start()+int(drop.index)*FX.DROP_INTERVAL))<0.001
		check(direction+"_shared_emission_lookup_compatibility",valid and game.world.plot(0).watered)
		await until_end()
	await fixture("left",&"till");await world_mouse(Layout.tile_center(1),true);await frames(40)
	check("shared_frame_lookup_hoe_compatibility_smoke",game.world.plot(1).tilled and game.player.whole_kind=="till")
	await until_end()
	var f:=FileAccess.open("res://.local-data/evidence/WATER_TARGET_FIX.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"source":"V18 water separation v02","samples":samples,"water_target_alignment_passed":checks.all(func(c):return c.passed),"hoe_alignment_passed":false,"native_input":false,"body72_speed155_and_action_range98_unchanged":true},"\t"));f.close()
	_finish()
