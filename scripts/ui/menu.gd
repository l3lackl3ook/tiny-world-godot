class_name Menu
extends CanvasLayer
## Title, pause, settings and journal. One page shows at a time and the game underneath waits.

signal chosen(what: String)

const WIDE := 460.0

var page := ""
var map: Minimap

var _pages := {}
var _shade := ColorRect.new()
var _back := ""
var _play_on: Button
var _fresh: Button
var _faces := {}
var _who := ""
var _face: TextureRect
var _name: Label
var _species: Label
var _fact: Label
var _count: Label


func _ready() -> void:
	layer = 10
	process_mode = PROCESS_MODE_ALWAYS
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.color = Color(0.07, 0.04, 0.02, 0.55)
	_shade.visible = false
	add_child(_shade)
	_pages = {"title": _title(), "pause": _pause(), "settings": _settings(), "journal": _journal()}
	for id: String in _pages:
		(_pages[id] as Control).visible = false
		add_child(_pages[id])


func open(id: String) -> void:
	if page == id:
		return
	if page != "":
		Paper.reveal(_pages[page], false, Vector2.ZERO, 0.14)
	page = id
	Paper.reveal(_shade, id != "" and id != "title", Vector2.ZERO)
	if id == "":
		return
	if id == "title":
		_play_on.visible = Settings.mission > 0 or Settings.finished
		_play_on.text = "เดินเล่นในสวน" if Settings.finished else "เล่นต่อ  ภารกิจที่ %d" % (Settings.mission + 1)
	elif id == "journal":
		_fill_journal()
	var shown: Control = _pages[id]
	Paper.reveal(shown, true, Vector2(-18, 0) if id != "journal" else Vector2(0, 18))
	var first := shown.find_child("First", true, false) as Control
	if id == "title" and _play_on.visible:
		first = _play_on
	if first:
		first.grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if page == "":
		return
	if event.is_action_pressed("pause") or (page == "journal" and event.is_action_pressed("journal")):
		get_viewport().set_input_as_handled()
		if page == "pause":
			chosen.emit("resume")
		elif page != "title":
			go_back()


func go_back() -> void:
	if _back == "":
		chosen.emit("resume")
	else:
		open(_back)


## Opens a page that returns to where it was called from.
func visit(id: String) -> void:
	_back = page
	open(id)


func _column(parent: Control, gap := 12) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	parent.add_child(made)
	return made


func _choice(rows: Control, words: String, what: Callable, first := false) -> Button:
	var made := Paper.button(words)
	made.custom_minimum_size.x = WIDE
	made.pressed.connect(what)
	if first:
		made.name = "First"
	rows.add_child(made)
	return made


func _title() -> Control:
	var full := Control.new()
	full.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.colors = [Color(0.08, 0.045, 0.02, 0.86), Color(0.08, 0.045, 0.02, 0.0)]
	var side := TextureRect.new()
	side.texture = fall
	side.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	side.offset_right = 1050
	full.add_child(side)
	var rows := _column(full, 12)
	rows.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	rows.offset_left = 120
	rows.grow_vertical = Control.GROW_DIRECTION_BOTH
	var name := Paper.text("ครัวใต้ถุน", 138, Paper.CREAM, true)
	name.add_theme_constant_override("line_spacing", 0)
	rows.add_child(name)
	rows.add_child(Paper.text("เรื่องของมดแดงตัวเล็กในบ้านหลังใหญ่", 36, Paper.MUSTARD))
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	rows.add_child(gap)
	_play_on = _choice(rows, "เล่นต่อ", func() -> void: chosen.emit("continue"))
	_fresh = _choice(rows, "เริ่มเรื่องใหม่", func() -> void: chosen.emit("new"), true)
	_choice(rows, "สมุดบันทึก", visit.bind("journal"))
	_choice(rows, "ตั้งค่า", visit.bind("settings"))
	_choice(rows, "ออกจากเกม", func() -> void: chosen.emit("quit"))
	return full


func _middle(wide: float) -> Array:
	var board := Paper.panel(Paper.box(Color(0.12, 0.075, 0.045, 0.94), 24, Vector2(46, 34)))
	board.set_anchors_preset(Control.PRESET_CENTER)
	board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	board.grow_vertical = Control.GROW_DIRECTION_BOTH
	board.custom_minimum_size.x = wide
	return [board, _column(board, 14)]


func _pause() -> Control:
	var made := _middle(560)
	made[1].add_child(Paper.text("พักก่อน", 54, Paper.CREAM, true))
	_choice(made[1], "เล่นต่อ", func() -> void: chosen.emit("resume"), true)
	_choice(made[1], "สมุดบันทึกและแผนที่", visit.bind("journal"))
	_choice(made[1], "ตั้งค่า", visit.bind("settings"))
	_choice(made[1], "กลับหน้าแรก", func() -> void: chosen.emit("title"))
	return made[0]


func _settings() -> Control:
	var made := _middle(860)
	made[1].add_child(Paper.text("ตั้งค่า", 54, Paper.CREAM, true))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 18)
	made[1].add_child(grid)
	_slider(grid, "ระดับเสียง", 0.0, 1.0, func() -> float: return Settings.volume, func(v: float) -> void: Settings.volume = v, true)
	_slider(grid, "ความไวเมาส์", 0.2, 2.5, func() -> float: return Settings.sensitivity, func(v: float) -> void: Settings.sensitivity = v)
	grid.add_child(Paper.text("ลดการเคลื่อนไหว", 30))
	var toggle := Paper.button("", 26)
	toggle.toggle_mode = true
	toggle.custom_minimum_size.x = 150
	toggle.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var show := func() -> void:
		toggle.set_pressed_no_signal(Settings.reduced_motion)
		toggle.text = "เปิด" if Settings.reduced_motion else "ปิด"
	toggle.toggled.connect(func(on: bool) -> void:
		Settings.reduced_motion = on
		Settings.save()
		Settings.apply())
	Settings.changed.connect(show)
	show.call()
	grid.add_child(toggle)
	grid.add_child(Paper.text("", 24))
	var note := Paper.wrapped("ลดกล้องสั่นและการเลื่อนของหน้าจอ", 23, 760, Color(Paper.CREAM, 0.7))
	made[1].add_child(note)
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 10)
	line.add_theme_constant_override("v_separation", 10)
	line.custom_minimum_size.x = 760
	made[1].add_child(line)
	for part: Array in [["W A S D", "เดิน"], ["เมาส์", "หันกล้อง"], ["Shift", "วิ่ง"], ["Space", "กระโดด"], ["E", "คุย เก็บ ดัน"], ["J", "สมุดบันทึก"], ["Esc", "พัก"]]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 10)
		pair.add_child(Paper.key(part[0], 21))
		pair.add_child(Paper.text(part[1] + "  ", 24))
		line.add_child(pair)
	_choice(made[1], "กลับ", go_back)
	return made[0]


func _slider(grid: Control, words: String, low: float, high: float, read: Callable, write: Callable, first := false) -> void:
	grid.add_child(Paper.text(words, 30))
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(380, 44)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rail := Paper.box(Color(Paper.CREAM, 0.22), 6, Vector2(0, 5))
	slider.add_theme_stylebox_override("slider", rail)
	slider.add_theme_stylebox_override("grabber_area", Paper.box(Paper.MUSTARD, 6, Vector2(0, 5)))
	slider.add_theme_stylebox_override("grabber_area_highlight", Paper.box(Paper.MUSTARD, 6, Vector2(0, 5)))
	slider.add_theme_stylebox_override("focus", Paper.box(Color.TRANSPARENT, 10, Vector2(8, 4), Color(Paper.MUSTARD, 0.7)))
	var knob := _knob()
	for icon: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(icon, knob)
	if first:
		slider.name = "First"
	var value := Paper.text("", 28, Paper.MUSTARD, true)
	value.custom_minimum_size.x = 90
	var show := func() -> void:
		slider.set_value_no_signal(read.call())
		value.text = "%d%%" % roundi(read.call() * 100.0)
	slider.value_changed.connect(func(v: float) -> void:
		write.call(v)
		Settings.apply())
	slider.drag_ended.connect(func(_moved: bool) -> void:
		Settings.save()
		Sound.play("press"))
	slider.focus_exited.connect(Settings.save)
	Settings.changed.connect(show)
	show.call()
	grid.add_child(slider)
	grid.add_child(value)


static func _knob() -> ImageTexture:
	var image := Image.create_empty(34, 34, false, Image.FORMAT_RGBA8)
	for y in 34:
		for x in 34:
			var r := Vector2(x - 16.5, y - 16.5).length()
			var tone := Paper.CREAM if r < 11.5 else Paper.INK
			image.set_pixel(x, y, Color(tone, clampf(15.5 - r, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


func _journal() -> Control:
	var made := _middle(1560)
	var top := HBoxContainer.new()
	made[1].add_child(top)
	top.add_child(Paper.text("สมุดบันทึกของติ๊ก", 48, Paper.CREAM, true))
	_count = Paper.text("", 28, Paper.MUSTARD, true)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_count)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 34)
	made[1].add_child(halves)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	halves.add_child(grid)
	for who: String in Cast.JOURNAL:
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(108, 108)
		tile.expand_icon = true
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			tile.add_theme_stylebox_override(state, Paper.box(Paper.MUSTARD if state in ["hover", "focus", "pressed"] else Color(Paper.CREAM, 0.85), 14, Vector2(6, 6)))
		tile.add_theme_font_override("font", Paper.font(true))
		tile.add_theme_font_size_override("font_size", 54)
		tile.add_theme_color_override("font_color", Color(Paper.INK, 0.4))
		tile.add_theme_color_override("font_hover_color", Color(Paper.INK, 0.5))
		tile.add_theme_color_override("font_focus_color", Color(Paper.INK, 0.5))
		tile.focus_entered.connect(_read.bind(who))
		tile.mouse_entered.connect(tile.grab_focus)
		tile.pressed.connect(_read.bind(who))
		if who == "tik":
			tile.name = "First"
		grid.add_child(tile)
		_faces[who] = tile
	var leaf := HBoxContainer.new()
	leaf.add_theme_constant_override("separation", 26)
	halves.add_child(leaf)
	var frame := Paper.panel(Paper.box(Paper.CREAM, 18, Vector2(8, 8)))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	leaf.add_child(frame)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.custom_minimum_size = Vector2(250, 250)
	frame.add_child(_face)
	var words := _column(leaf, 4)
	words.custom_minimum_size = Vector2(500, 330)
	_name = Paper.text("", 46, Paper.CREAM, true)
	_species = Paper.wrapped("", 25, 500, Paper.MUSTARD)
	_fact = Paper.wrapped("", 28, 500)
	for row: Label in [_name, _species, _fact]:
		words.add_child(row)
	map = Minimap.new()
	map.whole = true
	map.custom_minimum_size = Vector2(1100, 1100.0 * Ground.AREA.size.y / Ground.AREA.size.x)
	map.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	made[1].add_child(map)
	var close := HBoxContainer.new()
	made[1].add_child(close)
	_choice(close, "กลับ", go_back).custom_minimum_size.x = 220
	return made[0]


func _fill_journal() -> void:
	var found := 0
	for who: String in Cast.JOURNAL:
		var tile: Button = _faces[who]
		var known := Settings.met.has(who)
		found += int(known)
		tile.icon = load("res://assets/portraits/%s.jpg" % who) if known else null
		tile.text = "" if known else "?"
	_count.text = "พบแล้ว %d จาก %d" % [found, Cast.JOURNAL.size()]
	map.visible = map.ground != null
	_read("tik")


func _read(who: String) -> void:
	var known := Settings.met.has(who)
	_face.texture = load("res://assets/portraits/%s.jpg" % who) if known else null
	_name.text = Cast.TABLE[who].name if known else "ยังไม่เคยพบ"
	_species.text = Cast.TABLE[who].species if known else ""
	_fact.text = Cast.TABLE[who].fact if known else "ลองสำรวจทุกมุมของบ้าน แล้วเข้าไปทักทาย"
