class_name Props

const DIR := "res://assets/models/props/"

## Physics layers. The camera heeds only BIG things. Ants climb BIG and CLUTTER; a FENCE stops them and cannot be climbed.
const BIG := 1
const CLUTTER := 2
const FENCE := 4
const ANT := 8
const LOOSE := 16

## Surfaces too thin to carry an ant, and bundles of straws that act as one closed obstacle.
const AIRY := ["web", "dew", "dust", "fringe"]
const BUNDLES := {"broom": "straw"}

static var meshes := {}
static var shapes := {}
static var slicks := {}


static func mesh(name: String) -> ArrayMesh:
	if not meshes.has(name):
		var scene: Node = (load(DIR + name + ".glb") as PackedScene).instantiate()
		var found := scene.find_children("*", "MeshInstance3D", true, false)
		var made: ArrayMesh = (found[0] as MeshInstance3D).mesh
		scene.free()
		for i in made.get_surface_count():
			made.surface_set_material(i, Surfaces.material(made.surface_get_material(i).resource_name))
		meshes[name] = made
	return meshes[name]


static func faces(name: String, only := "") -> PackedVector3Array:
	var made := mesh(name)
	var found := PackedVector3Array()
	var parts := []
	for i in made.get_surface_count():
		var surface: String = made.surface_get_material(i).resource_name
		if surface in AIRY or (surface != only if only else BUNDLES.get(name, "") == surface):
			continue
		var arrays := made.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for k: int in arrays[Mesh.ARRAY_INDEX]:
			found.append(points[k])
		parts.append([found.size() / 3, Surfaces.slick(surface)])
	if only.is_empty():
		slicks[name] = parts
	return found


## The real surface of a prop, so that feet stand on what the eye sees.
static func shape(name: String) -> Shape3D:
	if not shapes.has(name):
		var made := ConcavePolygonShape3D.new()
		made.backface_collision = true
		made.set_faces(faces(name))
		shapes[name] = made
	return shapes[name]


static func hull(points: PackedVector3Array, size := 1.0) -> ConvexPolygonShape3D:
	var made := ConvexPolygonShape3D.new()
	made.points = points if size == 1.0 else points * Transform3D.IDENTITY.scaled(Vector3.ONE * size)
	return made


static func place(name: String, at := Transform3D.IDENTITY, solid := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = mesh(name)
	node.transform = at
	if solid:
		var box := node.mesh.get_aabb().size * at.basis.get_scale()
		var made := body(shape(name), BIG if maxf(box.x, box.z) > 6.0 and box.y > 2.0 else CLUTTER)
		made.set_meta("prop", name)
		node.add_child(made)
		if BUNDLES.has(name):
			node.add_child(body(hull(faces(name, BUNDLES[name])), FENCE))
	return node


## Takes the body out of a thing that is being carried away.
static func loosen(node: Node) -> void:
	for made in node.find_children("*", "StaticBody3D", true, false):
		made.free()


static func body(collider: Shape3D, layer := BIG, slick := 0.0) -> StaticBody3D:
	var made := StaticBody3D.new()
	made.collision_layer = layer
	made.collision_mask = 0
	made.set_meta("slick", slick)
	var holder := CollisionShape3D.new()
	holder.shape = collider
	made.add_child(holder)
	return made


## How little hold a foot finds where a ray hit: 0 grips like sugar, 1 slides like glass.
static func slick(hit: Dictionary) -> float:
	var on: Object = hit.collider
	if on.has_meta("prop"):
		for part: Array in slicks[on.get_meta("prop")]:
			if hit.face_index < part[0]:
				return part[1]
	return on.get_meta("slick", 0.0)


static func many(name: String, spots: Array[Transform3D], tints := PackedColorArray()) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = not tints.is_empty()
	multi.mesh = mesh(name)
	multi.instance_count = spots.size()
	for i in spots.size():
		multi.set_instance_transform(i, spots[i])
		if multi.use_colors:
			multi.set_instance_color(i, tints[i % tints.size()])
	var node := MultiMeshInstance3D.new()
	node.name = "Many_" + name
	node.multimesh = multi
	return node
