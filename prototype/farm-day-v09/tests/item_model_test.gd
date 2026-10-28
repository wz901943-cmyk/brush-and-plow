extends SceneTree
## Model contracts and conservation; fixture numbers are not gameplay defaults.

const Definition = preload("res://scripts/model/item_definition.gd")
const Catalog = preload("res://scripts/model/item_catalog.gd")
const Inventory = preload("res://scripts/model/inventory.gd")

var checks: Array[Dictionary] = []
var changes: int = 0
var notifications: Array = []


func _init() -> void:
	call_deferred("_run")


func _check(name: String, passed: bool) -> void:
	checks.append({"name": name, "passed": passed})


func _definition(id: StringName, maximum: int, kind: String = "material", action: StringName = &"") -> Resource:
	var item := Definition.new()
	item.item_id = id
	item.display_name = "测试物品"
	item.max_stack = maximum
	item.kind = kind
	item.tool_action = action
	return item


func _totals(slots: Array) -> Dictionary:
	var totals: Dictionary = {}
	for slot in slots:
		if slot.quantity > 0:
			totals[slot.item_id] = int(totals.get(slot.item_id, 0)) + int(slot.quantity)
	return totals


func _run() -> void:
	var fixture_path := "res://tests/fixtures/item_definition.tres"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--fixture="):
			fixture_path = argument.trim_prefix("--fixture=")
	var hoe: Resource = load(fixture_path)
	_check("tres_definition_loads", hoe is Definition and hoe.item_id == &"test_hoe" and hoe.validation_error() == &"")
	_check("empty_definition_rejected", Definition.new().validation_error() == &"invalid_item_id")
	for id in [&"种子", &"Seed", &"2seed", &"seed-name", &"seed name"]:
		_check("invalid_id_" + String(id), _definition(id, 2).validation_error() == &"invalid_item_id")
	var bad: Resource = _definition(&"valid", 0)
	_check("zero_stack_rejected", bad.validation_error() == &"invalid_max_stack")
	bad.max_stack = -1
	_check("negative_stack_rejected", bad.validation_error() == &"invalid_max_stack")
	bad.max_stack = 1
	bad.display_name = "  "
	_check("blank_display_name_rejected", bad.validation_error() == &"missing_display_name")
	bad.display_name = "中文"
	bad.kind = "invalid"
	_check("unknown_kind_rejected", bad.validation_error() == &"invalid_kind")
	_check("tool_requires_action", _definition(&"hoe", 1, "tool").validation_error() == &"invalid_tool_action")
	_check("non_tool_cannot_claim_action", _definition(&"seed", 3, "seed", &"till").validation_error() == &"unexpected_tool_action")
	var catalog := Catalog.new()
	_check("empty_catalog_rejected", catalog.configure([]) == &"empty_catalog")
	_check("wrong_resource_rejected", catalog.configure([Resource.new()]) == &"invalid_definition")
	_check("null_definition_rejected", catalog.configure([null]) == &"invalid_definition")
	var seed: Resource = _definition(&"test_seed", 3, "seed")
	var duplicate: Resource = _definition(&"test_seed", 5, "seed")
	_check("duplicate_ids_reject_entire_catalog", catalog.configure([hoe, seed, duplicate]) == &"duplicate_item_id" and catalog.get_definition(&"test_hoe").is_empty())
	var wood: Resource = _definition(&"test_wood", 2)
	var water: Resource = _definition(&"test_water", 1, "tool", &"water")
	_check("catalog_accepts_valid_definitions", catalog.configure([hoe, seed, wood, water]) == &"")
	seed.display_name = "English seed"
	seed.max_stack = 999
	_check("catalog_snapshots_shared_resources", catalog.get_definition(&"test_seed").max_stack == 3 and catalog.get_definition(&"test_seed").display_name == "测试物品")
	var definition_copy: Dictionary = catalog.get_definition(&"test_seed")
	definition_copy.max_stack = 900
	_check("catalog_returns_detached_copies", catalog.get_definition(&"test_seed").max_stack == 3)
	_check("catalog_cannot_be_reconfigured", catalog.configure([wood]) == &"already_configured")
	_check("unknown_definition_is_explicit", catalog.get_definition(&"unknown").is_empty())
	seed.max_stack = 3
	var definitions: Array = [hoe, seed, wood, water]
	var inventory := Inventory.new()
	_check("unconfigured_add_rejected", inventory.try_add(&"test_seed", 1).reason == &"not_configured")
	_check("unconfigured_remove_rejected", inventory.try_remove(0, 1).reason == &"not_configured")
	_check("unconfigured_select_rejected", inventory.select_slot(0).reason == &"not_configured" and inventory.get_selected_action() == &"")
	_check("zero_capacity_rejected", inventory.configure(definitions, 0).reason == &"invalid_capacity" and inventory.capacity() == 0)
	_check("negative_capacity_rejected", inventory.configure(definitions, -1).reason == &"invalid_capacity")
	_check("invalid_config_does_not_publish_slots", inventory.configure([bad], 4).reason == &"invalid_kind" and inventory.capacity() == 0)
	_check("configured_slots_empty_unselected", inventory.configure(definitions, 3).ok and inventory.capacity() == 3 and inventory.get_selection() == {"slot_index": -1} and _totals(inventory.get_slots()).is_empty())
	inventory.changed.connect(func():
		changes += 1
		notifications.append(inventory.get_slots()))
	_check("inventory_cannot_reset", inventory.configure(definitions, 1).reason == &"already_configured" and inventory.capacity() == 3)
	_check("negative_slot_not_python_index", inventory.get_slot(-1).is_empty() and inventory.get_slot(3).is_empty())
	_check("zero_add_rejected", inventory.try_add(&"test_seed", 0).reason == &"invalid_quantity")
	_check("negative_add_rejected", inventory.try_add(&"test_seed", -1).reason == &"invalid_quantity")
	_check("unknown_add_rejected", inventory.try_add(&"unknown", 1).reason == &"unknown_item" and changes == 0)
	_check("add_splits_stack_without_selecting", inventory.try_add(&"test_seed", 4).ok and inventory.get_slot(0).quantity == 3 and inventory.get_slot(1).quantity == 1 and changes == 1 and inventory.get_selection().slot_index == -1)
	_check("observer_sees_complete_commit", notifications[0] == inventory.get_slots() and _totals(notifications[0])[&"test_seed"] == 4)
	_check("top_up_existing_before_empty", inventory.try_add(&"test_seed", 2).ok and inventory.get_slot(1).quantity == 3 and inventory.get_slot(2).quantity == 0)
	_check("fill_last_slot_with_tool", inventory.try_add(&"test_hoe", 1).ok and inventory.get_slot(2).item_id == &"test_hoe" and inventory.get_selected_action() == &"")
	var before: Array = inventory.get_slots()
	var before_changes := changes
	_check("full_inventory_rejects_whole_add", inventory.try_add(&"test_wood", 1).reason == &"insufficient_space" and before == inventory.get_slots() and changes == before_changes)
	_check("removal_overdraw_rejected", inventory.try_remove(1, 4).reason == &"insufficient_quantity" and before == inventory.get_slots())
	_check("zero_negative_removal_rejected", inventory.try_remove(0, 0).reason == &"invalid_quantity" and inventory.try_remove(0, -1).reason == &"invalid_quantity")
	_check("invalid_remove_slot_rejected", inventory.try_remove(-1, 1).reason == &"invalid_slot" and inventory.try_remove(3, 1).reason == &"invalid_slot" and changes == before_changes)
	_check("manual_tool_selection", inventory.select_slot(2).ok and inventory.get_selected_action() == &"till" and inventory.get_selection().item_id == &"test_hoe")
	before_changes = changes
	_check("same_selection_has_no_extra_event", inventory.select_slot(2).ok and changes == before_changes)
	_check("invalid_selection_preserves_tool", inventory.select_slot(-1).reason == &"invalid_slot" and inventory.select_slot(3).reason == &"invalid_slot" and inventory.get_selected_action() == &"till" and changes == before_changes)
	_check("selecting_seed_never_auto_selects_tool", inventory.select_slot(0).ok and inventory.get_selected_action() == &"")
	_check("drain_slot_clears_id_keeps_selection", inventory.try_remove(0, 3).ok and inventory.get_slot(0) == {"item_id": &"", "quantity": 0} and inventory.get_selection().slot_index == 0)
	_check("selected_slot_reads_live_contents", inventory.try_add(&"test_water", 1).ok and inventory.get_selected_action() == &"water" and inventory.get_selection().item_id == &"test_water")
	_check("draining_selected_tool_removes_action", inventory.try_remove(0, 1).ok and inventory.get_selected_action() == &"" and inventory.get_selection().slot_index == 0)
	_check("removing_empty_slot_rejected", inventory.try_remove(0, 1).reason == &"insufficient_quantity")
	_check("partial_remove", inventory.try_remove(1, 1).ok and inventory.get_slot(1).quantity == 2)
	before = inventory.get_slots()
	before_changes = changes
	_check("failed_add_rolls_back_top_up_and_new_stack", inventory.try_add(&"test_seed", 5).reason == &"insufficient_space" and inventory.get_slots() == before and changes == before_changes)
	_check("exact_remaining_capacity_succeeds", inventory.try_add(&"test_seed", 4).ok and _totals(inventory.get_slots())[&"test_seed"] == 6)
	var slots_copy: Array = inventory.get_slots()
	slots_copy[0].quantity = 999
	slots_copy.clear()
	var slot_copy: Dictionary = inventory.get_slot(0)
	slot_copy.item_id = &"corrupt"
	var selection_copy: Dictionary = inventory.get_selection()
	selection_copy.quantity = 123
	_check("all_slot_views_are_detached", inventory.get_slot(0).quantity == 3 and inventory.get_slot(0).item_id == &"test_seed")
	seed.max_stack = 1
	_check("inventory_owns_definition_snapshot", inventory.get_definition(&"test_seed").max_stack == 3)
	var other := Inventory.new()
	_check("capacity_is_configurable_per_instance", other.configure(definitions, 1).ok and other.capacity() == 1 and other.get_slot(0).quantity == 0 and inventory.capacity() == 3)
	var large := Inventory.new()
	var huge: Resource = _definition(&"huge", 9223372036854775807)
	_check("large_quantities_do_not_overflow", large.configure([huge], 1).ok and large.try_add(&"huge", 9223372036854775807).ok and large.try_add(&"huge", 1).reason == &"insufficient_space" and large.get_slot(0).quantity == 9223372036854775807)
	seed.max_stack = 3
	var sequence := Inventory.new()
	sequence.configure(definitions, 5)
	var random := RandomNumberGenerator.new()
	random.seed = 20261019
	var valid := true
	var ids: Array[StringName] = [&"test_seed", &"test_wood", &"test_hoe", &"test_water"]
	for step in range(250):
		var prior: Array = sequence.get_slots()
		var counts: Dictionary = _totals(prior)
		var amount := random.randi_range(1, 8)
		var item_id: StringName = ids[random.randi_range(0, 3)]
		var response: Dictionary
		if random.randi_range(0, 1) == 0:
			response = sequence.try_add(item_id, amount)
			if response.ok:
				counts[item_id] = int(counts.get(item_id, 0)) + amount
		else:
			var index := random.randi_range(-1, 5)
			response = sequence.try_remove(index, amount)
			if response.ok:
				item_id = prior[index].item_id
				counts[item_id] -= amount
				if counts[item_id] == 0:
					counts.erase(item_id)
		if not response.ok:
			valid = valid and sequence.get_slots() == prior
		valid = valid and _totals(sequence.get_slots()) == counts
		for slot in sequence.get_slots():
			if slot.quantity == 0:
				valid = valid and slot.item_id == &""
			else:
				var rule: Dictionary = sequence.get_definition(slot.item_id)
				valid = valid and not rule.is_empty() and slot.quantity > 0 and slot.quantity <= rule.max_stack
	_check("250_operations_conserve_counts_bounds_and_rejected_state", valid)
	var failures := 0
	for check in checks:
		if not check.passed:
			failures += 1
	print("P1_05_RESULT=", JSON.stringify({"result": "PASS" if failures == 0 else "FAIL", "checks": checks, "count": checks.size(), "failures": failures, "sequence_operations": 250}))
	quit(0 if failures == 0 else 1)
