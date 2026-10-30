extends RefCounted
## Internal V09 test parameters, NOT final game values or a content/slot promise.
const BUILD := "V18-near-hoe-range-03"
## Confirmed calendar rules; independent from the prototype balance values below.
const CALENDAR_DAYS_PER_TERM := 7
const CALENDAR_DAYS_PER_YEAR := 168
const CALENDAR_START_TERM := &"summer_solstice"
const CALENDAR_START_TERM_DAY := 1
const SLOT_LABEL := "greenleaf_v09_internal"
const DAY_SECONDS := 1200.0
const WAKE_HOUR := 8.0
const GROWTH_NIGHTS := 1
const INITIAL_SEEDS := 8
const INVENTORY_SLOTS := 4
const PRODUCE_STACK := 6
const FAMILY_PLANTED := 1
const WALK_SPEED := 155.0
const BODY_RADIUS := 9.0
const VISIBLE_HEIGHT := 72.0
const ACTION_RANGE := 98.0
# Latest user-authorized near-operation candidate, not a frozen balance value.
# Distances remain measured to the selected cell centre, not the mouse pixel.
const HOE_ACTION_RANGE := 64.0
const PICKUP_RANGE := 66.0
const SLEEP_RANGE := 84.0
# Old-table sample only: no material price, food cost or healing rule is implied.
const TABLE_RANGE := 80.0
const TEA_SECONDS := 3.0
const HOE := &"v09_hoe"
const CAN := &"v09_can"
const SEED := &"v09_greenleaf_seed"
const PRODUCE := &"v09_greenleaf"
const Definition = preload("res://scripts/model/item_definition.gd")

static func range_for_action(action: StringName) -> float:
	return HOE_ACTION_RANGE if action==&"till" else ACTION_RANGE

static func within_range(feet: Vector2,center: Vector2,reach: float) -> bool:
	return feet.is_finite() and center.is_finite() and feet.distance_to(center)<=reach

static func definitions() -> Array:
	var result: Array = []
	for row in [[HOE, "锄头", "tool", 1, &"till"], [CAN, "水壶", "tool", 1, &"water"],
			[SEED, "青菜种子（测试）", "seed", 99, &""], [PRODUCE, "青菜（测试）", "material", PRODUCE_STACK, &""]]:
		var item := Definition.new()
		item.item_id = row[0]
		item.display_name = row[1]
		item.kind = row[2]
		item.max_stack = row[3]
		item.tool_action = row[4]
		result.append(item)
	return result

static func crop_rules() -> Dictionary:
	return {SEED: {"produce": PRODUCE, "nights": GROWTH_NIGHTS}}

