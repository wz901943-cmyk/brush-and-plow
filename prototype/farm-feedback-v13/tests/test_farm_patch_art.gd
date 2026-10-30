extends "res://tests/test_scene.gd"
## Reuses existing input/walk helpers, not the parent test's 102-check run.
const Art = preload("res://scripts/farm_patch_art.gd")

func visual(index: int) -> Dictionary:
	var plot: Dictionary=game.world.plot(index)
	return Art.presentation(plot,game.world.bridge.farm.is_mature(plot))

func signature() -> Array:
	var result: Array=[]
	for i in Layout.COLS*Layout.ROWS: result.append(visual(i))
	return result

func _run() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	check("v12_user_data_isolated",not profile.is_empty() and OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(profile+"/") and "internalv12farmpatchart" in OS.get_user_data_dir().to_lower())
	if not checks[0].passed: _finish(); return
	check("five_local_svg_resources_loaded",Art.SOILS.size()==3 and Art.CROPS.size()==2 and Art.SOILS[&"raw"] is Texture2D and Art.CROPS[&"mature"] is Texture2D)
	game=Scene.instantiate();root.add_child(game);await frames(10)
	check("v12_build_marker",Params.BUILD=="V12-farm-patch-art-01")
	check("new_game_home_unchanged",game.phase=="idle" and game.world.region_id=="courtyard")
	var before := JSON.stringify(game.world.capture())
	var initial := signature()
	check("initial_seedling_dry_and_unworked_grass",initial[0]=={"soil":&"dry","crop":&"seedling"} and initial[1]=={"soil":&"raw","crop":&""})
	check("display_queries_do_not_mutate_world",JSON.stringify(game.world.capture())==before)
	check("walk_existing_path_to_farm",await to_farm())
	check("walk_to_existing_cell",await walk(Layout.tile_center(1)+Vector2(0,65)))
	await world_mouse(Layout.tile_center(1))
	check("raw_soil_pointer_maps_same_tile",game.region.target_tile==1)
	await tap(KEY_1);await world_mouse(Layout.tile_center(1),true);await frames(35)
	check("input_till_selects_dry_soil_art",game.world.plot(1).tilled and visual(1)=={"soil":&"dry","crop":&""})
	var seeds: int=game.world.total(Params.SEED)
	await tap(KEY_3);await world_mouse(Layout.tile_center(1),true);await world_mouse(Layout.tile_center(1),true);await frames(35)
	check("input_plant_selects_seedling_once",visual(1).crop==&"seedling" and game.world.total(Params.SEED)==seeds-1 and game.counters.plant==1)
	await tap(KEY_2);await world_mouse(Layout.tile_center(1),true);await frames(8)
	check("soil_stays_dry_before_water_lands",visual(1).soil==&"dry")
	await frames(64)
	check("water_landing_selects_only_target_wet_art",visual(1).soil==&"wet" and visual(0).soil==&"dry" and game.counters.water==1)
	var wet_view := signature()
	await world_mouse(Layout.tile_center(1),true);await frames(65)
	check("duplicate_click_keeps_same_art_no_extra_water",signature()==wet_view and game.counters.water==1)
	var clicks: int=game.counters.clicks
	await mouse_at(root.get_final_transform()*game.hotbar[0].get_global_rect().get_center(),true)
	check("toolbar_click_is_not_intercepted_by_art",game.counters.clicks==clicks and game.world.inventory.get_selection().slot_index==0)
	await tap(KEY_F6)
	var saved: Dictionary=game.slot.inspect()
	check("saved_visual_state_exists_in_isolated_slot",saved.ok and saved.world.plot(1).watered)
	if not saved.ok: _finish(); return
	check("return_home_without_losing_wet_view",await to_home() and signature()==wet_view)
	check("walk_sleep_entry",await walk(Geo.project(Layout.COURT_SPAWN)))
	await tap(KEY_E);await button("confirm");await frames(10)
	check("sleep_selects_mature_dry_art_from_existing_rules",game.world.day==2 and visual(1)=={"soil":&"dry","crop":&"mature"})
	check("reenter_farm_keeps_mature_view",await to_farm() and visual(1).crop==&"mature")
	check("approach_mature_art",await walk(Layout.tile_center(1)+Vector2(0,65)))
	await world_mouse(Layout.tile_center(1))
	check("mature_leaf_art_does_not_swallow_pointer",game.region.target_tile==1)
	await world_mouse(Layout.tile_center(1),true);await frames(45)
	check("click_harvest_removes_art_and_adds_produce",visual(1)=={"soil":&"dry","crop":&""} and game.world.total(Params.PRODUCE)==1 and game.counters.harvest==1)
	await world_mouse(Layout.tile_center(1),true);await frames(35)
	check("repeat_click_cannot_duplicate_produce",game.world.total(Params.PRODUCE)==1 and game.counters.harvest==1)
	await tap(KEY_F7);await button("confirm");await frames(10)
	check("load_reconstructs_same_six_tile_visuals",signature()==wet_view and game.world.day==1 and game.world.total(Params.PRODUCE)==0)
	# A narrow full-bag fixture, followed by the real input route. Not a claimed
	# second normal-play grind to capacity; that unchanged behavior has old evidence.
	var state: Dictionary=game.world.capture();state.day=2
	for row: Dictionary in state.plots:
		if row.cell==[1,0]:row.growth=1;row.watered=false
	state.inventory.slots[2]={"item_id":String(Params.SEED),"quantity":99}
	state.inventory.slots[3]={"item_id":String(Params.PRODUCE),"quantity":Params.PRODUCE_STACK}
	state.inventory.selected=1
	var decoded: Dictionary=World.from_snapshot(state)
	check("full_bag_fixture_valid",decoded.ok)
	if not decoded.ok: _finish();return
	game._bind_world(decoded.world);game._load_region("farm",true);game.phase="idle";await frames(6)
	var full_visual := signature();var full_inventory := JSON.stringify(game.world.inventory.export_state())
	await world_mouse(Layout.tile_center(1),true);await frames(45)
	check("full_bag_keeps_mature_plant_and_art",signature()==full_visual and visual(1).crop==&"mature" and game.world.total(Params.PRODUCE)==Params.PRODUCE_STACK)
	check("full_bag_keeps_inventory_and_reports_failure",JSON.stringify(game.world.inventory.export_state())==full_inventory and not game.hint.is_empty())
	root.size=Vector2i(2048,1189);await frames(6)
	await world_mouse(Layout.tile_center(1))
	check("wide_view_pointer_still_hits_mature_tile",game.region.target_tile==1)
	await world_mouse(Layout.tile_center(5)+Vector2(500,0))
	check("invalid_target_clears_highlight",game.region.target_tile==-1)
	_finish()

func _finish() -> void:
	for keycode in held:key(keycode,false)
	var failures := 0
	for row: Dictionary in checks:
		if not row.passed:failures+=1
	var result := {"build":Params.BUILD,"count":checks.size(),"failures":failures,"checks":checks,
		"method":"New display-state and headless engine keyboard/mouse route checks; reused walk helpers only. Full bag uses an explicit fixture. No native desktop input or historical suite rerun.","native_input":false}
	var file := FileAccess.open("res://.local-data/evidence/farm-art-"+OS.get_environment("BP_V09_PROFILE")+".json",FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(result,"\t"));file.close()
	print("FARM_ART_TEST=",JSON.stringify(result))
	if is_instance_valid(game):game.free()
	quit(0 if failures==0 else 1)
