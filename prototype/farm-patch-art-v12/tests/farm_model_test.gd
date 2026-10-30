extends SceneTree
## Authoritative rules, notification consistency and inventory conservation.

const Farm = preload("res://scripts/model/farm_model.gd")
const Inventory = preload("res://scripts/model/inventory.gd")
const Definition = preload("res://scripts/model/item_definition.gd")
const DEFINITIONS = [preload("res://resources/prototype/hoe.tres"), preload("res://resources/prototype/watering_can.tres"), preload("res://resources/prototype/test_seed.tres")]

var checks: Array[Dictionary] = []
var inventory: RefCounted
var farm: RefCounted
var observations: Array[bool] = []
var reentry: Dictionary = {}
var batch_events: int = 0
const CELL := Vector2i(1, 1)
const FEET := Vector2(72, 72)


func _init() -> void:
	call_deferred("_run")


func _check(name: String, passed: bool) -> void:
	checks.append({"name":name, "passed":passed})


func _inventory_event() -> void:
	observations.append(farm.get_plot(&"a", CELL).seed_id == &"prototype_seed" and farm.get_plot(&"a", CELL).watered and inventory.get_slot(2).quantity == 9)
	reentry = farm.try_apply(&"a", CELL, FEET)


func _farm_event(_map: StringName, _cell: Vector2i) -> void:
	observations.append(farm.get_plot(&"a", CELL).seed_id == &"prototype_seed" and farm.get_plot(&"a", CELL).watered and inventory.get_slot(2).quantity == 9)


func _batch_event() -> void:
	batch_events += 1


func _run() -> void:
	var no_blocks: Array[Vector2i] = []
	var bad_blocks: Array[Vector2i] = [Vector2i(5,0)]
	var probe := Inventory.new()
	_check("unconfigured_batch_rejected", probe.begin_batch() == &"not_configured")
	probe.configure(DEFINITIONS, 6)
	probe.changed.connect(_batch_event)
	_check("unmatched_end_rejected", probe.end_batch() == &"no_open_batch")
	_check("batch_starts", probe.begin_batch() == &"")
	_check("nested_batch_rejected", probe.begin_batch() == &"batch_already_open")
	probe.try_add(&"prototype_seed", 2)
	probe.select_slot(0)
	_check("batch_holds_notifications_not_state", batch_events == 0 and probe.get_slot(0).quantity == 2)
	_check("batch_emits_once_after_commit", probe.end_batch() == &"" and batch_events == 1)
	probe.begin_batch()
	probe.try_remove(0, 3)
	probe.end_batch()
	_check("failed_batch_change_has_no_event", batch_events == 1 and probe.get_slot(0).quantity == 2)
	probe.changed.disconnect(_batch_event)
	inventory = Inventory.new()
	var rock := Definition.new()
	rock.item_id = &"test_rock"
	rock.display_name = "测试石块"
	rock.kind = "material"
	rock.max_stack = 1
	inventory.configure(DEFINITIONS + [rock], 6)
	inventory.try_add(&"prototype_hoe", 1)
	inventory.try_add(&"prototype_watering_can", 1)
	inventory.try_add(&"prototype_seed", 10)
	inventory.try_add(&"test_rock", 1)
	farm = Farm.new()
	_check("invalid_inventory_rejected", farm.configure(Inventory.new()) == &"invalid_inventory")
	_check("unconfigured_operation_rejected", farm.try_apply(&"a", CELL, FEET).reason == &"not_configured")
	_check("unconfigured_map_registration_rejected", farm.register_map(&"a", Vector2.ZERO, 48, Vector2i(5,4), no_blocks, 96) == &"not_configured")
	_check("configure_inventory", farm.configure(inventory) == &"")
	_check("cannot_replace_inventory", farm.configure(probe) == &"already_configured")
	_check("empty_map_id_rejected", farm.register_map(&"", Vector2.ZERO, 48, Vector2i(5,4), no_blocks, 96) == &"invalid_map")
	_check("zero_cell_size_rejected", farm.register_map(&"bad", Vector2.ZERO, 0, Vector2i(5,4), no_blocks, 96) == &"invalid_map")
	_check("empty_dimensions_rejected", farm.register_map(&"bad", Vector2.ZERO, 48, Vector2i(0,4), no_blocks, 96) == &"invalid_map")
	_check("nonfinite_range_rejected", farm.register_map(&"bad", Vector2.ZERO, 48, Vector2i(5,4), no_blocks, NAN) == &"invalid_map")
	_check("out_of_map_blocker_rejects_registration", farm.register_map(&"bad", Vector2.ZERO, 48, Vector2i(5,4), bad_blocks, 96) == &"invalid_map")
	var blockers: Array[Vector2i] = [Vector2i(2,1)]
	_check("register_map", farm.register_map(&"a", Vector2.ZERO, 48, Vector2i(5,4), blockers, 96) == &"")
	_check("duplicate_map_rejected", farm.register_map(&"a", Vector2.ZERO, 48, Vector2i(5,4), no_blocks, 96) == &"duplicate_map")
	_check("second_map_has_independent_transform", farm.register_map(&"b", Vector2.ZERO, 48, Vector2i(5,4), no_blocks, 96, Transform2D(0, Vector2(400,200))) == &"")
	_check("unknown_map_rejected", farm.try_apply(&"missing", CELL, FEET).reason == &"unknown_map")
	_check("invalid_map_view_is_empty", farm.get_plot(&"missing", CELL).is_empty() and farm.get_plots(&"missing").is_empty())
	_check("default_plot_has_combined_fields", farm.get_plot(&"a", CELL) == {"tilled":false,"seed_id":&"","watered":false})
	_check("no_automatic_tool", farm.try_apply(&"a", CELL, FEET).reason == &"no_selection")
	inventory.select_slot(5)
	_check("empty_slot_rejected", farm.try_apply(&"a", CELL, FEET).reason == &"empty_slot")
	inventory.select_slot(3)
	_check("unsupported_material_rejected", farm.try_apply(&"a", CELL, FEET).reason == &"unsupported_item")
	inventory.select_slot(0)
	var before: Array = inventory.get_slots()
	_check("negative_and_upper_boundary_rejected", farm.try_apply(&"a",Vector2i(-1,0),FEET).reason == &"outside" and farm.try_apply(&"a",Vector2i(5,0),FEET).reason == &"outside")
	_check("blocker_rejected", farm.try_apply(&"a",Vector2i(2,1),Vector2(120,72)).reason == &"blocked")
	_check("range_slightly_outside_rejected", farm.try_apply(&"a",Vector2i.ZERO,Vector2(120.01,24)).reason == &"too_far")
	_check("diagonal_uses_euclidean_range", farm.try_apply(&"a",Vector2i.ZERO,Vector2(96,96)).reason == &"too_far")
	_check("nonfinite_feet_rejected", farm.try_apply(&"a",CELL,Vector2(NAN,0)).reason == &"too_far")
	_check("invalid_targets_preserve_all_state", inventory.get_slots() == before and farm.get_plots(&"a").is_empty())
	_check("range_exact_boundary_allowed", farm.try_apply(&"a",Vector2i.ZERO,Vector2(120,24)).reason == &"till")
	_check("till_succeeds_without_consuming_tool", farm.try_apply(&"a",CELL,FEET).ok and inventory.get_slots() == before and farm.get_plot(&"a",CELL).tilled)
	_check("repeat_till_rejected", farm.try_apply(&"a",CELL,FEET).reason == &"already_tilled")
	inventory.select_slot(1)
	_check("water_raw_ground_rejected", farm.try_apply(&"a",Vector2i(3,2),Vector2(168,120)).reason == &"not_tilled")
	inventory.select_slot(2)
	_check("plant_raw_ground_preserves_seed", farm.try_apply(&"a",Vector2i(3,2),Vector2(168,120)).reason == &"not_tilled" and inventory.get_slot(2).quantity == 10)
	inventory.select_slot(1)
	_check("can_water_empty_tilled_plot", farm.try_apply(&"a",CELL,FEET).ok and farm.get_plot(&"a",CELL).watered and farm.get_plot(&"a",CELL).seed_id == &"")
	_check("repeat_water_rejected", farm.try_apply(&"a",CELL,FEET).reason == &"already_watered")
	inventory.select_slot(2)
	inventory.changed.connect(_inventory_event)
	farm.changed.connect(_farm_event)
	_check("plant_commits_seed_and_plot", farm.try_apply(&"a",CELL,FEET).ok and inventory.get_slot(2).quantity == 9 and farm.get_plot(&"a",CELL).seed_id == &"prototype_seed")
	_check("both_observers_see_combined_committed_state", observations == [true,true])
	_check("synchronous_reentry_rejected", reentry.reason == &"busy")
	_check("plant_preserves_preexisting_water", farm.get_plot(&"a",CELL).watered)
	_check("repeat_plant_has_no_consumption_or_events", farm.try_apply(&"a",CELL,FEET).reason == &"already_seeded" and inventory.get_slot(2).quantity == 9 and observations.size() == 2)
	inventory.changed.disconnect(_inventory_event)
	farm.changed.disconnect(_farm_event)
	_check("same_coordinates_do_not_alias_maps", not farm.get_plot(&"b",CELL).tilled)
	inventory.select_slot(0)
	_check("map_world_transform_applies_to_range", farm.try_apply(&"b",CELL,FEET).reason == &"too_far" and farm.try_apply(&"b",CELL,FEET+Vector2(400,200)).ok)
	var alt := Vector2i(1,2)
	var alt_feet := Vector2(72,120)
	farm.try_apply(&"a",alt,alt_feet)
	inventory.select_slot(2)
	farm.try_apply(&"a",alt,alt_feet)
	inventory.select_slot(1)
	_check("water_after_plant_keeps_seed", farm.try_apply(&"a",alt,alt_feet).ok and farm.get_plot(&"a",alt).seed_id == &"prototype_seed" and farm.get_plot(&"a",alt).watered and inventory.get_slot(2).quantity == 8)
	var copy: Dictionary = farm.get_plot(&"a",CELL)
	copy.seed_id = &"corrupt"
	var all_copy: Dictionary = farm.get_plots(&"a")
	all_copy.clear()
	_check("plot_read_views_are_detached", farm.get_plot(&"a",CELL).seed_id == &"prototype_seed" and not farm.get_plots(&"a").is_empty())
	blockers.append(Vector2i(4,0))
	inventory.select_slot(0)
	_check("map_configuration_copies_blockers", farm.try_apply(&"a",Vector2i(4,0),Vector2(216,24)).ok)
	inventory.begin_batch()
	_check("external_inventory_batch_rejects_operation", farm.try_apply(&"a",Vector2i(3,0),Vector2(168,24)).reason == &"inventory_busy" and not farm.get_plot(&"a",Vector2i(3,0)).tilled)
	inventory.end_batch()
	farm.try_apply(&"a",Vector2i(3,2),Vector2(168,120))
	inventory.try_remove(2,8)
	inventory.select_slot(2)
	_check("exhausted_seed_cannot_change_plot", farm.try_apply(&"a",Vector2i(3,2),Vector2(168,120)).reason == &"empty_slot" and farm.get_plot(&"a",Vector2i(3,2)).seed_id == &"")
	inventory.try_add(&"prototype_seed",1)
	_check("last_seed_consumed_once_no_auto_switch", farm.try_apply(&"a",Vector2i(3,2),Vector2(168,120)).ok and inventory.get_slot(2).quantity == 0 and inventory.get_selection().slot_index == 2)
	_check("next_attempt_after_last_seed_is_rejected", not farm.try_apply(&"a",Vector2i(3,2),Vector2(168,120)).ok and inventory.get_slot(2).quantity == 0)
	var failures := 0
	for check in checks:
		if not check.passed:
			failures += 1
	print("P1_07_MODEL=",JSON.stringify({"result":"PASS" if failures == 0 else "FAIL","checks":checks,"count":checks.size(),"failures":failures}))
	quit(0 if failures == 0 else 1)
