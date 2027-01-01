class_name Hud
extends CanvasLayer
## Everything on the glass: goal, prompt, warnings, conversations and story cards.

signal said_on

const EDGE := 44.0
const LETTERS := 38.0

var speaking := false
var speaker_at := Vector3.ZERO
var map: Minimap
var play := Control.new()

var _goal: PanelContainer
var _goal_title: Label
var _goal_text: Label
var _goal_hint: Label
var _pips: HBoxContainer
var _offer: PanelContainer
var _offer_text: Label
var _warning: PanelContainer
var _warning_text: Label
var _bark: PanelContainer
var _bark_text: Label
var _toasts: VBoxContainer
var _talk: Control
var _face: TextureRect
var _name: Label
var _name_tag: PanelContainer
var _line: Label
var _next: Label
var _title: VBoxContainer
var _title_small: Label
var _title_big: Label
var _dark := ColorRect.new()
var _card: Control
var _card_picture: TextureRect
var _card_text: Label
var _credits: Label
var _keys: HBoxContainer
var _over_dark: Label
var _typing: Tween
var _quiet := 0.0


func _ready() -> void:
	layer = 5
	_fill(play)
	add_child(play)
	_build_goal()
	_build_prompt()
	_build_talk()
	_build_title()
	map = Minimap.new()
	play.add_child(map)
	_dark.color = Color("120a06")
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill(_dark)
	add_child(_dark)
	_over_dark = Paper.text("กำลังปูพื้นครัว...", 44, Paper.CREAM, true)
	_pin(_over_dark, Vector2(0.5, 0.5), Vector2.ZERO, Vector2i(0, 0))
	_dark.add_child(_over_dark)
	_build_card()


func _fill(what: Control) -> void:
	what.set_anchors_preset(Control.PRESET_FULL_RECT)
	what.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _pin(what: Control, anchor: Vector2, offset: Vector2, grow := Vector2i(1, 1)) -> void:
	what.anchor_left = anchor.x
	what.anchor_right = anchor.x
	what.anchor_top = anchor.y
	what.anchor_bottom = anchor.y
	what.offset_left = offset.x
	what.offset_right = offset.x
	what.offset_top = offset.y
	what.offset_bottom = offset.y
	what.grow_horizontal = [Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END][grow.x + 1]
	what.grow_vertical = [Control.GROW_DIRECTION_BEGIN, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_END][grow.y + 1]


func _build_goal() -> void:
	var style := Paper.box(Paper.NIGHT, 14, Vector2(24, 15))
	style.border_width_left = 5
	style.border_color = Paper.MUSTARD
	_goal = Paper.panel(style)
	_pin(_goal, Vector2.ZERO, Vector2(EDGE, EDGE))
	_goal.visible = false
	play.add_child(_goal)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 1)
	_goal.add_child(rows)
	_goal_title = Paper.text("", 21, Paper.MUSTARD, true)
	_goal_text = Paper.wrapped("", 29, 470, Paper.CREAM, true)
	_goal_hint = Paper.wrapped("", 22, 470, Color(Paper.CREAM, 0.78))
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 9)
	for row: Control in [_goal_title, _goal_text, _goal_hint, _pips]:
		rows.add_child(row)


func _build_prompt() -> void:
	_offer = Paper.panel(Paper.box(Paper.NIGHT, 30, Vector2(20, 9)))
	_pin(_offer, Vector2(0.5, 1), Vector2(0, -150), Vector2i(0, -1))
	_offer.visible = false
	play.add_child(_offer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_offer.add_child(row)
	row.add_child(Paper.key("E"))
	_offer_text = Paper.text("", 28, Paper.CREAM, true)
	row.add_child(_offer_text)

	_warning = Paper.panel(Paper.box(Color(Paper.BRICK, 0.94), 26, Vector2(30, 10)))
	_pin(_warning, Vector2(0.5, 0), Vector2(0, 128), Vector2i(0, 1))
	_warning.visible = false
	play.add_child(_warning)
	_warning_text = Paper.text("", 30, Paper.CREAM, true)
	_warning.add_child(_warning_text)

	_bark = Paper.panel(Paper.box(Paper.NIGHT, 12, Vector2(22, 9)))
	_pin(_bark, Vector2(0.5, 1), Vector2(0, -64), Vector2i(0, -1))
	_bark.visible = false
	play.add_child(_bark)
	_bark_text = Paper.text("", 26)
	_bark.add_child(_bark_text)

	_toasts = VBoxContainer.new()
	_toasts.add_theme_constant_override("separation", 10)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(_toasts, Vector2(1, 0), Vector2(-EDGE, 340), Vector2i(-1, 1))
	play.add_child(_toasts)

	_keys = HBoxContainer.new()
	_keys.add_theme_constant_override("separation", 10)
	_keys.visible = false
	_pin(_keys, Vector2(0, 1), Vector2(EDGE, -EDGE), Vector2i(1, -1))
	play.add_child(_keys)
	for part: Array in [["W A S D", "เดิน"], ["เมาส์", "หันกล้อง"], ["Shift", "วิ่ง"], ["Space", "กระโดด"], ["Esc", "พัก"]]:
		_keys.add_child(Paper.key(part[0], 21))
		var what := Paper.text(part[1] + "   ", 23)
		what.add_theme_constant_override("outline_size", 8)
		what.add_theme_color_override("font_outline_color", Color(Paper.NIGHT, 0.8))
		_keys.add_child(what)


func _build_talk() -> void:
	_talk = Control.new()
	_pin(_talk, Vector2(0.5, 1), Vector2(0, -46), Vector2i(0, -1))
	_talk.custom_minimum_size = Vector2(1260, 236)
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.visible = false
	add_child(_talk)
	var board := Paper.panel(Paper.box(Color(0.12, 0.075, 0.045, 0.90), 20, Vector2(0, 0)))
	_fill(board)
	board.offset_top = 22
	_talk.add_child(board)
	var frame := Paper.panel(Paper.box(Paper.CREAM, 18, Vector2(7, 7)))
	frame.position = Vector2(26, -14)
	_talk.add_child(frame)
	_face = TextureRect.new()
	_face.custom_minimum_size = Vector2(214, 214)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_face)
	_name_tag = Paper.panel(Paper.box(Paper.MUSTARD, 12, Vector2(20, 2)))
	_name_tag.position = Vector2(286, 2)
	_talk.add_child(_name_tag)
	_name = Paper.text("", 28, Paper.INK, true)
	_name_tag.add_child(_name)
	_line = Paper.wrapped("", 34, 900)
	_line.position = Vector2(290, 62)
	_line.size = Vector2(920, 130)
	_line.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_talk.add_child(_line)
	_next = Paper.text("E  ต่อ", 22, Paper.MUSTARD, true)
	_pin(_next, Vector2(1, 1), Vector2(-28, -12), Vector2i(-1, -1))
	_talk.add_child(_next)


func _build_title() -> void:
	_title = VBoxContainer.new()
	_title.add_theme_constant_override("separation", -6)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(_title, Vector2(0.5, 0), Vector2(0, 210), Vector2i(0, 1))
	_title.visible = false
	play.add_child(_title)
	_title_small = Paper.text("", 30, Paper.MUSTARD, true)
	_title_big = Paper.text("", 68, Paper.CREAM, true)
	for row: Label in [_title_small, _title_big]:
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_theme_constant_override("outline_size", 14)
		row.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02, 0.55))
		_title.add_child(row)


func _build_card() -> void:
	_card = Control.new()
	_fill(_card)
	_card.visible = false
	add_child(_card)
	var clip := Control.new()
	_fill(clip)
	clip.clip_contents = true
	_card.add_child(clip)
	_card_picture = TextureRect.new()
	_card_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_card_picture.pivot_offset_ratio = Vector2(0.5, 0.45)
	_fill(_card_picture)
	clip.add_child(_card_picture)
	var shade := TextureRect.new()
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.colors = [Color(0.07, 0.04, 0.02, 0.0), Color(0.07, 0.04, 0.02, 0.92)]
	fall.fill_to = Vector2(0, 1)
	shade.texture = fall
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -430
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(shade)
	_card_text = Paper.wrapped("", 40, 1300, Paper.CREAM, false)
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin(_card_text, Vector2(0.5, 1), Vector2(0, -92), Vector2i(0, -1))
	_card.add_child(_card_text)
	_credits = Paper.text("", 34)
	_credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin(_credits, Vector2(0.5, 0.5), Vector2.ZERO, Vector2i(0, 0))
	_credits.visible = false
	add_child(_credits)


func _input(event: InputEvent) -> void:
	if not speaking:
		return
	var mouse := event as InputEventMouseButton
	var click := mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept") or click:
		get_viewport().set_input_as_handled()
		if _typing and _typing.is_running():
			_typing.kill()
			_line.visible_ratio = 1.0
			_next.visible = true
		else:
			said_on.emit()


func goal(title: String, words: String, hint: String, done: int, total: int) -> void:
	if words.is_empty():
		Paper.reveal(_goal, false)
		return
	var fresh := _goal_text.text != words
	_goal_title.text = title
	_goal_text.text = words
	_goal_hint.text = hint
	_goal_hint.visible = not hint.is_empty()
	_pips.visible = total > 0
	for old in _pips.get_children():
		old.queue_free()
	for i in total:
		var pip := Paper.panel(Paper.box(Paper.MUSTARD if i < done else Color(Paper.CREAM, 0.22), 8, Vector2(8, 8)))
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_pips.add_child(pip)
	if fresh:
		_goal.visible = false
		_goal.reset_size()
	Paper.reveal(_goal, true, Vector2(-26, 0))


func banner(title: String, number: int) -> void:
	_title_small.text = "ภารกิจที่ %d" % number if number > 0 else "บทส่งท้าย"
	_title_big.text = title
	Paper.reveal(_title, true, Vector2(0, 18), 0.6)
	await get_tree().create_timer(3.4).timeout
	Paper.reveal(_title, false, Vector2(0, -12), 0.6)


func offer(words: String) -> void:
	if words.is_empty():
		if _offer.visible:
			Paper.reveal(_offer, false, Vector2(0, 8), 0.14)
		return
	if words != _offer_text.text or not _offer.visible or _offer.modulate.a < 0.99:
		_offer_text.text = words
		_offer.reset_size()
		Paper.reveal(_offer, true, Vector2(0, 8), 0.14)


func warn(words: String, seconds: float) -> void:
	_warning_text.text = words
	_warning.reset_size()
	Paper.reveal(_warning, true, Vector2(0, -14))
	_quiet = seconds


## A line shouted in passing; the player keeps control.
func bark(who: String, words: String) -> void:
	_bark_text.text = "%s  “%s”" % [Cast.TABLE[who].name, words]
	_bark.reset_size()
	await Paper.reveal(_bark, true).finished
	await get_tree().create_timer(3.2).timeout
	Paper.reveal(_bark, false)


func keys(on: bool) -> void:
	Paper.reveal(_keys, on)


func toast(who: String) -> void:
	var slip := Paper.panel(Paper.box(Paper.CREAM, 14, Vector2(10, 9)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	slip.add_child(row)
	var face := TextureRect.new()
	face.texture = load("res://assets/portraits/%s.jpg" % who)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.custom_minimum_size = Vector2(66, 66)
	row.add_child(face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -4)
	words.add_child(Paper.text("บันทึกใหม่ในสมุด  กด J", 19, Paper.BRICK, true))
	words.add_child(Paper.text(Cast.TABLE[who].name + "  ", 27, Paper.INK, true))
	row.add_child(words)
	slip.visible = false
	_toasts.add_child(slip)
	Sound.play("page")
	await Paper.reveal(slip, true, Vector2(30, 0)).finished
	await get_tree().create_timer(4.6).timeout
	await Paper.reveal(slip, false, Vector2(30, 0)).finished
	slip.queue_free()


## Shows the lines one by one and returns when the player has read the last.
func speak(lines: Array, on_line: Callable) -> void:
	if lines.is_empty():
		return
	speaking = true
	Paper.reveal(_goal, false)
	for line: Array in lines:
		if on_line.is_valid():
			on_line.call(line[0])
		_show_line(line[0], line[1])
		await said_on
		Sound.play("tick")
	speaking = false
	Paper.reveal(_talk, false, Vector2(0, 16), 0.2)
	if not _goal_text.text.is_empty():
		Paper.reveal(_goal, true, Vector2(-26, 0))


func _show_line(who: String, words: String) -> void:
	var known := not who.is_empty()
	(_face.get_parent() as Control).visible = known
	_name_tag.visible = known
	if known:
		_face.texture = load("res://assets/portraits/%s.jpg" % who)
		_name.text = Cast.TABLE[who].name
		_name_tag.reset_size()
	_line.position.x = 290.0 if known else 120.0
	_line.size.x = 920.0 if known else 1020.0
	_line.text = words
	_line.visible_ratio = 0.0
	_next.visible = false
	Paper.reveal(_talk, true, Vector2(0, 16), 0.2)
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_line, "visible_ratio", 1.0, 0.01 if Settings.reduced_motion else words.length() / LETTERS)
	_typing.tween_callback(func() -> void: _next.visible = true)


func fade(dark: float, seconds: float) -> void:
	if dark < 1.0:
		_over_dark.visible = false
	var tween := create_tween()
	tween.tween_property(_dark, "modulate:a", dark, seconds)
	await tween.finished


## Words on the dark screen between two times of day.
func interlude(words: String) -> void:
	_over_dark.text = words
	_over_dark.reset_size()
	await Paper.reveal(_over_dark, true, Vector2(0, 12), 0.5).finished
	await get_tree().create_timer(1.3).timeout
	await Paper.reveal(_over_dark, false, Vector2.ZERO, 0.4).finished


## A full picture with one sentence, closed by the player.
func card(picture: String, words: String) -> void:
	_card_picture.texture = load("res://assets/portraits/%s.jpg" % picture)
	_card_picture.scale = Vector2.ONE
	_card_text.text = words
	_card.modulate.a = 0.0
	_card.visible = true
	speaking = true
	var tween := create_tween().set_parallel()
	tween.tween_property(_card, "modulate:a", 1.0, 0.9)
	if not Settings.reduced_motion:
		tween.tween_property(_card_picture, "scale", Vector2.ONE * 1.07, 12.0)
	await said_on
	speaking = false
	tween.kill()
	var out := create_tween()
	out.tween_property(_card, "modulate:a", 0.0, 0.5)
	await out.finished
	_card.visible = false


func credits(words: String) -> void:
	_credits.text = words
	Paper.reveal(_credits, true, Vector2.ZERO, 0.9)
	speaking = true
	await said_on
	speaking = false
	await Paper.reveal(_credits, false, Vector2.ZERO, 0.6).finished


func _process(delta: float) -> void:
	if _quiet > 0.0:
		_quiet -= delta
		if _quiet <= 0.0:
			Paper.reveal(_warning, false, Vector2(0, -14))
