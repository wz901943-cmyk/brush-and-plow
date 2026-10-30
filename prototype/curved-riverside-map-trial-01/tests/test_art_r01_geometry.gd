extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func vector(value: Vector2) -> Array:
	return [snappedf(value.x,.001),snappedf(value.y,.001)]

func geometry(scene: Node) -> Array[String]:
	var records: Array[String] = []
	for node in scene.find_children("*","CollisionPolygon2D",true,false):
		var points: Array = []
		for p in node.polygon:
			points.append(vector(node.global_transform * p))
		records.append(JSON.stringify({"type":"polygon","points":points,"layer":node.get_parent().collision_layer,"mask":node.get_parent().collision_mask}))
	for node in scene.find_children("*","CollisionShape2D",true,false):
		if node.shape is CircleShape2D:
			records.append(JSON.stringify({"type":"circle","center":vector(node.global_position),"radius":node.shape.radius,"scale":vector(node.global_scale),"layer":node.get_parent().collision_layer,"mask":node.get_parent().collision_mask}))
	records.sort()
	return records

func run() -> void:
	var previous := GDScript.new()
	previous.source_code = FileAccess.get_file_as_string("res://tests/fixtures/map_trial-before-r01.gd")
	if previous.reload() != OK:
		quit(2)
		return
	var baseline := Node2D.new()
	baseline.set_script(previous)
	root.add_child(baseline)
	await process_frame
	var before := geometry(baseline)
	baseline.queue_free()
	await process_frame
	var current = load("res://main.tscn").instantiate()
	root.add_child(current)
	await process_frame
	var after := geometry(current)
	var equal := before == after and not before.is_empty()
	var output := FileAccess.open(OS.get_environment("BP_TRIAL_OUTPUT").path_join("geometry-comparison.json"),FileAccess.WRITE)
	output.store_string(JSON.stringify({"all_colliders_identical":equal,"before_count":before.size(),"after_count":after.size(),"baseline_source":"art-r01-before/scripts/map_trial.gd","current":after},"  "))
	print("%s collision geometry unchanged: %d before / %d after" % ["PASS" if equal else "FAIL",before.size(),after.size()])
	quit(0 if equal else 1)
