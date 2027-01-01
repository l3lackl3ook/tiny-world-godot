class_name Ground
extends Node3D
## Measures the finished house with physics probes. Paths, the minimap and the tests all read this one grid.

const AREA := Rect2i(-62, -98, 378, 144)
const FREE := 0
const UNDER := 1
const SOLID := 2
const WATER := 3

## Things lower than this lie on open floor: ants walk over them.
const LOW := 0.85

var cells := PackedByteArray()

var _paths := AStarGrid2D.new()
var _taken := {}


func measure() -> void:
	cells.resize(AREA.size.x * AREA.size.y)
	cells.fill(SOLID)
	var space := get_world_3d().direct_space_state
	var low := _probe(Vector3(1.0, 0.7, 1.0))
	var high := _probe(Vector3(1.0, 38.0, 1.0))
	_paths.region = AREA
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_paths.update()
	for z in range(AREA.position.y, AREA.end.y):
		for x in range(AREA.position.x, AREA.end.x):
			var at := Vector3(x + 0.5, 0, z + 0.5)
			var kind := SOLID
			if Plan.room_at(at) != "":
				low.transform.origin = at + Vector3.UP * (LOW + 0.4)
				if space.intersect_shape(low, 1).is_empty():
					high.transform.origin = at + Vector3.UP * 21.0
					kind = FREE if space.intersect_shape(high, 1).is_empty() else UNDER
			if kind == SOLID and Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), PackedVector2Array(Plan.PUDDLE)):
				kind = WATER
			_set_cell(x, z, kind)
	_fill_hollows()
	for strand: Array in Plan.STRANDS:
		mark(Rect2i(floori(strand[0].x), roundi(strand[0].y), 1, roundi(strand[1].y - strand[0].y)), SOLID)


## Cells no ant can ever reach, such as the inside of a flower pot, count as solid.
func _fill_hollows() -> void:
	var wide := AREA.size.x
	var open := PackedByteArray()
	open.resize(cells.size())
	for i in cells.size():
		open[i] = int(cells[i] < SOLID)
	for id: String in Plan.WAYS:
		var free: Rect2i = Plan.WAYS[id].free
		for z in range(free.position.y, free.end.y):
			for x in range(free.position.x, free.end.x):
				open[(z - AREA.position.y) * wide + x - AREA.position.x] = 1
	var start: Array = Story.MISSIONS[0].start
	var edge := PackedInt32Array([(int(start[1]) - AREA.position.y) * wide + int(start[0]) - AREA.position.x])
	open[edge[0]] = 2
	while not edge.is_empty():
		var next := PackedInt32Array()
		for i in edge:
			for j: int in [i - 1, i + 1, i - wide, i + wide]:
				if open[j] == 1:
					open[j] = 2
					next.append(j)
		edge = next
	for i in cells.size():
		if cells[i] < SOLID and open[i] != 2:
			_set_cell(i % wide + AREA.position.x, i / wide + AREA.position.y, SOLID)


func _probe(size: Vector3) -> PhysicsShapeQueryParameters3D:
	var box := BoxShape3D.new()
	box.size = size
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = box
	ask.collision_mask = Props.BIG | Props.CLUTTER | Props.FENCE
	return ask


func _set_cell(x: int, z: int, kind: int) -> void:
	cells[(z - AREA.position.y) * AREA.size.x + x - AREA.position.x] = kind
	_paths.set_point_solid(Vector2i(x, z), kind >= SOLID)


## Opens or closes a rectangle after the house changes, such as when the bridge is laid.
func mark(area: Rect2i, kind: int) -> void:
	for z in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			_set_cell(x, z, kind)


## Somebody stands here: paths lead around them until they leave with a radius of 0.
func occupy(who: Object, at: Vector3, radius: float) -> void:
	for c: Vector2i in _taken.get(who, []):
		_paths.set_point_solid(c, kind_at(Vector3(c.x, 0, c.y)) >= SOLID)
	var held: Array[Vector2i] = []
	for z in range(floori(at.z - radius), ceili(at.z + radius)):
		for x in range(floori(at.x - radius), ceili(at.x + radius)):
			if Vector2(x + 0.5 - at.x, z + 0.5 - at.z).length() < radius and kind_at(Vector3(x, 0, z)) < SOLID:
				held.append(Vector2i(x, z))
				_paths.set_point_solid(held[-1], true)
	_taken[who] = held


func kind_at(at: Vector3) -> int:
	var c := Vector2i(floori(at.x), floori(at.z))
	if not AREA.has_point(c):
		return SOLID
	return cells[(c.y - AREA.position.y) * AREA.size.x + c.x - AREA.position.x]


func nearest(at: Vector3) -> Vector3:
	var middle := Vector2i(floori(at.x), floori(at.z))
	var best := at
	var gap := INF
	for z in range(-7, 8):
		for x in range(-7, 8):
			var spot := Vector3(middle.x + x + 0.5, 0, middle.y + z + 0.5)
			var far := spot.distance_to(Vector3(at.x, 0, at.z))
			if far < gap and kind_at(spot) < SOLID:
				gap = far
				best = spot
	return best


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := nearest(from)
	var b := nearest(to)
	var found := PackedVector3Array()
	for c: Vector2i in _paths.get_id_path(Vector2i(floori(a.x), floori(a.z)), Vector2i(floori(b.x), floori(b.z)), true):
		found.append(Vector3(c.x + 0.5, 0, c.y + 0.5))
	if not found.is_empty() and kind_at(to) < SOLID:
		found[-1] = Vector3(to.x, 0, to.z)
	return found
