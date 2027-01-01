class_name Minimap
extends Control
## Draws the house from the grid the ant walks on: a round piece around the ant, or the whole plan for the journal.

const WIDE := 236.0
const REACH := 66.0

static var plan: ImageTexture
static var _image: Image
static var _seen := {}

var whole := false
var ground: Ground
var tik: Tik
var view: AntCamera
var marks: Callable

var _paint := ColorRect.new()
var _look := ShaderMaterial.new()
var _over := Control.new()
var _room := Paper.text("", 25, Paper.CREAM, true)
var _clock := 0.0


static func forget() -> void:
	_seen.clear()


static func reveal_all(from: Ground) -> void:
	for id: String in Plan.ROOMS:
		_seen[id] = true
	draw_plan(from)


static func see(from: Ground, id: String) -> void:
	if id != "" and not _seen.has(id):
		_seen[id] = true
		draw_plan(from)


static func draw_plan(from: Ground) -> void:
	var wide := Ground.AREA.size.x
	var tall := Ground.AREA.size.y
	var data := PackedByteArray()
	data.resize(wide * tall * 4)
	for z in tall:
		for x in wide:
			var kind := from.cells[z * wide + x]
			var id := Plan.room_at(Vector3(x + Ground.AREA.position.x + 0.5, 0, z + Ground.AREA.position.y + 0.5))
			var i := (z * wide + x) * 4
			data[i] = 255 if kind == Ground.SOLID else 0
			data[i + 1] = 255 if kind == Ground.UNDER else 0
			data[i + 2] = 255 if kind == Ground.WATER else 0
			data[i + 3] = 0 if id == "" else 255 if _seen.has(id) else 90
	_image = Image.create_from_data(wide, tall, false, Image.FORMAT_RGBA8, data)
	if plan == null:
		plan = ImageTexture.create_from_image(_image)
	else:
		plan.update(_image)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = preload("res://shaders/minimap.gdshader")
	_paint.material = _look
	for part: Control in [_paint, _over]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_over.draw.connect(_draw_marks)
	if whole:
		_look.set_shader_parameter("disc", 0.0)
		return
	custom_minimum_size = Vector2.ONE * WIDE
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -WIDE - 44.0
	offset_right = -44.0
	offset_top = 44.0
	offset_bottom = 44.0 + WIDE
	_room.add_theme_constant_override("outline_size", 10)
	_room.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02, 0.75))
	_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_room.offset_top = 4
	_room.offset_bottom = 40
	add_child(_room)


func follow(from: Ground, ant: Tik, camera: AntCamera, spots: Callable) -> void:
	ground = from
	tik = ant
	view = camera
	marks = spots
	if plan == null or plan.get_width() == 0:
		draw_plan(from)
	_look.set_shader_parameter("plan", plan)


func _process(delta: float) -> void:
	if ground == null or not is_visible_in_tree():
		return
	_clock += delta
	var here := Plan.room_at(tik.global_position)
	see(ground, here)
	_room.text = Plan.ROOMS[here].name if here != "" else _room.text
	var area := Vector2(Ground.AREA.size)
	var mid := _centre()
	_look.set_shader_parameter("centre", (mid - Vector2(Ground.AREA.position)) / area)
	_look.set_shader_parameter("span", Vector2(size.x, size.y) / _scale() / area)
	_over.queue_redraw()


func _centre() -> Vector2:
	if whole:
		return Vector2(Ground.AREA.get_center())
	return Vector2(tik.global_position.x, tik.global_position.z)


func _scale() -> float:
	return size.x / (float(Ground.AREA.size.x) if whole else REACH)


func _spot(at: Vector3) -> Vector2:
	return size / 2 + (Vector2(at.x, at.z) - _centre()) * _scale()


func _draw_marks() -> void:
	if ground == null:
		return
	var rim := size.x / 2
	if not whole:
		_over.draw_arc(size / 2, rim - 1.5, 0, TAU, 96, Paper.INK, 7.0, true)
		_over.draw_arc(size / 2, rim - 2.5, 0, TAU, 96, Color(Paper.CREAM, 0.85), 2.5, true)
	var beat := 0.5 + 0.5 * sin(_clock * 4.0)
	for mark: Array in marks.call():
		var p := _spot(mark[0])
		var out := (p - size / 2).length() > rim - 13.0 and not whole
		if out and mark[1] != "goal":
			continue
		if out:
			p = size / 2 + (p - size / 2).normalized() * (rim - 13.0)
		match mark[1]:
			"goal":
				_over.draw_circle(p, 7.0 + 5.0 * beat, Color(Paper.MUSTARD, 0.35), true, -1, true)
				_over.draw_circle(p, 7.5, Paper.INK, true, -1, true)
				_over.draw_circle(p, 5.5, Paper.MUSTARD, true, -1, true)
			"friend":
				_over.draw_circle(p, 5.5, Paper.INK, true, -1, true)
				_over.draw_circle(p, 4.0, Color("7fd0c6"), true, -1, true)
			"danger":
				_over.draw_circle(p, 6.5, Paper.INK, true, -1, true)
				_over.draw_circle(p, 5.0, Color("ef6a4d"), true, -1, true)
	var me := _spot(tik.global_position)
	var look := Vector2(view.forward().x, view.forward().z)
	var cone := PackedVector2Array([me])
	for i in 9:
		cone.append(me + look.rotated(lerpf(-0.5, 0.5, i / 8.0)) * 44.0)
	_over.draw_colored_polygon(cone, Color(Paper.CREAM, 0.20))
	var way := Vector2(sin(tik.rotation.y), cos(tik.rotation.y))
	var side := way.orthogonal()
	_over.draw_colored_polygon([me + way * 14, me - way * 9 + side * 9.5, me - way * 4, me - way * 9 - side * 9.5], Paper.INK)
	_over.draw_colored_polygon([me + way * 10.5, me - way * 6.5 + side * 6.5, me - way * 2.5, me - way * 6.5 - side * 6.5], Color("ff8a5c"))
	if whole:
		for id: String in Plan.ROOMS:
			var r: Rect2 = Plan.ROOMS[id].rect
			var words: String = Plan.ROOMS[id].name if _seen.has(id) else "?"
			var type := Paper.font(true)
			var long := type.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			_over.draw_string_outline(type, _spot(Vector3(r.get_center().x, 0, r.end.y + 1)) + Vector2(-long / 2, 24), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Paper.INK)
			_over.draw_string(type, _spot(Vector3(r.get_center().x, 0, r.end.y + 1)) + Vector2(-long / 2, 24), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Paper.CREAM)
