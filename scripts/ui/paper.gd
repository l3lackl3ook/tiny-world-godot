class_name Paper
## Fonts, colours and boxes of the interface: ink, cream and the three print colours of the fish sauce label.

const CREAM := Color("f6ebd3")
const INK := Color("3b2416")
const BRICK := Color("b5432e")
const TEAL := Color("2e7f79")
const MUSTARD := Color("e9b949")
const NIGHT := Color(0.13, 0.08, 0.05, 0.78)

static var fonts := {}


static func font(bold := false) -> Font:
	if not fonts.has(bold):
		var weight := "600" if bold else "400"
		var thai: FontFile = load("res://assets/fonts/kanit-thai-%s-normal.woff2" % weight)
		thai.fallbacks = [load("res://assets/fonts/kanit-latin-%s-normal.woff2" % weight)]
		fonts[bold] = thai
	return fonts[bold]


static func box(fill: Color, round := 14, pad := Vector2(24, 16), edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var made := StyleBoxFlat.new()
	made.bg_color = fill
	made.set_corner_radius_all(round)
	made.corner_detail = 10
	made.content_margin_left = pad.x
	made.content_margin_right = pad.x
	made.content_margin_top = pad.y
	made.content_margin_bottom = pad.y
	if edge.a > 0.0:
		made.set_border_width_all(2)
		made.border_color = edge
	return made


static func text(words: String, size: int, colour := CREAM, bold := false) -> Label:
	var made := Label.new()
	made.text = words
	made.language = "th"
	made.add_theme_font_override("font", font(bold))
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", colour)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func wrapped(words: String, size: int, wide: float, colour := CREAM, bold := false) -> Label:
	var made := text(words, size, colour, bold)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD
	made.custom_minimum_size.x = wide
	return made


static func panel(style: StyleBox) -> PanelContainer:
	var made := PanelContainer.new()
	made.add_theme_stylebox_override("panel", style)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## A key as it looks on a keyboard.
static func key(letter: String, size := 26) -> PanelContainer:
	var cap := box(CREAM, 8, Vector2(12, 1))
	cap.border_width_bottom = 4
	cap.border_color = Color("c9b48c")
	var made := panel(cap)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.add_child(text(letter, size, INK, true))
	return made


static func button(words: String, size := 32) -> Button:
	var made := Button.new()
	made.text = words
	made.language = "th"
	made.alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.focus_mode = Control.FOCUS_ALL
	made.add_theme_font_override("font", font(true))
	made.add_theme_font_size_override("font_size", size)
	for state: String in ["font_color", "font_disabled_color"]:
		made.add_theme_color_override(state, CREAM if state == "font_color" else Color(CREAM, 0.35))
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		made.add_theme_color_override(state, INK)
	var pad := Vector2(26, 9)
	made.add_theme_stylebox_override("normal", box(Color(0.13, 0.08, 0.05, 0.55), 12, pad))
	made.add_theme_stylebox_override("disabled", box(Color(0.13, 0.08, 0.05, 0.35), 12, pad))
	made.add_theme_stylebox_override("hover", box(MUSTARD, 12, pad))
	made.add_theme_stylebox_override("focus", box(MUSTARD, 12, pad))
	made.add_theme_stylebox_override("pressed", box(Color("c9962c"), 12, pad))
	made.pivot_offset_ratio = Vector2(0.0, 0.5)
	made.button_down.connect(func() -> void: _scale(made, 0.97))
	made.button_up.connect(func() -> void: _scale(made, 1.0))
	made.pressed.connect(func() -> void: Sound.play("press"))
	made.mouse_entered.connect(made.grab_focus)
	return made


static func _scale(what: Control, to: float) -> void:
	what.create_tween().tween_property(what, "scale", Vector2.ONE * to, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Lets a control appear or leave: a fade, with a short slide unless motion is reduced.
static func reveal(what: Control, on: bool, slide := Vector2(0, 14), seconds := 0.24) -> Tween:
	var old: Tween = what.get_meta("reveal") if what.has_meta("reveal") else null
	if old and old.is_valid():
		old.kill()
	var tween := what.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	what.set_meta("reveal", tween)
	if on and not what.visible:
		what.modulate.a = 0.0
		what.visible = true
	tween.tween_property(what, "modulate:a", 1.0 if on else 0.0, seconds if on else seconds * 0.7)
	if slide != Vector2.ZERO and not Settings.reduced_motion:
		if on and what.modulate.a < 0.05:
			what.offset_transform_enabled = true
			what.offset_transform_position = slide
		if what.offset_transform_enabled:
			tween.tween_property(what, "offset_transform_position", Vector2.ZERO if on else slide * 0.5, seconds)
	if not on:
		tween.chain().tween_callback(what.hide)
	return tween
