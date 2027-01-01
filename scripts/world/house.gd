class_name House
extends Node3D

const GRASS := [Color("ffffff"), Color("d9e0b0"), Color("b9cf9a"), Color("f2e6b8"), Color("a8bd84")]
const GRIT := [Color("8a6b4a"), Color("b59a76"), Color("5f4a37"), Color("9a8f80"), Color("d2bd98"), Color("6f6254")]

## How high an ant dares to go on the walls of the house.
const WALL_CLIMB := 3.0

var rooms := {}
var sun := DirectionalLight3D.new()
var air := Environment.new()
var mood := ""

var _lamps: Array[Light3D] = []
var _shut := {}
var _cap: Node3D
var _plug: Node3D
var _pane: Node3D
var _views: Array[StandardMaterial3D] = []


func _init() -> void:
	name = "House"


func build() -> void:
	for id: String in Plan.ROOMS:
		var room := Node3D.new()
		room.name = id
		add_child(room)
		rooms[id] = room
		_floor(id)
		_furnish(id)
	for wall: Dictionary in Plan.WALLS:
		_wall(wall)
	for row: Array in Plan.SCATTER:
		_scatter(row)
	_kitchen_details()
	_living_details()
	_garden_details()
	_ways()
	_light()


func set_mood(id: String, seconds := 0.0) -> void:
	mood = id
	var m: Dictionary = Plan.MOODS[id]
	var turn := Vector3(deg_to_rad(m.sun.x), deg_to_rad(m.sun.y), 0)
	var values := [
		[sun, "rotation", turn], [sun, "light_color", Color(m.warmth)], [sun, "light_energy", m.power], [air, "ambient_light_color", Color(m.room)], [air, "ambient_light_energy", m.fill],
		[air, "background_color", Color(m.sky)], [air, "background_energy_multiplier", m.glare], [air, "volumetric_fog_density", m.dust],
	]
	for view in _views:
		values.append([view, "albedo_color", Color(m.sky) * minf(m.glare, 1.6)])
	for lamp in _lamps:
		values.append([lamp, "light_energy", lamp.get_meta("power") * m.lamps])
	values.append([Surfaces.material("glow"), "emission_energy_multiplier", 0.6 + 4.5 * m.lamps])
	if seconds <= 0.0:
		for v: Array in values:
			v[0].set(v[1], v[2])
		return
	var tween := create_tween().set_parallel()
	for v: Array in values:
		tween.tween_property(v[0], v[1], v[2], seconds)


## Draws the room of the ant and those that can be seen from it.
func show_around(at: Vector3) -> void:
	var here := Plan.room_at(at)
	for id: String in rooms:
		(rooms[id] as Node3D).visible = here == "" or id == here or id in Plan.SEEN_FROM[here]


## Opens one of Plan.WAYS; a cut shows only the result.
func open_way(id: String, cut: bool) -> void:
	if not _shut.has(id):
		return
	(_shut[id] as Node).queue_free()
	_shut.erase(id)
	match id:
		"bridge": _lay_bridge(cut)
		"cap": _drop_cap(cut)
		"path": _push_dust(cut)
		"garden": _pane.position.z -= 15.4


func cap() -> Node3D:
	return _cap


func _lay_bridge(cut: bool) -> void:
	var bridge := Node3D.new()
	bridge.position = Vector3(56.0, -0.42, 15.0)
	bridge.rotation.y = PI / 2
	bridge.add_child(Props.place("bridge"))
	(rooms.kitchen as Node3D).add_child(bridge)
	if not cut:
		bridge.position.y = 2.6
		var tween := create_tween()
		tween.tween_property(bridge, "position:y", -0.42, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _drop_cap(cut: bool) -> void:
	if cut:
		_cap.transform = Transform3D(Basis(Vector3.UP, 0.7), Vector3(17.4, 0, 3.4))
		return
	var fall := func(t: float) -> void:
		var turn := Basis(Vector3.RIGHT, PI / 2 * (1.0 - t))
		_cap.transform = Transform3D(turn, Vector3(30.5, 0, -8.6) + turn * Vector3(0, 0, -1.48))
	create_tween().tween_method(fall, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _push_dust(cut: bool) -> void:
	var rest := Vector3(70.4, 0, -33.4)
	if cut:
		_plug.position = rest
		return
	var tween := create_tween().set_parallel()
	tween.tween_property(_plug, "position", rest, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_plug, "rotation", Vector3(0.3, 2.4, -1.2), 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _ways() -> void:
	var kitchen: Node3D = rooms.kitchen
	for bank: PackedVector2Array in Geometry2D.clip_polygons(PackedVector2Array(Plan.PUDDLE), Plan.corners(Plan.WAYS.bridge.block)):
		add_child(_fence(bank))
	for id: String in Plan.WAYS:
		_shut[id] = _fence(Plan.corners(Plan.WAYS[id].block))
		add_child(_shut[id])
	_water(kitchen, PackedVector2Array(Plan.PUDDLE))
	_cap = Props.place("bottle_cap", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(30.5, 1.48, -8.6)))
	kitchen.add_child(_cap)
	_plug = Node3D.new()
	_plug.position = Vector3(62.0, 0, -37.5)
	for part: Array in [["fluff_b", Vector3(-0.2, 0, -0.9), 1.15], ["fluff_a", Vector3(0.4, 0, 0.9), 0.95], ["fluff_b", Vector3(0.1, 1.2, 0.2), 1.0]]:
		_plug.add_child(Props.place(part[0], Transform3D(Basis(Vector3.UP, part[2] * 9.0).scaled(Vector3.ONE * part[2]), part[1])))
	add_child(_plug)
	for strand: Array in Plan.STRANDS:
		var middle: Vector2 = (strand[0] + strand[1]) / 2
		var long: float = strand[0].distance_to(strand[1]) / 9.0
		kitchen.add_child(Props.place("web_line", Transform3D(Basis.from_scale(Vector3(0.8, 0.6, long)), Vector3(middle.x, 0, middle.y)), false))


func _fence(outline: PackedVector2Array) -> Node3D:
	var made := Node3D.new()
	for piece: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(outline):
		var points := PackedVector3Array()
		for p in piece:
			points.append_array([Vector3(p.x, 0, p.y), Vector3(p.x, 40, p.y)])
		made.add_child(Props.body(Props.hull(points), Props.FENCE))
	return made


## A flat pool with a rounded rim, because water at this scale stands up at its edge.
func _water(room: Node3D, shore: PackedVector2Array) -> void:
	var curve := Curve2D.new()
	for i in shore.size() + 1:
		var a := shore[(i - 1 + shore.size()) % shore.size()]
		var b := shore[(i + 1) % shore.size()]
		curve.add_point(shore[i % shore.size()], (a - b) / 6.0, (b - a) / 6.0)
	var edge := curve.tessellate_even_length(5, 0.35)
	edge.remove_at(edge.size() - 1)
	var middle := Vector2.ZERO
	for p in edge:
		middle += p / edge.size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, 0.012, 0.0], [0.10, 0.09, 0.5], [0.26, 0.15, 1.0], [0.6, 0.17, 1.0]]
	var n := edge.size()
	for ring: Array in rings:
		for i in n:
			var along := (edge[(i + 1) % n] - edge[(i - 1 + n) % n]).normalized()
			var inward := Vector2(-along.y, along.x)
			if inward.dot(middle - edge[i]) < 0.0:
				inward = -inward
			var p: Vector2 = edge[i] + inward * ring[0]
			tool.set_color(Color(ring[2], 0, 0))
			tool.set_smooth_group(0)
			tool.add_vertex(Vector3(p.x, ring[1], p.y))
	tool.set_color(Color(1, 0, 0))
	tool.add_vertex(Vector3(middle.x, 0.17, middle.y))
	for r in rings.size() - 1:
		for i in n:
			var a := r * n + i
			var b := r * n + (i + 1) % n
			for k: int in [a, b, a + n, b, b + n, a + n]:
				tool.add_index(k)
	for i in n:
		for k: int in [(rings.size() - 1) * n + i, (rings.size() - 1) * n + (i + 1) % n, rings.size() * n]:
			tool.add_index(k)
	tool.generate_normals()
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/water.gdshader")
	var node := MeshInstance3D.new()
	node.name = "Puddle"
	node.mesh = tool.commit()
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(node)


func _solid(room: Node3D, size: Vector3, middle: Vector3, surface: String, collide := true) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = Surfaces.material(surface)
	var node := MeshInstance3D.new()
	node.mesh = box
	node.position = middle
	if collide:
		var form := BoxShape3D.new()
		form.size = size
		var made := Props.body(form, Props.BIG, Surfaces.slick(surface))
		made.set_meta("limit", WALL_CLIMB)
		node.add_child(made)
	room.add_child(node)
	return node


## One solid sheet with the true shape of the laid tiles or boards, and the bed they lie on.
func _tread(room: Node3D, prop: String, spots: Array[Transform3D], bed: float) -> void:
	var one := Props.faces(prop)
	var all := PackedVector3Array()
	for spot in spots:
		all.append_array(spot * one)
	var sheet := ConcavePolygonShape3D.new()
	sheet.backface_collision = true
	sheet.set_faces(all)
	room.add_child(Props.body(sheet, Props.CLUTTER))
	_bed(room, bed)


func _bed(room: Node3D, top: float) -> void:
	var r: Rect2 = (Plan.ROOMS[room.name].rect as Rect2).grow(Plan.WALL / 2)
	var form := BoxShape3D.new()
	form.size = Vector3(r.size.x, 4, r.size.y)
	var body := Props.body(form)
	body.position = Vector3(r.get_center().x, top - 2.0, r.get_center().y)
	room.add_child(body)


func _floor(id: String) -> void:
	var room: Node3D = rooms[id]
	var r: Rect2 = Plan.ROOMS[id].rect
	var middle := r.get_center()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var spots: Array[Transform3D] = []
	match Plan.ROOMS[id].floor:
		"tile":
			var tints := PackedColorArray()
			for i in int(r.size.x / 12):
				for j in int(r.size.y / 12):
					var turn := Basis(Vector3.UP, rng.randi_range(0, 3) * PI / 2) * Basis(Vector3.RIGHT, rng.randf_range(-0.004, 0.004))
					spots.append(Transform3D(turn, Vector3(r.position.x + 6 + i * 12, rng.randf_range(-0.05, 0.0), r.position.y + 6 + j * 12)))
					tints.append(Color.from_hsv(0.09, rng.randf_range(0.0, 0.07), rng.randf_range(0.84, 1.0)))
			room.add_child(Props.many("tile", spots, tints))
			_tread(room, "tile", spots, -0.42)
			_solid(room, Vector3(r.size.x, 0.4, r.size.y), Vector3(middle.x, -0.62, middle.y), "grout", false)
			_solid(room, Vector3(4, 0.4, 30), Vector3(62, -0.16, 15), "teak")
		"boards":
			var wide := roundi(r.size.x / 25.0) if r.size.x > 60 else 0
			if wide > 0:
				for i in wide:
					for j in 2:
						var turn := Basis(Vector3.UP, PI * ((i + j) % 2)).scaled(Vector3(r.size.x / wide / 25.0, 1, r.size.y / 100.0))
						spots.append(Transform3D(turn, Vector3(r.position.x + (i + 0.5) * r.size.x / wide, 0, r.position.y + (j + 0.5) * r.size.y / 2)))
			else:
				for j in 6:
					var turn := Basis(Vector3.UP, PI / 2 + PI * (j % 2)).scaled(Vector3(r.size.x / 50.0, 1, r.size.y / 6 / 25.0))
					spots.append(Transform3D(turn, Vector3(middle.x, 0, r.position.y + (j + 0.5) * r.size.y / 6)))
			room.add_child(Props.many("floor_panel", spots))
			_tread(room, "floor_panel", spots, -0.3)
			_solid(room, Vector3(r.size.x, 0.4, r.size.y), Vector3(middle.x, -0.5, middle.y), "void", false)
		"soil":
			_bed(room, 0.0)
	if id != "garden":
		_solid(room, Vector3(r.size.x + 4, 2, r.size.y + 4), Vector3(middle.x, Plan.HEIGHT + 1, middle.y), "plaster")


func _furnish(id: String) -> void:
	for row: Array in Plan.PROPS[id]:
		var extra: Dictionary = row[4] if row.size() > 4 else {}
		var tilt: Vector3 = extra.get("tilt", Vector3.ZERO) * PI / 180
		var turn := Basis(Vector3.UP, deg_to_rad(row[3])) * Basis.from_euler(tilt)
		var at := Transform3D(turn.scaled(Vector3.ONE * float(extra.get("s", 1.0))), Vector3(row[1], extra.get("y", 0.0), row[2]))
		(rooms[id] as Node3D).add_child(Props.place(row[0], at, extra.get("solid", true)), true)


func _wall(wall: Dictionary) -> void:
	var room: Node3D = rooms[wall.room]
	var holes: Array = wall.holes
	var from: float = wall.from
	for hole: Array in holes:
		_strip(room, wall, from, hole[0], 0.0, Plan.HEIGHT)
		_strip(room, wall, hole[0], hole[1], 0.0, hole[2])
		_strip(room, wall, hole[0], hole[1], hole[3], Plan.HEIGHT)
		if hole[3] > 20.0:
			_casing(room, wall, hole)
		from = hole[1]
	_strip(room, wall, from, wall.to, 0.0, Plan.HEIGHT)


func _at(wall: Dictionary, along: float, up: float, out: float) -> Vector3:
	return Vector3(along, up, wall.line + out) if wall.along == "x" else Vector3(wall.line + out, up, along)


func _bar(wall: Dictionary, long: float, tall: float, deep: float) -> Vector3:
	return Vector3(long, tall, deep) if wall.along == "x" else Vector3(deep, tall, long)


func _strip(room: Node3D, wall: Dictionary, a: float, b: float, low: float, high: float) -> void:
	if b - a < 0.01 or high - low < 0.01:
		return
	var foot := low if low > 0.0 else -3.0
	_solid(room, _bar(wall, b - a, high - foot, Plan.WALL), _at(wall, (a + b) / 2, (foot + high) / 2, 0), "plaster")
	if low > 0.0 or high < 5.0:
		return
	var bare: Array = wall.get("bare", [])
	var runs := [[a, b]] if bare.is_empty() else [[a, minf(b, bare[0])], [maxf(a, bare[1]), b]]
	for run: Array in runs:
		if run[1] - run[0] > 0.1:
			for side: float in [-1.0, 1.0]:
				_solid(room, _bar(wall, run[1] - run[0], 5.2, 1.1), _at(wall, (run[0] + run[1]) / 2, 2.6, side * (Plan.WALL / 2 + 0.55)), "skirting")


func _casing(room: Node3D, wall: Dictionary, hole: Array) -> void:
	var low: float = hole[2]
	var wide: float = hole[1] - hole[0]
	var tall: float = hole[3] - low
	for along: float in [hole[0] + 0.6, hole[1] - 0.6]:
		_solid(room, _bar(wall, 1.2, tall, 5.2), _at(wall, along, low + tall / 2, 0), "teak")
	_solid(room, _bar(wall, wide, 1.2, 5.2), _at(wall, hole[0] + wide / 2, hole[3] - 0.6, 0), "teak")
	if low <= 0.0:
		return
	_solid(room, _bar(wall, wide + 3, 1.4, 7.6), _at(wall, hole[0] + wide / 2, low + 0.3, 0), "teak")
	var bays := roundi(wide / 11.0)
	for i in range(1, bays):
		_solid(room, _bar(wall, 0.9, tall, 1.2), _at(wall, hole[0] + wide * i / bays, low + tall / 2, 0), "teak")
	_solid(room, _bar(wall, wide, 0.9, 1.2), _at(wall, hole[0] + wide / 2, low + tall * 0.68, 0), "teak")
	var pane := _solid(room, _bar(wall, wide, tall, 0.15), _at(wall, hole[0] + wide / 2, low + tall / 2, 0), "pane")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Small enough to be pushed about, and too big to walk through.
const LOOSE := ["morsel", "crystal_a", "crystal_b", "rice", "petal"]


func _scatter(row: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = row[6]
	var area: Rect2 = row[5]
	var tile: bool = row[0] == "grit" and row[1] == "kitchen"
	var foot := -Props.mesh(row[0]).get_aabb().position.y
	var spots: Array[Transform3D] = []
	for i: int in row[2]:
		var at := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
		var size := rng.randf_range(row[3], row[4])
		if row[1] == "garden" and row[0] != "rock_a" and _on_path(at):
			continue
		if tile and i % 5 != 0:
			var line := Vector3(roundf((at.x + 60) / 12) * 12 - 60, -0.42, at.z) if i % 2 else Vector3(at.x, -0.42, roundf((at.z + 42) / 12) * 12 - 42)
			at = line + Vector3(rng.randf_range(-0.28, 0.28), 0, rng.randf_range(-0.28, 0.28))
		else:
			at.y = size * foot * 0.8 if row[0] != "grass" and row[0] != "flower" else 0.0
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if row[0] in LOOSE:
			turn = Basis(Quaternion.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU))
			at.y = size * Props.mesh(row[0]).get_aabb().size.length() * 0.5
		spots.append(Transform3D(turn.scaled(Vector3.ONE * size), at))
	var tints := PackedColorArray({"grit": GRIT, "grass": GRASS}.get(row[0], []))
	var room: Node3D = rooms[row[1]]
	if row[0] in LOOSE:
		room.add_child(Litter.lay(row[0], spots, tints))
		return
	room.add_child(Props.many(row[0], spots, tints))
	if row[0] == "grass":
		_root(room, spots)
	elif row[0] != "grit":
		for spot in spots:
			var made := Props.body(Props.shape(row[0]), Props.CLUTTER)
			made.set_meta("prop", row[0])
			made.transform = spot
			room.add_child(made)


## Blades bend aside, but the foot of a tuft stands firm.
func _root(room: Node3D, spots: Array[Transform3D]) -> void:
	for spot in spots:
		var form := CylinderShape3D.new()
		form.radius = 0.3 * spot.basis.get_scale().x
		form.height = 0.8
		var made := Props.body(form, Props.FENCE)
		made.position = spot.origin + Vector3.UP * 0.4
		room.add_child(made)


func _on_path(at: Vector3) -> bool:
	return Plan.TRODDEN.any(func(p: Vector3) -> bool: return Vector2(at.x, at.z).distance_to(Vector2(p.x, p.y)) < p.z)


func _view(room: Node3D, size: Vector2, at: Vector3, yaw: float) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load(Surfaces.DIR + "garden_far.jpg")
	quad.material = m
	_views.append(m)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.rotation.y = deg_to_rad(yaw)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(node)


func _panorama(room: Node3D, middle: Vector3, radius: float, tall: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 65:
		var turn := TAU * i / 64.0
		var out := Vector3(sin(turn), 0, cos(turn)) * radius
		for low: float in [1.0, 0.0]:
			tool.set_uv(Vector2(i / 64.0 * 3.0, low))
			tool.add_vertex(out + Vector3.UP * tall * (0.5 - low))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = load(Surfaces.DIR + "garden_far.jpg")
	_views.append(m)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = m
	node.position = middle
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(node)


func _kitchen_details() -> void:
	var room: Node3D = rooms.kitchen
	_solid(room, Vector3(22.2, 1.7, 23.6), Vector3(-5, 33.85, -30.2), "oak")
	_solid(room, Vector3(17, 9, 15), Vector3(-5, 28.6, -30), "steel_dark")
	_solid(room, Vector3(22, 4.6, 0.8), Vector3(-5, 37, -41.2), "oak")
	_solid(room, Vector3(27, 2.7, 0.8), Vector3(45.5, 1.35, -7), "plastic_black")
	_solid(room, Vector3(1, 9, 12), Vector3(-66.2, 2, 14), "void")
	_solid(room, Vector3(3, 2.8, 24), Vector3(45, 1.4, -20.5), "plastic_black")
	for side: float in [1.0, -1.0]:
		var line := 44.0 if side > 0.0 else -92.0
		_solid(rooms.hall, Vector3(24, 0.4, 4), Vector3(84, -0.19, line), "teak")
		_solid(rooms.hall, Vector3(26, 84, 40), Vector3(84, 41, line + side * 23.0), "void")
		var cloth := Props.place("curtain", Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3(1.08, 0.74, 0.5)), Vector3(84, 12.6, line + side * 0.6)))
		(rooms.hall as Node3D).add_child(cloth)
	_view(room, Vector2(190, 95), Vector3(-23, 58, -96), 0)


func _living_details() -> void:
	var room: Node3D = rooms.living
	_glass_panel(room, Vector3(208.6, 0, -70.0))
	_pane = _glass_panel(room, Vector3(207.4, 0, -54.0))


func _glass_panel(room: Node3D, foot: Vector3) -> Node3D:
	var panel := Node3D.new()
	panel.position = foot
	room.add_child(panel)
	for z: float in [-7.4, 7.4]:
		_solid(panel, Vector3(1.1, 84, 1.2), Vector3(0, 42, z), "teak")
	for y: float in [0.8, 26.0, 84.0]:
		_solid(panel, Vector3(1.1, 1.6, 16), Vector3(0, y, 0), "teak")
	var glass := _solid(panel, Vector3(0.15, 83, 14), Vector3(0, 42, 0), "pane")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return panel


func _garden_details() -> void:
	var room: Node3D = rooms.garden
	var r: Rect2 = Plan.ROOMS.garden.rect
	_solid(room, Vector3(r.size.x + 30, 0.4, r.size.y + 30), Vector3(r.get_center().x + 6, -0.2, r.get_center().y), "soil", false)
	_solid(room, Vector3(104, 24, 4), Vector3(262, 10, -98), "concrete")
	_solid(room, Vector3(104, 13, 4), Vector3(262, 4.5, -2), "concrete")
	_solid(room, Vector3(4, 13, 100), Vector3(316, 4.5, -50), "concrete")
	_solid(room, Vector3(30, 1.4, 12), Vector3(232, 25.6, -14), "oak")
	_panorama(room, Vector3(255, 34, -50), 150.0, 130.0)


func _light() -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_pancake_size = 0.0
	sun.light_angular_distance = 0.6
	sun.light_specular = 0.4
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	add_child(sun)
	_lamp("living", Vector3(197, 50, -14), "ffb469", 30.0, 95.0, true)
	_lamp("living", Vector3(172, 40, -48), "ffb877", 14.0, 120.0, true)
	_lamp("hall", Vector3(68, 16.5, -30), "ffc27a", 7.0, 42.0, true)
	_lamp("hall", Vector3(83, 90, -20), "ffc890", 6.0, 120.0, false)
	_lamp("kitchen", Vector3(4, 92, 6), "ffcf98", 10.0, 130.0, true)
	var sink := OmniLight3D.new()
	sink.position = Vector3(-5, 15, -27)
	sink.light_color = Color("ffd9a8")
	sink.light_energy = 1.6
	sink.light_specular = 0.1
	sink.omni_range = 34.0
	(rooms.kitchen as Node3D).add_child(sink)
	for id: String in ["kitchen", "hall", "living"]:
		var r: Rect2 = Plan.ROOMS[id].rect
		var probe := ReflectionProbe.new()
		probe.size = Vector3(r.size.x + 2, Plan.HEIGHT + 2, r.size.y + 2)
		probe.position = Vector3(r.get_center().x, Plan.HEIGHT / 2, r.get_center().y)
		probe.origin_offset = Vector3(0, 10 - Plan.HEIGHT / 2, 0)
		probe.box_projection = true
		probe.interior = true
		probe.enable_shadows = true
		probe.cull_mask = 1
		probe.max_distance = 260.0
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		(rooms[id] as Node3D).add_child(probe)
	air.background_mode = Environment.BG_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	air.tonemap_mode = Environment.TONE_MAPPER_ACES
	air.tonemap_exposure = 0.72 if OS.has_feature("web") else 0.92
	air.tonemap_white = 7.0
	air.ssao_enabled = true
	air.ssao_radius = 1.6
	air.ssao_intensity = 2.6
	air.ssao_power = 1.6
	air.ssr_enabled = true
	air.ssr_max_steps = 40
	air.ssr_fade_in = 0.2
	air.ssr_fade_out = 1.2
	air.glow_enabled = not OS.has_feature("web")
	air.glow_intensity = 0.35
	air.glow_bloom = 0.0
	air.glow_hdr_threshold = 1.1
	air.volumetric_fog_enabled = true
	air.volumetric_fog_albedo = Color("fff0d8")
	air.volumetric_fog_anisotropy = 0.55
	air.volumetric_fog_length = 110.0
	air.volumetric_fog_ambient_inject = 0.1
	air.adjustment_enabled = true
	air.adjustment_saturation = 1.04
	air.adjustment_contrast = 1.0
	var holder := WorldEnvironment.new()
	holder.environment = air
	add_child(holder)


func _lamp(room: String, at: Vector3, colour: String, power: float, reach: float, shadow: bool) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(colour)
	lamp.omni_range = reach
	lamp.omni_attenuation = 1.1
	lamp.shadow_enabled = shadow
	lamp.light_size = 1.0
	lamp.set_meta("power", power)
	_lamps.append(lamp)
	(rooms[room] as Node3D).add_child(lamp)
