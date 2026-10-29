extends SceneTree
## QA-only v1 fixtures. No game UI calls this script or writes old-format saves.
const World = preload("res://scripts/run_state.gd")
const Slot = preload("res://scripts/save_slot.gd")
const Params = preload("res://scripts/test_config.gd")
const Layout = preload("res://scripts/layout.gd")
func _initialize() -> void:
	var profile := OS.get_environment("BP_V09_PROFILE")
	var prefix := OS.get_environment("BP_V09_PROFILE_ROOT").replace("\\","/").to_lower()
	if not profile.begins_with("qa-legacy-") or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(prefix+"/"):
		push_error("Refusing non-QA fixture path"); quit(1); return
	var owned := profile.contains("owned") and not profile.contains("unowned")
	var store: RefCounted = Slot.new(Params.SLOT_LABEL)
	if FileAccess.file_exists(store.path) or FileAccess.file_exists(store.path+".bak"):
		push_error("Refusing to replace existing QA fixture"); quit(1); return
	var data: Dictionary = World.new_game().capture()
	data.day = 2
	data.region = "farm"
	data.can_picked = owned
	data.facing = "left"
	var feet := Layout.tile_center(1)+Vector2(0,65)
	data.position = [feet.x,feet.y]
	data.inventory.selected = 1 if owned else 2
	data.inventory.slots[1] = {"item_id":String(Params.CAN) if owned else "","quantity":1 if owned else 0}
	data.inventory.slots[2].quantity = 7
	data.inventory.slots[3] = {"item_id":String(Params.PRODUCE),"quantity":6 if owned else 2}
	data.plots = [{"cell":[0,0],"tilled":true,"seed_id":String(Params.SEED),"watered":false,"growth":0}, {"cell":[1,0],"tilled":true,"seed_id":String(Params.SEED),"watered":false,"growth":1}]
	var decoded: Dictionary = World.from_snapshot(data)
	if not decoded.ok: push_error("Invalid legacy fixture"); quit(1); return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Slot.ROOT))
	data.erase("home_corner")
	var body := JSON.stringify(data,"",true,true)
	var file := FileAccess.open(store.path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":1,"commit":"0123456789abcdef0123456789abcdef","checksum":body.sha256_text(),"payload":body},"",true,true))
	file.close()
	print("LEGACY_NATIVE_FIXTURE=",JSON.stringify({"profile":profile,"owned":owned,"slot":ProjectSettings.globalize_path(store.path),"fixture_only":true}))
	quit(0)
