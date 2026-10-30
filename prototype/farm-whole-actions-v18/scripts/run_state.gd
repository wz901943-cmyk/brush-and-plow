extends RefCounted
## V09 live state. Detached snapshots; only a validated legacy missing can is upgraded once.
signal changed
const Params = preload("res://scripts/test_config.gd")
const Layout = preload("res://scripts/layout.gd")
const Geo = preload("res://scripts/geometry.gd")
const Calendar = preload("res://scripts/calendar.gd")
const Inventory = preload("res://scripts/model/inventory.gd")
const Bridge = preload("res://scripts/farm_bridge.gd")
const GAME := "brush_plow_v09_internal"
const MAX_DAY := 1000000
const CORNER_ID := "homestead.old_table_corner"
var inventory: RefCounted
var bridge: RefCounted
var day := 1
var clock_seconds := Params.DAY_SECONDS * Params.WAKE_HOUR / 24.0
var region_id := "courtyard"
var position := Geo.project(Layout.COURT_SPAWN)
var facing := "down"
# Retain the V09 snapshot key for compatibility; it now means tool ownership.
var can_picked := false
var revision := 0
# Belongs to this fixed place, never to a movable furniture instance.
var home_corner := {"id":CORNER_ID,"repaired":false,"used":false,"color":0}

static func _empty() -> RefCounted:
	var state: RefCounted = new()
	state.inventory = Inventory.new()
	var configured: Dictionary = state.inventory.configure(Params.definitions(), Params.INVENTORY_SLOTS)
	if not configured.ok:
		return null
	state.bridge = Bridge.new()
	if state.bridge.configure(state.inventory, Params.crop_rules()) != &"" or state.bridge.register_v08_farm(Params.ACTION_RANGE) != &"":
		return null
	return state

static func new_game() -> RefCounted:
	var state: RefCounted = _empty()
	var slots: Array = []
	for i in Params.INVENTORY_SLOTS:
		slots.append({"item_id": "", "quantity": 0})
	slots[0] = {"item_id": String(Params.HOE), "quantity": 1}
	slots[1] = {"item_id": String(Params.CAN), "quantity": 1}
	slots[2] = {"item_id": String(Params.SEED), "quantity": Params.INITIAL_SEEDS}
	state.inventory.restore_state({"capacity": Params.INVENTORY_SLOTS, "slots": slots, "selected": 0})
	state.can_picked = true
	var plots: Array = []
	for i in Params.FAMILY_PLANTED:
		plots.append({"cell": [i % Layout.COLS, floori(float(i) / Layout.COLS)], "tilled": true,
			"seed_id": String(Params.SEED), "watered": false, "growth": 0})
	state.bridge.farm.restore_plots(&"farm", plots)
	return state

func calendar_date() -> Dictionary:
	return Calendar.date_for_day(day)

func capture() -> Dictionary:
	return {"game": GAME, "day": day, "clock_seconds": clock_seconds, "region": region_id,
		"position": [position.x, position.y], "facing": facing, "can_picked": can_picked,
		"inventory": inventory.export_state(), "farm_map": "farm", "plots": bridge.farm.export_plots(&"farm"),
		"home_corner":home_corner.duplicate(true)}

static func from_snapshot(data: Variant) -> Dictionary:
	var keys := ["game", "day", "clock_seconds", "region", "position", "facing", "can_picked", "inventory", "farm_map", "plots"]
	if not data is Dictionary or not data.has_all(keys):
		return _error(&"invalid_snapshot")
	var legacy_corner: bool = not data.has("home_corner")
	if data.size() != keys.size() + (0 if legacy_corner else 1) or (not legacy_corner and not valid_corner(data.home_corner)):
		return _error(&"invalid_snapshot")
	if data.game != GAME or data.farm_map != "farm" or not _integer(data.day) or int(data.day) < 1 or int(data.day) > MAX_DAY:
		return _error(&"invalid_snapshot")
	if not _number(data.clock_seconds) or float(data.clock_seconds) < 0 or float(data.clock_seconds) >= Params.DAY_SECONDS:
		return _error(&"invalid_snapshot")
	if not data.region is String or data.region not in ["courtyard", "farm"] or not data.facing is String or data.facing not in ["up", "down", "left", "right"]:
		return _error(&"invalid_snapshot")
	if not data.position is Array or data.position.size() != 2 or not _number(data.position[0]) or not _number(data.position[1]):
		return _error(&"invalid_snapshot")
	var point := Vector2(data.position[0], data.position[1])
	# An older valid position can overlap the newly added table. Validate against
	# the old obstacle set first, then relocate only that legacy case to its seat.
	if not Layout.is_free(data.region, point, not legacy_corner) or not data.can_picked is bool or not data.inventory is Dictionary or not data.plots is Array:
		return _error(&"invalid_snapshot")
	var candidate: RefCounted = _empty()
	if candidate.inventory.restore_state(data.inventory) != &"" or candidate.bridge.farm.restore_plots(&"farm", data.plots) != &"":
		return _error(&"invalid_snapshot")
	if candidate.total(Params.HOE) != 1 or candidate.total(Params.CAN) != (1 if data.can_picked else 0):
		return _error(&"invalid_snapshot")
	for plot: Dictionary in candidate.bridge.farm.get_plots(&"farm").values():
		if int(plot.growth) > int(data.day) - 1:
			return _error(&"invalid_snapshot")
	candidate.day = int(data.day)
	candidate.clock_seconds = float(data.clock_seconds)
	candidate.region_id = data.region
	candidate.position = point
	candidate.facing = data.facing
	candidate.can_picked = data.can_picked
	if not legacy_corner:
		candidate.home_corner = {"id":CORNER_ID,"repaired":data.home_corner.repaired,"used":data.home_corner.used,"color":int(data.home_corner.color)}
	var relocated: bool = legacy_corner and not Layout.is_free(data.region, point)
	if relocated: candidate.position = Geo.project(Layout.TABLE_SEAT)
	# Only fully valid older, unowned-can snapshots are upgraded. The detached
	# candidate owns its data; no input/live state or disk file is partially changed.
	var upgraded: bool = not candidate.can_picked
	if upgraded:
		var added: Dictionary = candidate.inventory.try_add(Params.CAN, 1)
		if not added.ok:
			return _error(&"legacy_tool_space")
		candidate.can_picked = true
	return {"ok": true, "world": candidate, "upgraded_can": upgraded, "upgraded_corner":legacy_corner, "relocated_for_table":relocated}

static func valid_corner(value: Variant) -> bool:
	if not value is Dictionary or value.size()!=4 or not value.has_all(["id","repaired","used","color"]): return false
	if value.id!=CORNER_ID or not value.repaired is bool or not value.used is bool or not _integer(value.color): return false
	return (not value.repaired and not value.used and value.color==0) or (value.repaired and not value.used and value.color==1) or (value.repaired and value.used and value.color==2)

func corner_access(feet: Vector2) -> Dictionary:
	if region_id!="courtyard" or not feet.is_finite() or feet.distance_to(Geo.project(Layout.TABLE_SEAT))>Params.TABLE_RANGE:
		return _error(&"too_far")
	return {"ok":true}

func repair_table(feet: Vector2) -> Dictionary:
	var access := corner_access(feet)
	if not access.ok: return access
	if home_corner.repaired: return _error(&"already_repaired")
	home_corner.repaired = true
	home_corner.color = 1
	revision += 1
	changed.emit()
	return {"ok":true,"advanced":true}

func complete_table_use(feet: Vector2) -> Dictionary:
	var access := corner_access(feet)
	if not access.ok: return access
	if not home_corner.repaired: return _error(&"not_repaired")
	if home_corner.used: return {"ok":true,"advanced":false}
	home_corner.used = true
	home_corner.color = 2
	revision += 1
	changed.emit()
	return {"ok":true,"advanced":true}

func total(id: StringName) -> int:
	var count := 0
	for slot: Dictionary in inventory.get_slots():
		if slot.item_id == id:
			count += slot.quantity
	return count

func plot(index: int) -> Dictionary:
	var target: Dictionary = bridge.resolve(&"farm", index)
	return bridge.farm.get_plot(&"farm", target.cell) if target.ok else {}

func selected_action() -> StringName:
	var selection: Dictionary = inventory.get_selection()
	var definition: Dictionary = inventory.get_definition(selection.get("item_id", &""))
	return &"plant" if definition.get("kind", "") == "seed" else StringName(definition.get("tool_action", ""))

func select_slot(index: int) -> Dictionary:
	var before: Dictionary = inventory.get_selection()
	var result: Dictionary = inventory.select_slot(index)
	if result.ok and before != inventory.get_selection():
		revision += 1
		changed.emit()
	return result

func preview_action(index: int, action: StringName, feet: Vector2) -> Dictionary:
	if region_id != "farm":
		return _error(&"outside")
	var shadow: RefCounted = _empty()
	shadow.inventory.restore_state(inventory.export_state())
	shadow.bridge.farm.restore_plots(&"farm", bridge.farm.export_plots(&"farm"))
	return shadow.bridge.apply_action(&"farm", index, feet, action)

func commit_action(index: int, action: StringName, feet_at_start: Vector2) -> Dictionary:
	if region_id != "farm":
		return _error(&"outside")
	var result: Dictionary = bridge.apply_action(&"farm", index, feet_at_start, action)
	if result.ok:
		revision += 1
		changed.emit()
	return result

func sleep_once(expected_day: int) -> Dictionary:
	return _settle_day(expected_day, Params.DAY_SECONDS * Params.WAKE_HOUR / 24.0, true)

func advance_clock(delta: float, paused: bool) -> int:
	if paused or not is_finite(delta) or delta < 0 or delta > Params.DAY_SECONDS:
		return 0
	var next := clock_seconds + delta
	if next < Params.DAY_SECONDS:
		clock_seconds = next
		return 0
	var result := _settle_day(day, next - Params.DAY_SECONDS, false)
	return 1 if result.ok else 0

func _settle_day(expected_day: int, next_clock: float, go_home: bool) -> Dictionary:
	if expected_day != day or day >= MAX_DAY:
		return _error(&"stale_day")
	var data := capture()
	data.day = day + 1
	data.clock_seconds = next_clock
	data.plots = bridge.farm.export_plots(&"farm", true)
	if go_home:
		data.region = "courtyard"
		var wake := Geo.project(Layout.COURT_SPAWN)
		data.position = [wake.x, wake.y]
		data.facing = "down"
	var decoded := from_snapshot(data)
	if not decoded.ok:
		return decoded
	_adopt(decoded.world)
	return {"ok": true, "reason": &"next_day", "day": day}

func _adopt(candidate: RefCounted) -> void:
	inventory = candidate.inventory
	bridge = candidate.bridge
	day = candidate.day
	clock_seconds = candidate.clock_seconds
	region_id = candidate.region_id
	position = candidate.position
	facing = candidate.facing
	can_picked = candidate.can_picked
	home_corner = candidate.home_corner.duplicate(true)
	revision += 1
	changed.emit()

static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func _integer(value: Variant) -> bool:
	return _number(value) and float(value) == floor(float(value))

static func _error(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason}

