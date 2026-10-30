extends RefCounted
## Explicit-intent bridge reused from the reviewed frozen S1 probe.
const Farm = preload("res://scripts/model/farm_model.gd")
const Region = preload("res://scripts/layout.gd")
const Geo = preload("res://scripts/geometry.gd")
const Params = preload("res://scripts/test_config.gd")

var farm: RefCounted
var inventory: RefCounted
var _layouts: Dictionary = {}

func configure(source_inventory: RefCounted, fixture_growth: Dictionary) -> StringName:
	if farm != null:
		return &"already_configured"
	var candidate := Farm.new()
	var error: StringName = candidate.configure(source_inventory)
	if error != &"":
		return error
	error = candidate.configure_growth(fixture_growth)
	if error != &"":
		return error
	inventory = source_inventory
	farm = candidate
	return &""

func register_v08_farm(candidate_range: float) -> StringName:
	return register_patch(&"farm", Region.PLOT.position, int(Region.TILE_SIZE),
		Vector2i(Region.COLS, Region.ROWS), Transform2D(Geo.GROUND_X, Geo.GROUND_Y, Vector2.ZERO), candidate_range)

func register_patch(map_id: StringName, origin: Vector2, cell_size: int, dimensions: Vector2i,
		map_to_world: Transform2D, candidate_range: float) -> StringName:
	if farm == null:
		return &"not_configured"
	var blockers: Array[Vector2i] = []
	var error: StringName = farm.register_map(map_id, origin, cell_size, dimensions, blockers, candidate_range, map_to_world)
	if error == &"":
		_layouts[map_id] = {"origin": origin, "cell_size": cell_size, "dimensions": dimensions, "transform": map_to_world}
	return error

func resolve(map_id: StringName, index: int) -> Dictionary:
	if not _layouts.has(map_id):
		return _failure(&"unknown_patch")
	var layout: Dictionary = _layouts[map_id]
	var size: Vector2i = layout.dimensions
	if index < 0 or index >= size.x * size.y:
		return _failure(&"outside")
	var cell := Vector2i(index % size.x, index / size.x)
	var center: Vector2 = layout.transform * (layout.origin + (Vector2(cell) + Vector2.ONE * 0.5) * layout.cell_size)
	return {"ok": true, "map_id": map_id, "cell": cell, "center": center}

func apply_action(map_id: StringName, index: int, feet_world: Vector2, action: StringName) -> Dictionary:
	var target := resolve(map_id, index)
	if not target.ok:
		return target
	if action not in [&"till", &"plant", &"water", &"harvest"]:
		return _failure(&"unsupported_action")
	# Preview and actual commit both pass through this same authoritative gate.
	if not Params.within_range(feet_world,target.center,Params.range_for_action(action)):
		return _failure(&"too_far")
	var plot: Dictionary = farm.get_plot(map_id, target.cell)
	var mature: bool = farm.is_mature(plot)
	# Legacy try_apply prefers harvest regardless of tool; V08's explicit water
	# intent must never silently turn into a harvest.
	if mature and action != &"harvest":
		return _failure(&"explicit_harvest_required")
	if action == &"harvest":
		if not mature:
			return _failure(&"not_mature")
	else:
		var selected: Dictionary = inventory.get_selection()
		if selected.get("quantity", 0) <= 0:
			return _failure(&"no_selection")
		var definition: Dictionary = inventory.get_definition(selected.get("item_id", &""))
		var selected_action: StringName = &"plant" if definition.get("kind", "") == "seed" else StringName(definition.get("tool_action", ""))
		if selected_action != action:
			return _failure(&"action_mismatch")
	return farm.try_apply(map_id, target.cell, feet_world)

func wet_view(map_id: StringName) -> Array[bool]:
	var values: Array[bool] = []
	if not _layouts.has(map_id):
		return values
	var size: Vector2i = _layouts[map_id].dimensions
	for index in size.x * size.y:
		var cell := Vector2i(index % size.x, index / size.x)
		values.append(farm.get_plot(map_id, cell).watered)
	return values

func _failure(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason}
