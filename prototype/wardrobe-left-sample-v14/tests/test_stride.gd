extends SceneTree
const M=preload("res://scripts/left_motion.gd")
var failures:Array=[]
var maximum_drift:=0.0
var maximum_length_error:=0.0

func _initialize()->void:
	call_deferred("run")

func run()->void:
	for i in range(1201):
		var t:float=i*M.CYCLE/1200.0
		var pose:Dictionary=M.pose(t/M.CYCLE,true)
		for side in ["near","far"]:
			var p:Dictionary=pose[side]
			if not p.reachable:failures.append("unreachable %s %d"%[side,i])
			maximum_length_error=maxf(maximum_length_error,maxf(absf(p.hip.distance_to(p.knee)-p.lengths.x),absf(p.knee.distance_to(p.ankle)-p.lengths.y)))
	# Sample each stance in WORLD coordinates while the actor translates left at 155.
	for side in ["near","far"]:
		var rest:Dictionary=M.NEAR if side=="near" else M.FAR
		var start:Vector2=M.leg(rest,0.0,true).sole
		for i in range(601):
			var t:float=(M.CYCLE/2.0)*i/600.0
			var p:Dictionary=M.leg(rest,t/M.CYCLE,true)
			var rendered_sole:Vector2=p.sole
			maximum_drift=maxf(maximum_drift,(rendered_sole+Vector2(-M.SPEED*t,0)).distance_to(start))
	if maximum_drift>0.001:failures.append("stance slip")
	if maximum_length_error>0.001:failures.append("bone stretching")
	var result:Dictionary={"phase_samples":1201,"stance_samples_per_leg":601,"speed":M.SPEED,"height":M.HEIGHT,"cycle_seconds":M.CYCLE,"maximum_stance_world_drift":maximum_drift,"maximum_bone_length_error":maximum_length_error,"failures":failures,"scope":"analytic shared leg template; not clothing or visual acceptance"}
	DirAccess.make_dir_recursive_absolute("res://.local-data/evidence")
	FileAccess.open("res://.local-data/evidence/stride-check.json",FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print(JSON.stringify(result))
	quit(0 if failures.is_empty() else 1)
