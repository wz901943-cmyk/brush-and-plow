extends RefCounted
## 农业数据与规则：校验开垦、播种、浇水、收获，独立于场景/界面。
## 每格组合保存 tilled（开垦）、seed_id（种子）、watered（水分）和可选 growth（成长）。

signal changed(map_id: StringName, cell: Vector2i)

const Inventory = preload("res://scripts/model/inventory.gd")

var _inventory: RefCounted
var _maps: Dictionary = {}
var _busy: bool = false
var _crop_rules: Dictionary = {}


func configure_growth(rules: Dictionary) -> StringName:
	# 生长由 Demo 显式启用；原 P0 不配置时仍保持原来的三属性地块。
	if _inventory == null or not _maps.is_empty() or not _crop_rules.is_empty() or rules.is_empty():
		return &"invalid_crop_rules"
	for seed in rules:
		var rule: Variant = rules[seed]
		var definition: Dictionary = _inventory.get_definition(seed)
		if definition.is_empty() or definition.kind != "seed" or not rule is Dictionary or not rule.has_all(["produce", "nights"]):
			return &"invalid_crop_rules"
		var produce: Dictionary = _inventory.get_definition(rule.produce)
		if produce.is_empty() or produce.kind != "material" or not rule.nights is int or rule.nights <= 0:
			return &"invalid_crop_rules"
	_crop_rules = rules.duplicate(true)
	return &""


func configure(inventory: RefCounted) -> StringName:
	if _inventory != null:
		return &"already_configured"
	if not inventory is Inventory or inventory.capacity() <= 0:
		return &"invalid_inventory"
	_inventory = inventory
	return &""


# 用“地图 ID + 格子坐标”定位土地，同时登记障碍、格子尺寸与操作距离。
func register_map(map_id: StringName, origin: Vector2, cell_size: int, dimensions: Vector2i,
		blocked_cells: Array[Vector2i], max_distance: float, map_to_world: Transform2D = Transform2D.IDENTITY) -> StringName:
	if _busy:
		return &"busy"
	if _inventory == null:
		return &"not_configured"
	if map_id == &"" or not origin.is_finite() or cell_size <= 0 or dimensions.x <= 0 or dimensions.y <= 0:
		return &"invalid_map"
	if not is_finite(max_distance) or max_distance <= 0 or not map_to_world.is_finite() or is_zero_approx(map_to_world.determinant()):
		return &"invalid_map"
	if _maps.has(map_id):
		return &"duplicate_map"
	var blocked: Dictionary = {}
	for cell in blocked_cells:
		if cell.x < 0 or cell.y < 0 or cell.x >= dimensions.x or cell.y >= dimensions.y:
			return &"invalid_map"
		blocked[cell] = true
	_maps[map_id] = {"origin":origin, "cell_size":cell_size, "dimensions":dimensions,
		"blocked":blocked, "max_distance":max_distance, "transform":map_to_world, "plots":{}}
	return &""


func get_plot(map_id: StringName, cell: Vector2i) -> Dictionary:
	if not _maps.has(map_id) or not _inside(_maps[map_id], cell):
		return {}
	return _maps[map_id].plots.get(cell, _empty_plot()).duplicate(true)


func get_plots(map_id: StringName) -> Dictionary:
	return _maps[map_id].plots.duplicate(true) if _maps.has(map_id) else {}


func try_apply(map_id: StringName, cell: Vector2i, feet: Vector2) -> Dictionary:
	if _busy:
		return _result(false, &"busy")
	_busy = true
	var result := _apply(map_id, cell, feet)
	_busy = false
	return result


func try_tool_in_front(map_id: StringName, cell: Vector2i, feet: Vector2, direction: Vector2) -> Dictionary:
	if _busy:
		return _result(false, &"busy")
	if direction not in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		return _result(false, &"invalid_direction")
	if _inventory == null or _inventory.get_selected_action() not in [&"till",&"water"]:
		return _result(false, &"unsupported_item")
	_busy = true
	var result := _apply(map_id,cell,feet,direction)
	_busy = false
	return result


# 先校验目标再按当前物品决定动作；成熟作物优先收获，无需另选工具。
func _apply(map_id: StringName, cell: Vector2i, feet: Vector2, front_direction: Vector2 = Vector2.ZERO) -> Dictionary:
	if _inventory == null:
		return _result(false, &"not_configured")
	if not _maps.has(map_id):
		return _result(false, &"unknown_map")
	var map: Dictionary = _maps[map_id]
	if not _inside(map, cell):
		return _result(false, &"outside")
	if map.blocked.has(cell):
		return _result(false, &"blocked")
	var center: Vector2 = map.transform * (map.origin + (Vector2(cell) + Vector2.ONE * 0.5) * map.cell_size)
	if not feet.is_finite():
		return _result(false, &"too_far")
	if front_direction != Vector2.ZERO:
		# 新工具入口由真实脚底推导面前一格，不扩大旧点格距离或伪造站位。
		var local_feet: Vector2 = map.transform.affine_inverse()*feet
		var front: Vector2 = (local_feet+front_direction*map.cell_size-map.origin)/map.cell_size
		if cell != Vector2i(floori(front.x),floori(front.y)):
			return _result(false, &"not_in_front")
	elif feet.distance_to(center) > map.max_distance:
		return _result(false, &"too_far")
	var selection: Dictionary = _inventory.get_selection()
	var plot := get_plot(map_id, cell)
	if front_direction == Vector2.ZERO and is_mature(plot):
		return _harvest(map_id, cell, plot)
	if selection.slot_index < 0:
		return _result(false, &"no_selection")
	if selection.quantity <= 0:
		return _result(false, &"empty_slot")
	var definition: Dictionary = _inventory.get_definition(selection.item_id)
	var action: StringName = &"plant" if definition.kind == "seed" else definition.tool_action
	match action:
		&"till":
			if plot.tilled:
				return _result(false, &"already_tilled")
			plot.tilled = true
		&"plant":
			if not plot.tilled:
				return _result(false, &"not_tilled")
			if plot.seed_id != &"":
				return _result(false, &"already_seeded")
			if not _crop_rules.is_empty() and not _crop_rules.has(selection.item_id):
				return _result(false, &"unsupported_item")
			plot.seed_id = selection.item_id
		&"water":
			if not plot.tilled:
				return _result(false, &"not_tilled")
			if plot.watered:
				return _result(false, &"already_watered")
			plot.watered = true
		_:
			return _result(false, &"unsupported_item")
	# 扣种子和写地块同步完成后再通知；中间不能 await 或回调到界面。
	# begin_batch 暂缓库存通知，避免观察者看到“种子已扣、地块未种”的中间状态。
	if _inventory.begin_batch() != &"":
		return _result(false, &"inventory_busy")
	if action == &"plant":
		var removed: Dictionary = _inventory.try_remove(selection.slot_index, 1)
		if not removed.ok:
			_inventory.end_batch()
			return _result(false, removed.reason)
	map.plots[cell] = plot
	_inventory.end_batch()
	changed.emit(map_id, cell)
	return _result(true, action)


func _inside(map: Dictionary, cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < map.dimensions.x and cell.y < map.dimensions.y


func _empty_plot() -> Dictionary:
	var plot := {"tilled":false, "seed_id":&"", "watered":false}
	if not _crop_rules.is_empty():
		plot["growth"] = 0
	return plot


func is_mature(plot: Dictionary) -> bool:
	return _crop_rules.has(plot.get("seed_id", &"")) and int(plot.get("growth", 0)) >= int(_crop_rules[plot.seed_id].nights)


# 整份收获物入包成功才清作物；满包时整株留地，成功保留耕地及水分。
func _harvest(map_id: StringName, cell: Vector2i, plot: Dictionary) -> Dictionary:
	var produce: StringName = _crop_rules[plot.seed_id].produce
	if _inventory.begin_batch() != &"":
		return _result(false, &"inventory_busy")
	var result: Dictionary = _inventory.try_add(produce, 1)
	if not result.ok:
		_inventory.end_batch()
		return result
	plot.seed_id = &""
	plot.growth = 0
	_maps[map_id].plots[cell] = plot
	_inventory.end_batch()
	changed.emit(map_id, cell)
	return {"ok":true, "reason":&"harvest", "item_id":produce, "quantity":1}


# 导出副本；settle_night=true 时只在副本中结算成长/清水，不改今天的田地。
# 世界模块据此先保存次日候选，失败仍留在今天。
func export_plots(map_id: StringName, settle_night: bool = false) -> Array:
	var entries: Array = []
	for cell in get_plots(map_id):
		var plot := get_plot(map_id, cell)
		var growth := int(plot.get("growth", 0))
		if settle_night and plot.watered and _crop_rules.has(plot.seed_id):
			growth = mini(growth + 1, int(_crop_rules[plot.seed_id].nights))
		entries.append({"cell":[cell.x, cell.y], "tilled":plot.tilled, "seed_id":String(plot.seed_id),
			"watered":false if settle_night else plot.watered, "growth":growth})
	return entries


# 全部格子校验通过（坐标、重复、作物、成长范围）后，再一次替换农田。
func restore_plots(map_id: StringName, entries: Array) -> StringName:
	if _busy or not _maps.has(map_id) or _crop_rules.is_empty():
		return &"invalid_farm_state"
	var map: Dictionary = _maps[map_id]
	if entries.size() > map.dimensions.x * map.dimensions.y:
		return &"invalid_farm_state"
	var candidate: Dictionary = {}
	for row in entries:
		if not row is Dictionary or not row.has_all(["cell", "tilled", "seed_id", "watered", "growth"]):
			return &"invalid_farm_state"
		if not row.cell is Array or row.cell.size() != 2 or not _integer(row.cell[0]) or not _integer(row.cell[1]):
			return &"invalid_farm_state"
		var cell := Vector2i(int(row.cell[0]), int(row.cell[1]))
		if not _inside(map, cell) or map.blocked.has(cell) or candidate.has(cell):
			return &"invalid_farm_state"
		if not row.tilled is bool or not row.tilled or not row.watered is bool or not row.seed_id is String or not _integer(row.growth):
			return &"invalid_farm_state"
		var seed := StringName(row.seed_id)
		var growth := int(row.growth)
		if (seed == &"" and growth != 0) or (seed != &"" and not _crop_rules.has(seed)) or growth < 0:
			return &"invalid_farm_state"
		if seed != &"" and growth > int(_crop_rules[seed].nights):
			return &"invalid_farm_state"
		candidate[cell] = {"tilled":true, "seed_id":seed, "watered":row.watered, "growth":growth}
	map.plots = candidate
	return &""


func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and absf(float(value)) < 2147483647


func _result(ok: bool, reason: StringName) -> Dictionary:
	return {"ok":ok, "reason":reason}
