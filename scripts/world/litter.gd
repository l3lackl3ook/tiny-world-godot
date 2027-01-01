class_name Litter
extends Node3D
## Grains, crumbs and crystals that lie loose on the floor. Each has weight and friction, and sleeps until something pushes it.

## Weight of a unit cube, by kind.
const HEAVY := 5.0
const LIGHT := {"petal": 0.12}
const CORNERS := 30

var _multi: MultiMesh
var _bodies: Array[RigidBody3D] = []
var _sizes := PackedFloat32Array()
var _awake := {}


static func lay(prop: String, spots: Array[Transform3D], tints := PackedColorArray()) -> Litter:
	var made := Litter.new()
	made.name = "Loose_" + prop
	var drawn := Props.many(prop, spots, tints)
	made._multi = drawn.multimesh
	made.add_child(drawn)
	var corners := _corners(prop)
	var box := Props.mesh(prop).get_aabb().size
	var feel := PhysicsMaterial.new()
	feel.friction = 0.9
	for i in spots.size():
		made._add(spots[i], corners, box.x * box.y * box.z * 0.55 * LIGHT.get(prop, HEAVY), feel)
	return made


## The outermost points of a shape in many directions: enough for a stone to roll like itself.
static func _corners(prop: String) -> PackedVector3Array:
	var points := Props.faces(prop)
	var kept := PackedVector3Array()
	for i in CORNERS:
		var y := 1.0 - (2.0 * i + 1.0) / CORNERS
		var way := Vector3(sqrt(1.0 - y * y) * cos(i * 2.39996), y, sqrt(1.0 - y * y) * sin(i * 2.39996))
		var best := points[0]
		for p in points:
			if p.dot(way) > best.dot(way):
				best = p
		if not kept.has(best):
			kept.append(best)
	return kept


func _add(at: Transform3D, corners: PackedVector3Array, weight: float, feel: PhysicsMaterial) -> void:
	var size := at.basis.get_scale().x
	var body := RigidBody3D.new()
	body.transform = at.orthonormalized()
	body.collision_layer = Props.LOOSE
	body.collision_mask = Props.BIG | Props.CLUTTER | Props.LOOSE | Props.ANT
	body.mass = maxf(0.02, weight * size ** 3)
	body.physics_material_override = feel
	body.linear_damp = 0.8
	body.angular_damp = 2.0
	var holder := CollisionShape3D.new()
	holder.shape = Props.hull(corners, size)
	body.add_child(holder)
	var i := _bodies.size()
	body.sleeping_state_changed.connect(func() -> void:
		if body.sleeping:
			_awake.erase(i)
		else:
			_awake[i] = true)
	add_child(body)
	_bodies.append(body)
	_sizes.append(size)
	_awake[i] = true


func _physics_process(_delta: float) -> void:
	for i: int in _awake:
		_multi.set_instance_transform(i, _bodies[i].transform.scaled_local(Vector3.ONE * _sizes[i]))
