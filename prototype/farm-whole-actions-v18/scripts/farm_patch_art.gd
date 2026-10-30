extends RefCounted
## Display-only local sample. Tile identities, collision and rules remain in V11.
const Geo = preload("res://scripts/geometry.gd")
const Layout = preload("res://scripts/layout.gd")
const Params = preload("res://scripts/test_config.gd")
const SOILS := {
	&"raw": preload("res://assets/farm-patch/soil-raw.svg"),
	&"dry": preload("res://assets/farm-patch/soil-dry.svg"),
	&"wet": preload("res://assets/farm-patch/soil-wet.svg")
}
const CROPS := {
	&"seedling": preload("res://assets/farm-patch/greenleaf-seedling.svg"),
	&"mature": preload("res://assets/farm-patch/greenleaf-mature.svg")
}
const UV := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
const CROP_ANCHOR := Vector2(48, 99)
const CROP_SCALE := 0.46 # Local visual test parameter; no character/world scale change.

static func presentation(plot: Dictionary, mature: bool) -> Dictionary:
	return {"soil": &"raw" if not plot.tilled else (&"wet" if plot.watered else &"dry"),
		"crop": &"" if plot.seed_id == &"" else (&"mature" if mature else &"seedling")}

static func draw_surroundings(canvas: CanvasItem) -> void:
	var center := Layout.PLOT.get_center()
	for layer in 3:
		var points := PackedVector2Array()
		var radius := Vector2(139-layer*8, 105-layer*6)
		for i in 28:
			var angle := TAU*i/28.0
			points.append(Geo.project(center+Vector2(cos(angle)*radius.x,sin(angle)*radius.y)))
		canvas.draw_colored_polygon(points, Color(0.78,0.82,0.65,0.12))
	for point in [Vector2(463,421),Vector2(691,427),Vector2(704,559),Vector2(590,591)]:
		var feet := Geo.project(point)
		canvas.draw_line(feet,feet+Vector2(-3,-6),Color("9eb184"),1.5,true)
		canvas.draw_line(feet,feet+Vector2(3,-7),Color("9eb184"),1.5,true)

static func draw_path_accent(canvas: CanvasItem) -> void:
	# A few light pencil marks inside the existing lane, with no rectangular
	# colour overlay that could look like an unexplained object on the path.
	for pair in [[Vector2(425,574),Vector2(442,585)],
			[Vector2(444,583),Vector2(458,592)],[Vector2(454,599),Vector2(465,606)]]:
		canvas.draw_line(Geo.project(pair[0]),Geo.project(pair[1]),Color("eadcba"),1.4,true)

static func draw_patch(canvas: CanvasItem, world: RefCounted, target: int, feet: Vector2, reach: float) -> void:
	var rows: Array[Dictionary] = []
	for i in Layout.COLS*Layout.ROWS:
		var plot: Dictionary = world.plot(i)
		var visual := presentation(plot,world.bridge.farm.is_mature(plot))
		var rect := Rect2(Layout.tile_ground(i)-Vector2.ONE*Layout.TILE_SIZE/2,Vector2.ONE*Layout.TILE_SIZE)
		var polygon := Geo.rect_points(rect.grow(-1))
		canvas.draw_polygon(polygon,PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE]),PackedVector2Array(UV),SOILS[visual.soil])
		rows.append({"index":i,"center":Layout.tile_center(i),"visual":visual})
	# All ground first: a later soil tile cannot paint over the previous plant.
	rows.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.center.y < b.center.y)
	for row in rows:
		if row.visual.crop != &"":
			var texture: Texture2D = CROPS[row.visual.crop]
			canvas.draw_texture_rect(texture,Rect2(row.center-CROP_ANCHOR*CROP_SCALE,texture.get_size()*CROP_SCALE),false)
			if row.visual.crop == &"mature":
				canvas.draw_arc(row.center+Vector2(0,1),21,0.15,PI-0.15,24,Color("d4bd7a"),1.5,true)
	# Interaction outline stays above all local art and uses the unchanged tile.
	if target>=0 and target<Layout.COLS*Layout.ROWS:
		var rect := Rect2(Layout.tile_ground(target)-Vector2.ONE*Layout.TILE_SIZE/2,Vector2.ONE*Layout.TILE_SIZE)
		var poly := Geo.rect_points(rect.grow(-2));poly.append(poly[0])
		var okay := Params.within_range(feet,Layout.tile_center(target),reach)
		canvas.draw_polyline(poly,Color("75624a"),5.5,true)
		canvas.draw_polyline(poly,Color("eaf8de") if okay else Color("f1c777"),3.2,true)
		canvas.draw_arc(Layout.tile_center(target)+Vector2(0,-4),7,0,TAU,18,Color("fff6d2"),1.5,true)
