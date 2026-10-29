extends RefCounted
## One dedicated internal slot. No directory outside this project's user:// is accepted.
const World = preload("res://scripts/run_state.gd")
const VERSION := 2
const LEGACY_VERSION := 1
const MAX_BYTES := 1048576
const ROOT := "user://saves-v09"
var path := ""
var busy := false
# Fault injection exists only for isolated model tests, never selected by game UI.
var test_fault := ""

func _init(slot_name: String = "greenleaf_internal") -> void:
	if slot_name.is_empty() or slot_name.length() > 64:
		return
	for letter in slot_name:
		if not ((letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9") or letter == "_"):
			return
	path = ROOT.path_join(slot_name + ".json")

func inspect() -> Dictionary:
	return _available()

func load_snapshot() -> Dictionary:
	return _available()

func _available() -> Dictionary:
	var primary := _read(path)
	if path.is_empty() or primary.ok:
		return primary
	var backup := _read(path + ".bak")
	if backup.ok:
		# Keep the primary's concurrency token, separately from the backup bytes.
		# Recovery is explicit in the UI; merely inspecting never repairs/writes disk.
		backup["backup_token"] = backup.token
		backup.token = primary.get("token", "")
		backup.reason = &"recovery_available"
		backup["source"] = "backup"
		backup["primary_reason"] = primary.reason
		return backup
	if primary.reason == &"missing" and backup.reason != &"missing":
		return {"ok":false,"reason":&"invalid_backup","token":"","backup_reason":backup.reason}
	return primary

func save_snapshot(snapshot: Variant, expected_token: String, allow_invalid_replace := false) -> Dictionary:
	if path.is_empty() or busy:
		return _error(&"invalid_slot")
	var candidate := World.from_snapshot(snapshot)
	if not candidate.ok:
		return _error(&"invalid_snapshot")
	busy = true
	var result := _save(candidate.world.capture(), expected_token, allow_invalid_replace)
	busy = false
	return result

func _save(snapshot: Dictionary, expected_token: String, allow_invalid_replace: bool) -> Dictionary:
	var previous := _read(path)
	if previous.reason in [&"unreadable", &"oversized"]:
		return _error(&"unreadable")
	if previous.get("token", "") != expected_token:
		return _error(&"save_conflict")
	if previous.reason != &"missing" and not previous.ok and not allow_invalid_replace:
		return _error(&"invalid_existing")
	var directory := ProjectSettings.globalize_path(ROOT)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return _error(&"write_failed")
	var commit := Crypto.new().generate_random_bytes(16).hex_encode()
	# Hash the exact payload bytes, not re-serialized parsed floating point numbers.
	# JSON decimal parsing can differ in the last binary digit for a moving actor/clock.
	var body := JSON.stringify(snapshot, "", true, true)
	var text := JSON.stringify({"version": VERSION, "commit": commit, "checksum": body.sha256_text(), "payload": body}, "", true, true)
	var temporary := path + ".tmp"
	if _write_checked(temporary, text) != OK:
		return _error(&"write_failed")
	var prepared := _read(temporary)
	if not prepared.ok or prepared.commit != commit:
		return _error(&"verification_failed")
	if previous.ok:
		if _write_checked(path + ".bak.tmp", previous.text) != OK or _replace(path + ".bak.tmp", path + ".bak") != OK:
			return _error(&"backup_failed")
		var backup := _read(path + ".bak")
		if not backup.ok or backup.token != previous.token:
			return _error(&"backup_failed")
	elif previous.reason != &"missing":
		if _write_checked(path + ".invalid-" + commit, previous.text) != OK:
			return _error(&"archive_failed")
	var replacement := _replace(temporary, path)
	var current := _read(path)
	if current.ok and current.commit == commit:
		return {"ok": true, "reason": &"saved", "token": current.token, "commit": commit}
	if current.ok and current.get("token", "") == expected_token:
		return _error(&"replace_failed" if replacement != OK else &"verification_failed")
	# Windows DirAccess.rename can remove the destination before moving source.
	# A failed native move may therefore leave no primary. Validate the prior
	# snapshot in .bak and expose it for F7/startup recovery instead of empty-slot.
	var available := _available()
	if available.ok and available.get("source", "") == "backup":
		return {"ok":false,"reason":&"replace_failed_recoverable","recoverable":true,
			"token":available.token,"backup_commit":available.commit,"primary_reason":current.reason}
	if current.get("token", "") == expected_token:
		return _error(&"replace_failed" if replacement != OK else &"verification_failed")
	return {"ok": false, "reason": &"commit_uncertain", "uncertain": true, "commit": commit}

func _read(file_path: String) -> Dictionary:
	if file_path.is_empty():
		return _error(&"invalid_slot")
	if test_fault == "read_unavailable" and file_path == path:
		return _error(&"unreadable")
	if not FileAccess.file_exists(file_path):
		return _error(&"missing")
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return _error(&"unreadable")
	if file.get_length() > MAX_BYTES:
		file.close()
		return _error(&"oversized")
	var text := file.get_as_text()
	file.close()
	var result := {"ok": false, "reason": &"invalid_save", "token": text.sha256_text(), "text": text}
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return result
	var data: Dictionary = parser.data
	if data.size() != 4 or not data.has_all(["version", "commit", "checksum", "payload"]):
		return result
	if not (data.version is int or data.version is float) or (data.version != LEGACY_VERSION and data.version != VERSION) or not data.commit is String or data.commit.length() != 32 or not data.commit.is_valid_hex_number(false) or not data.checksum is String:
		return result
	if not data.payload is String or data.payload.sha256_text() != data.checksum:
		return result
	var payload := JSON.new()
	if payload.parse(data.payload) != OK:
		return result
	if not payload.data is Dictionary or payload.data.has("home_corner") != (data.version==VERSION):
		return result
	var decoded := World.from_snapshot(payload.data)
	if not decoded.ok:
		if decoded.reason == &"legacy_tool_space": result.reason = &"legacy_tool_space"
		return result
	result.ok = true
	result.reason = &"loaded"
	result["world"] = decoded.world
	result["commit"] = data.commit
	result["upgraded_can"] = decoded.get("upgraded_can", false)
	result["upgraded_corner"] = decoded.get("upgraded_corner", false)
	result["relocated_for_table"] = decoded.get("relocated_for_table", false)
	return result

func _write_checked(file_path: String, text: String) -> Error:
	if test_fault == "write" and file_path == path + ".tmp":
		return ERR_CANT_CREATE
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return ERR_CANT_CREATE
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	var readback := FileAccess.open(file_path, FileAccess.READ)
	if readback == null:
		return ERR_CANT_OPEN
	var matched := readback.get_as_text() == text
	readback.close()
	return OK if matched else ERR_FILE_CORRUPT

func _replace(source: String, target: String) -> Error:
	if test_fault == "replace" and target == path:
		return ERR_CANT_CREATE
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(target))

static func _canonical(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = _canonical(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item in value:
			result.append(_canonical(item))
		return result
	if value is float and is_finite(value) and value == floor(value) and absf(value) < 2147483647:
		return int(value)
	return value

static func _error(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason}

