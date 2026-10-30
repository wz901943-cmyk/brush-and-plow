extends "res://tests/test_whole_integration.gd"

func _run() -> void:
	game=FocusMain.new();root.add_child(game);await frames(6)
	await fixture("down",&"till")
	var at: Vector2=root.get_final_transform()*(root.get_canvas_transform()*Layout.tile_center(1))
	var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=true
	Input.parse_input_event(e);await frames(2);e=e.duplicate();e.pressed=false;Input.parse_input_event(e);await frames(2)
	check("sample_right_button_does_not_replace_game_tool_input",game.action_age<0 and not game.world.plot(1).tilled)
	var clicked: int=game.counters.clicks
	await mouse_at(root.get_final_transform()*game.compact_hud.hotbar[1].get_global_rect().get_center(),true)
	check("tool_ui_click_does_not_fall_through_to_world",game.world.selected_action()==&"water" and game.counters.clicks==clicked and game.action_age<0)
	for direction: String in ["left","right"]:
		await fixture(direction,&"water")
		await world_mouse(Layout.tile_center(0),true);await frames(23)
		var fx=game.region.feedback
		check(direction+"_stream_from_current_whole_frame_nozzle",not fx.drops.is_empty() and fx.drops.back().source.distance_to(game.player.get_can_nozzle_world())<0.01)
		var inside: bool=not fx.drops.is_empty()
		for row: Dictionary in fx.drops:inside=inside and game.region.tile_at(row.landing)==0
		check(direction+"_stream_lands_in_selected_tile_at_manifest_time",inside and is_equal_approx(fx.drops[0].duration,0.18))
	await fixture("down",&"water")
	await world_mouse(Layout.tile_center(0),true)
	var start: Vector2=game.player.position
	hold([KEY_D]);await frames(4)
	check("held_move_does_not_drag_action_sprite",game.player.position.distance_to(start)<0.01)
	await until_end();await frames(8)
	check("held_move_resumes_after_action_without_release",game.player.position.distance_to(start)>8 and game.player.b_walking)
	hold([])
	await fixture("down",&"water")
	await world_mouse(Layout.tile_center(0),true);await frames(4)
	var saved: int=game.counters.save
	await tap(KEY_F6);check("busy_save_rejected_without_serializing_pose",game.counters.save==saved and not FileAccess.file_exists(game.slot.path))
	var frozen_age: float=game.action_age
	game.left_press_active=true;game.test_focused=false;game.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT);await frames(4)
	check("simulated_focus_loss_clears_stale_mouse_press",not game.left_press_active and game.action_age==frozen_age and (not game.water_sound.playing or game.water_sound.stream_paused))
	game.test_focused=true
	game.player.position=game.region.portal_rect.get_center();game.portal_armed=true
	var water: int=game.counters.water
	check("transition_cancels_active_whole_action",game.try_exit() and game.player.whole_kind.is_empty())
	await frames(45)
	check("transition_has_no_late_water_or_tool_residue",game.world.region_id=="courtyard" and game.counters.water==water and game.player.whole_kind.is_empty() and not game.water_sound.playing)
	await fixture("left",&"water")
	var pair: Array=Layout.wall_lines("farm").back()
	var mid: Vector2=(pair[0]+pair[1])*0.5
	var normal: Vector2=(Layout.tile_center(0)-mid).normalized()
	game.player.position=mid+normal*(Params.BODY_RADIUS+0.3);game.player.driven=true;game.player.drive_vector=-normal
	await frames(25)
	check("blocked_wall_motion_does_not_walk_in_place",game.player.actual_speed<game.player.WALK_MIN_SPEED and not game.player.walking)
	game.player.driven=false;game.player.drive_vector=Vector2.ZERO
	_finish()
