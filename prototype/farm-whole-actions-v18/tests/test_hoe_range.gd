extends "res://tests/test_whole_integration.gd"
var range_samples: Array=[]

func at_distance(direction: String,distance: float,mature := false) -> void:
	await fixture(direction,&"till",mature)
	var index := 0 if mature else 1
	var axis: Vector2={"down":Vector2.DOWN,"up":Vector2.UP,"left":Vector2.LEFT,"right":Vector2.RIGHT}[direction]
	game.player.position=Layout.tile_center(index)-axis*distance
	game._update_camera();await frames(3)

func _run() -> void:
	game=FocusMain.new();root.add_child(game);await frames(6)
	check("hoe64_water98_unchanged_speed_and_height",Params.HOE_ACTION_RANGE==64 and Params.ACTION_RANGE==98 and Params.WALK_SPEED==155 and Params.VISIBLE_HEIGHT==72)
	for direction: String in ["down","up","left","right"]:
		for distance: float in [63.5,64.0,64.1]:
			await at_distance(direction,distance)
			var feet: Vector2=game.player.position;var centre:=Layout.tile_center(1)
			var permitted := distance<=64
			var before: int=game.counters.till
			var plots:=JSON.stringify(game.world.bridge.farm.export_plots(&"farm"));var inventory:=JSON.stringify(game.world.inventory.export_state())
			var preview: Dictionary=game.world.preview_action(1,&"till",feet)
			check(direction+str(distance)+"_preview_and_range_display_agree",preview.ok==permitted and game.action_range_for_tile(1)==64)
			check(direction+str(distance)+"_can_stand_outside_target_cell",game.region.tile_at(feet)!=1)
			await world_mouse(centre,true)
			if permitted:
				check(direction+str(distance)+"_left_click_starts_natural_whole_pose",game.action_kind==&"till" and game.player.whole_kind=="till")
				await until_end()
				check(direction+str(distance)+"_one_commit_no_autowalk",game.world.plot(1).tilled and game.counters.till==before+1 and game.player.position.distance_to(feet)<0.001 and game.player.whole_kind.is_empty())
			else:
				check(direction+str(distance)+"_outside_click_no_pose_no_resources",game.action_age<0 and game.counters.till==before and JSON.stringify(game.world.bridge.farm.export_plots(&"farm"))==plots and JSON.stringify(game.world.inventory.export_state())==inventory)
				var direct: Dictionary=game.world.commit_action(1,&"till",feet)
				check(direction+str(distance)+"_direct_commit_cannot_bypass_range",not direct.ok and direct.reason==&"too_far" and not game.world.plot(1).tilled and game.hint_key=="hint.far" and game.compact_hud.prompt_label.text.contains("靠近") and not game.compact_hud.prompt_label.text.contains("寻路"))
			range_samples.append({"direction":direction,"distance":distance,"actual_centre_distance":feet.distance_to(centre),"permitted":permitted,"feet_outside_target":game.region.tile_at(feet)!=1})
	# The clicked edge does not change the cell-centre distance contract.
	await at_distance("down",64.1)
	var near_edge:=Geo.project(Layout.tile_ground(1)+Vector2(-26,-26))
	await world_mouse(near_edge,true)
	check("near_edge_click_cannot_extend_hoe_reach",game.region.target_tile==1 and game.action_age<0 and not game.world.plot(1).tilled)
	await at_distance("down",63.5)
	var far_edge:=Geo.project(Layout.tile_ground(1)+Vector2(26,26))
	var feet: Vector2=game.player.position
	check("whole_body_can_stand_outside_entire_patch",not Layout.PLOT.has_point(Geo.unproject(feet)))
	await world_mouse(far_edge,true);await until_end()
	check("far_edge_click_inside_same_cell_remains_allowed",game.region.target_tile==1 and game.world.plot(1).tilled and game.player.position==feet)
	await at_distance("left",63.5)
	var before: int=game.counters.till;var inventory:=JSON.stringify(game.world.inventory.export_state())
	for i in 6:await world_mouse(Layout.tile_center(1),true)
	await until_end();await world_mouse(Layout.tile_center(1),true);await frames(6)
	check("rapid_and_later_repeat_one_till_only",game.counters.till==before+1 and game.world.plot(1).tilled and game.action_age<0 and JSON.stringify(game.world.inventory.export_state())==inventory)
	# Water is deliberately preserved at98; no broad gameplay rebalance.
	await fixture("down",&"water")
	game.player.position=Layout.tile_center(0)-Vector2(0,80);game._update_camera();await frames(3)
	check("water_display_keeps98",game.action_range_for_tile(0)==98)
	await world_mouse(Layout.tile_center(0),true);await frames(40)
	check("existing_fixed_water_still_works_beyond_hoe64",game.world.plot(0).watered and game.player.whole_kind=="water")
	await until_end()
	# Left-click mature harvest retains its existing intent/range with hoe selected.
	await at_distance("down",80,true)
	check("mature_hover_uses_actual_harvest_range",game.world.selected_action()==&"till" and game.action_range_for_tile(0)==98)
	await world_mouse(Layout.tile_center(0),true);await frames(25)
	check("mature_left_click_not_accidentally_blocked_by_hoe_range",game.world.total(Params.PRODUCE)==1 and game.world.plot(0).seed_id==&"")
	var file:=FileAccess.open("res://.local-data/evidence/HOE_RANGE_V03.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"build":Params.BUILD,"samples":range_samples,"old_hoe_range":98,"new_hoe_range":64,"water_range":98,"distance_basis":"player feet to selected cell centre","exact_sprite_tip_alignment_required":false,"automatic_approach":false,"native_input":false},"\t"));file.close()
	_finish()
