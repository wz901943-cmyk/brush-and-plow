extends RefCounted
## 按稳定物品 ID 查定义；初始化时校验并复制 Resource，避免共享可变资源。
## 外部修改资源时，不会悄悄改变已有背包的堆叠规则。

const Definition = preload("res://scripts/model/item_definition.gd")

var _definitions: Dictionary = {}
var _configured: bool = false


# 候选目录拒绝重复 ID/无效定义，全部通过后才启用。
func configure(definitions: Array) -> StringName:
	if _configured:
		return &"already_configured"
	if definitions.is_empty():
		return &"empty_catalog"
	var candidate: Dictionary = {}
	for definition in definitions:
		if not definition is Definition:
			return &"invalid_definition"
		var error: StringName = definition.validation_error()
		if error != &"":
			return error
		if candidate.has(definition.item_id):
			return &"duplicate_item_id"
		candidate[definition.item_id] = definition.snapshot()
	_definitions = candidate
	_configured = true
	return &""


func get_definition(item_id: StringName) -> Dictionary:
	return _definitions.get(item_id, {}).duplicate(true)
