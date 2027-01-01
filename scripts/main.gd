extends Node3D
## Builds the house, shows the title over it and hands over to the director.

var house := House.new()
var ground := Ground.new()
var tik := Tik.new()
var view := AntCamera.new()
var hud := Hud.new()
var menu := Menu.new()
var director: Director
var waits_for_window := true

var _film := Camera3D.new()
var _clock := 0.0
var _playing := false


func _ready() -> void:
	add_child(hud)
	hud.play.visible = false
	add_child(menu)
	for i in 2:
		await get_tree().process_frame
	add_child(house)
	house.build()
	await get_tree().physics_frame
	await get_tree().physics_frame
	add_child(ground)
	ground.measure()
	tik.view = view
	view.target = tik
	view.locked = true
	add_child(tik)
	add_child(view)
	director = Director.new()
	director.house = house
	director.ground = ground
	director.tik = tik
	director.view = view
	director.hud = hud
	add_child(director)
	director.finished.connect(func() -> void: get_tree().reload_current_scene())
	menu.chosen.connect(_choose)
	Minimap.forget()
	Minimap.draw_plan(ground)
	hud.map.follow(ground, tik, view, director.marks)
	menu.map.follow(ground, tik, view, director.marks)
	_film.near = 0.05
	_film.far = 700.0
	_film.fov = 46.0
	_film.attributes = AntCamera.lens(5.0)
	add_child(_film)
	_show_title()


func _show_title() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	house.set_mood("morning" if Settings.finished else "afternoon")
	Sound.mood("afternoon")
	tik.put(Vector3(-15.6, 0, 11.4), 24.0)
	house.show_around(tik.global_position)
	_film.make_current()
	_play_film(0.0)
	menu.open("title")
	hud.fade(0.0, 1.2)


func _play_film(delta: float) -> void:
	_clock += delta
	var sway := 0.0 if Settings.reduced_motion else sin(_clock * 0.13)
	var eye := Vector3(-16.4 + sway * 0.5, 1.0 + 0.1 * sway, 15.9)
	_film.look_at_from_position(eye, Vector3(-16.9, 1.45, 10.0))
	AntCamera.focus(_film.attributes, 4.8)


func _process(delta: float) -> void:
	if not _playing and _film.current:
		_play_film(delta)


func _choose(what: String) -> void:
	match what:
		"new", "continue":
			if what == "new":
				Settings.forget_progress()
			await hud.fade(1.0, 0.5)
			menu.open("")
			view.camera.make_current()
			view.locked = false
			hud.play.visible = true
			_playing = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			director.start(Settings.mission, what == "new")
		"resume":
			menu.open("")
			hud.play.visible = true
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"title":
			get_tree().paused = false
			Settings.save()
			get_tree().reload_current_scene()
		"quit":
			if OS.has_feature("web"):
				JavaScriptBridge.get_interface("location").assign("https://maythas.tech/#case-tiny-world")
			else:
				get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if not _playing or menu.page != "":
		return
	# Browsers grant the pointer only right after a click, so a slow load needs a second one.
	if OS.has_feature("web") and event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("pause"):
		_stop_for("pause")
	elif event.is_action_pressed("journal") and not hud.speaking:
		_stop_for("journal")


func _stop_for(page: String) -> void:
	get_viewport().set_input_as_handled()
	get_tree().paused = true
	hud.play.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.page = ""
	menu.visit(page)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and waits_for_window and _playing and menu.page == "":
		_stop_for("pause")
