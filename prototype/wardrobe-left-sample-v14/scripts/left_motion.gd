extends RefCounted
## One motion clock shared by both complete outfit presets. Coordinates are world units.
const SPEED := 155.0
const HEIGHT := 72.0
const SOURCE_HEIGHT := 678.0
const SCALE := HEIGHT / SOURCE_HEIGHT
const ROOT := Vector2(377.0,675.5)
const CYCLE := 0.24
const STRIDE := SPEED * CYCLE
const WALK_DROP := 3.8
const NEAR := {"hip":Vector2(410,500),"knee":Vector2(410,603),"ankle":Vector2(410,650),"sole":Vector2(378,713),"lift":2.0}
const FAR := {"hip":Vector2(360,480),"knee":Vector2(365,585),"ankle":Vector2(360,612),"sole":Vector2(350,648),"lift":1.2}

static func world(source:Vector2)->Vector2:
	return (source-ROOT)*SCALE

static func foot(q:float, rest:Vector2, lift:float)->Vector2:
	q=fposmod(q,1.0)
	var u:float=q*2.0 if q<0.5 else (q-0.5)*2.0
	var x:float=-STRIDE/4.0+STRIDE/2.0*u if q<0.5 else STRIDE/4.0-STRIDE/2.0*smoothstep(0.0,1.0,u)
	return rest+Vector2(x,0.0 if q<0.5 else -lift*sin(PI*u))

static func ik(hip:Vector2,ankle:Vector2,l1:float,l2:float)->Dictionary:
	var d:float=hip.distance_to(ankle)
	var axis:Vector2=(ankle-hip).normalized()
	var along:float=(l1*l1-l2*l2+d*d)/(2.0*maxf(d,0.00001))
	var bend:float=sqrt(maxf(0.0,l1*l1-along*along))
	var knee:Vector2=hip+axis*along+Vector2(-axis.y,axis.x)*bend
	return {"hip":hip,"knee":knee,"ankle":ankle,"reachable":d<=l1+l2+0.00001 and d>=absf(l1-l2)-0.00001,"lengths":Vector2(l1,l2)}

static func leg(rest:Dictionary,q:float,walking:bool)->Dictionary:
	var hip:Vector2=world(rest.hip)+Vector2(0,WALK_DROP if walking else 0.0)
	var sole:Vector2=foot(q,world(rest.sole),rest.lift) if walking else world(rest.sole)
	var ankle:Vector2=sole-(rest.sole-rest.ankle)*SCALE
	var result:Dictionary=ik(hip,ankle,rest.hip.distance_to(rest.knee)*SCALE,rest.knee.distance_to(rest.ankle)*SCALE)
	result.sole=sole
	result.stance=walking and fposmod(q,1.0)<0.5
	return result

static func pose(phase:float,walking:bool)->Dictionary:
	return {"near":leg(NEAR,phase,walking),"far":leg(FAR,phase+0.5,walking),"body_offset":Vector2(0,WALK_DROP if walking else 0.0)}

static func rigid(source:Vector2,rest_a:Vector2,rest_b:Vector2,target_a:Vector2,target_b:Vector2)->Vector2:
	var angle:float=(target_b-target_a).angle()-(rest_b-rest_a).angle()
	return target_a+(source-rest_a).rotated(angle)*SCALE
