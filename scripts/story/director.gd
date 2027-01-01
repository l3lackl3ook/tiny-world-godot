class_name Director
extends Node3D
## Runs the story table: puts creatures and finds in place, watches the player reach them, and moves on.

signal finished
signal advanced

const TALK := 2.6
const GUARDED := Rect2(28.5, -42.0, 32.0, 36.0)

const SETBACKS := {
	"spider": "รอให้เธอหันหลัง แล้ววิ่งไปหลบใต้ท้องตู้เย็นก่อน",
	"ed": "เดินตามแผ่นหิน อย่าเข้าใกล้ชั้นไม้",
	"feet": "พอได้ยินจิ้นสีปีก ให้หลบชิดผนังก่อน",
}


class Spot:
	var at: Vector3
	var node: Node3D
	var line := ""
	var done := false


var house: House
var ground: Ground
var tik: Tik
var view: AntCamera
var hud: Hud
var cast := {}
var mission := 0
var step := 0
var busy := true
var feet := Footsteps.new()
var gusts := Gusts.new()

var _spots: Array[Spot] = []
var _offer := {}
var _picked := 0
var _refuge := Vector3.ZERO
var _refuge_yaw := 0.0
var _marchers: Array[Creature] = []
var _chat := {}
var _scent := Scent.new()
var _sniff := 0.0
var _barked := {}


func _ready() -> void:
	name = "Director"
	feet.tik = tik
	feet.view = view
	feet.warned.connect(func() -> void:
		Sound.play("cricket")
		hud.warn("จิ้นสีปีกเตือน มีคนกำลังเดินมา", 3.4))
	feet.trod.connect(_setback.bind("feet"))
	gusts.tik = tik
	add_child(feet)
	add_child(gusts)
	add_child(_scent)
	for who: String in Story.START:
		cast[who] = []
		for row: Array in Story.START[who]:
			var one := _creature(who)
			one.caught.connect(func(by: Creature) -> void: _setback(by.id))
			one.settle(Vector3(row[0], 0, row[1]), row[2])
			cast[who].append(one)
	for beat: Vector3 in [Vector3(35.0, 0, -37.6), Vector3(56.0, 0, -37.6)]:
		_first("spider").beat.append(beat)


func _creature(who: String) -> Creature:
	var made := Creature.make(who)
	made.prey = tik
	made.ground = ground
	add_child(made)
	return made


func _first(who: String) -> Creature:
	return cast[who][0]


func chapter() -> Dictionary:
	return Story.MISSIONS[mission] if mission < Story.MISSIONS.size() else Story.EPILOGUE


func task() -> Dictionary:
	return chapter().steps[step]


## Marks that finish the step and are still open; only the next one when they have an order.
func open_spots() -> Array[Spot]:
	var left: Array[Spot] = []
	for spot in _spots:
		if not spot.done and spot.line.is_empty():
			left.append(spot)
	if task().get("ordered", false) and left.size() > 1:
		left.resize(1)
	return left


## Every place worth walking to now. Wrong finds count too, so that nothing gives the right one away.
func leads() -> PackedVector3Array:
	var found := PackedVector3Array()
	if task().has("who"):
		found.append(_first(task().who).global_position)
		return found
	for spot in open_spots():
		found.append(spot.at)
	for spot in _spots:
		if not spot.done and not spot.line.is_empty():
			found.append(spot.at)
	return found


func target() -> Vector3:
	var best := tik.global_position
	var near := INF
	for at in leads():
		if _gap(at) < near:
			near = _gap(at)
			best = at
	return best


## What the minimap shows: [place, "goal", "friend" or "danger"].
func marks() -> Array:
	var found := []
	if mission > Story.MISSIONS.size() or _spots.is_empty() and not task().has("who"):
		return found
	for who: String in cast:
		for one: Creature in cast[who]:
			if one.visible and one.spec.way != "shy" and not one.calm:
				found.append([one.global_position, "danger"])
			elif one.visible and Settings.met.has(who):
				found.append([one.global_position, "friend"])
	for at in feet.where():
		found.append([at, "danger"])
	for at in leads():
		found.append([at, "goal"])
	return found


func start(from: int, fresh: bool) -> void:
	Settings.meet("tik")
	for i in mini(from, Story.MISSIONS.size()):
		for s: Dictionary in Story.MISSIONS[i].steps:
			_effect(s.get("effect", ""), true)
	if from >= Story.MISSIONS.size():
		house.open_way("garden", true)
		ground.mark(Plan.WAYS.garden.free, Ground.FREE)
	mission = from
	await _begin_mission(true, fresh)


func _begin_mission(cut: bool, fresh := false) -> void:
	busy = true
	step = 0
	var m := chapter()
	if m.has("time") and not cut:
		cut = true
		await hud.fade(1.0, 0.9)
		await hud.interlude(m.time)
	house.set_mood(m.mood, 0.0 if cut else 5.0)
	Sound.mood(m.mood)
	_stage(m.stage, cut)
	if cut:
		tik.put(Vector3(m.start[0], 0, m.start[1]), m.start[2])
		tik.carry("")
		house.show_around(tik.global_position)
		view.snap()
	Settings.mission = mission
	Settings.save()
	if cut:
		await hud.fade(0.0, 1.4 if fresh else 0.8)
	if fresh:
		await hud.speak(Story.OPENING, _show_speaker)
		_hush()
		hud.keys(true)
	hud.banner(m.title, mission + 1 if mission < Story.MISSIONS.size() else 0)
	await _begin_step()


func _stage(places: Dictionary, cut: bool) -> void:
	for who: String in places:
		var rows: Array = places[who]
		for i in (cast[who] as Array).size():
			var one: Creature = cast[who][i]
			one.visible = i < rows.size()
			if not one.visible:
				continue
			var at := Vector3(rows[i][0], 0, rows[i][1])
			if cut or _gap(one.position) > 40.0 or one.position.distance_to(at) > 60.0:
				one.settle(at, rows[i][2])
			else:
				one.go(at, rows[i][2])


func _begin_step() -> void:
	busy = true
	var s := task()
	_picked = 0
	_clear_spots()
	for place: Array in s.get("marks", []):
		_spots.append(_lay(place, s.get("prop", ""), s.get("size", 1.0), s.get("yaw", NAN), ""))
	for place: Array in s.get("decoys", []):
		_spots.append(_lay(place, place[2], 0.8, NAN, place[3]))
	var danger: String = s.get("hazard", "")
	feet.active = danger == "feet"
	gusts.active = danger == "wind"
	_first("spider").calm = danger != "spider"
	_first("ed").calm = danger != "hornet"
	_remember_refuge()
	if s.has("before"):
		await hud.speak(s.before, _show_speaker)
		_hush()
	_show_goal()
	_guide()
	tik.held = false
	busy = false
	_sniff = 0.0
	advanced.emit()


func _lay(place: Array, prop: String, size: float, degrees: float, line: String) -> Spot:
	var spot := Spot.new()
	spot.at = Vector3(place[0], place[2] if place.size() > 2 and place[2] is float else 0.0, place[1])
	spot.line = line
	if prop != "":
		var turn := Basis(Vector3.UP, randf() * TAU if is_nan(degrees) else deg_to_rad(degrees))
		spot.node = Props.place(prop, Transform3D(turn.scaled(Vector3.ONE * size), Vector3.ZERO))
		spot.node.position = spot.at - Vector3.UP * ((spot.node as MeshInstance3D).mesh.get_aabb().position.y * size - 0.02)
		add_child(spot.node)
	return spot


func _clear_spots() -> void:
	for spot in _spots:
		if spot.node and not spot.node.has_meta("stay"):
			spot.node.queue_free()
	_spots.clear()


func _show_goal() -> void:
	var s := task()
	var total: int = s.get("marks", []).size()
	hud.goal(chapter().title, s.goal, s.get("hint", ""), _picked, total if total > 1 else 0)


func _guide() -> void:
	if task().has("guide") and not open_spots().is_empty():
		_first(task().guide).home = open_spots()[0].at + Vector3(1.6, 0, 1.2)


func _process(delta: float) -> void:
	house.show_around(tik.global_position)
	var flat := Vector2(tik.global_position.x, tik.global_position.z)
	tik.hidden = Plan.UNDER_FRIDGE.has_point(flat)
	tik.shade = 1.0 if ground.kind_at(tik.global_position) == Ground.UNDER else 0.35 * float(Plan.MOODS[house.mood].lamps)
	if busy:
		_scent.lead(PackedVector3Array())
		if hud.speaker_at != Vector3.ZERO:
			tik.look_at_spot(hud.speaker_at, delta)
		return
	_sniff -= delta
	if _sniff <= 0.0:
		_sniff = 0.3
		_scent.lead(ground.path(tik.global_position, target()))
	_touch()
	if busy:
		return
	if task().get("hazard", "") == "spider":
		_feel_strands(flat)
	_overhear()
	_offer = _nearest_offer()
	hud.offer(_offer.get("text", ""))


func _unhandled_input(event: InputEvent) -> void:
	if not busy and not _offer.is_empty() and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		hud.keys(false)
		var taken := _offer
		_offer = {}
		hud.offer("")
		if taken.has("spot"):
			_reach(taken.spot)
		elif taken.who.id == task().get("who", ""):
			_complete()
		else:
			_small_talk(taken.who)


func _touch() -> void:
	if task().has("verb") or task().has("who"):
		return
	for spot in open_spots():
		if _gap(spot.at) < task().get("far", 2.4):
			_reach(spot)
			return


func _gap(at: Vector3) -> float:
	return Vector2(at.x - tik.global_position.x, at.z - tik.global_position.z).length()


func _nearest_offer() -> Dictionary:
	var best := {}
	var near := INF
	var s := task()
	if s.has("verb"):
		var ready := open_spots()
		for spot in _spots:
			var gap := _gap(spot.at)
			if not spot.done and gap < s.get("far", 2.4) and gap < near and (spot.line != "" or ready.has(spot)):
				near = gap
				best = {"text": s.verb, "spot": spot}
	for who: String in cast:
		if not Cast.SMALL_TALK.has(who):
			continue
		for one: Creature in cast[who]:
			var gap := _gap(one.global_position) - one.size() * 0.6
			var wanted: bool = who == s.get("who", "")
			if one.visible and gap < TALK and (gap < near or wanted) and one.position.y < 5.0 and (one.calm or wanted) and one.spec.way != "shy":
				near = -1.0 if wanted else gap
				best = {"text": "คุยกับ" + one.spec.name, "who": one}
	return best


## Shy and angry creatures shout in passing, and that is how they get into the journal.
func _overhear() -> void:
	for who: String in ["roach_king", "spider", "ed"]:
		var one := _first(who)
		var far := 11.0 if who == "roach_king" else 9.0
		if not one.visible or _barked.has(who) or _gap(one.global_position) > far or who == "spider" and mission < 5:
			continue
		_barked[who] = true
		_meet(who)
		hud.bark(who, Cast.SMALL_TALK[who][0])


func _small_talk(one: Creature) -> void:
	var lines: Array = Cast.SMALL_TALK[one.id]
	busy = true
	tik.held = true
	var turn: int = _chat.get(one.id, 0)
	_chat[one.id] = turn + 1
	await hud.speak([[one.id, lines[turn % lines.size()]]], func(_who: String) -> void: _turn_to_speaker(one))
	_hush()
	tik.held = false
	busy = false


func _show_speaker(who: String) -> void:
	var found: Array = cast.get(who, [])
	if not found.is_empty() and _gap(_first(who).global_position) < 26.0:
		_turn_to_speaker(_first(who))
	elif who == "":
		_hush()
	tik.talk(who == "tik")


func _turn_to_speaker(one: Creature) -> void:
	for id: String in cast:
		for other: Creature in cast[id]:
			if other.busy and other != one:
				other.say(false)
	one.say(true)
	hud.speaker_at = one.global_position
	view.frame(tik.global_position, one.global_position, one.size())
	_meet(one.id)


## Ends a conversation for everybody in it.
func _hush() -> void:
	for id: String in cast:
		for one: Creature in cast[id]:
			if one.busy:
				one.say(false)
	hud.speaker_at = Vector3.ZERO
	tik.talk(false)
	view.release()


func _reach(spot: Spot) -> void:
	if spot.line != "":
		busy = true
		tik.held = true
		Sound.play("sniff", spot.at)
		await hud.speak([["tik", spot.line]], _show_speaker)
		_hush()
		spot.done = true
		tik.held = false
		busy = false
		return
	spot.done = true
	_picked += 1
	var s := task()
	Sound.play("chime" if s.get("prop", "") == "signal" else "pick", spot.at, 1.0 + 0.12 * (_picked - 1))
	if s.has("leave"):
		spot.node = _lay([spot.at.x, spot.at.z], s.leave, 1.0, 90.0, "").node
	if spot.node and (s.has("leave") or s.get("keep", false) or s.get("prop", "") == "signal"):
		spot.node.set_meta("stay", true)
	elif spot.node and s.get("drag", false):
		Props.loosen(spot.node)
		tik.drag(spot.node)
		spot.node = null
	elif spot.node:
		_fly_to_tik(spot.node)
		spot.node = null
	if s.get("carry", "") != "":
		tik.carry(s.carry)
	_show_goal()
	_guide()
	_sniff = 0.0
	if open_spots().is_empty():
		_complete()


func _fly_to_tik(node: Node3D) -> void:
	Props.loosen(node)
	var tween := create_tween().set_parallel()
	tween.tween_property(node, "global_position", tik.global_position + Vector3.UP, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(node, "scale", node.scale * 0.25, 0.22)
	tween.chain().tween_callback(node.queue_free)


func _complete() -> void:
	busy = true
	tik.held = true
	hud.offer("")
	hud.keys(false)
	var s := task()
	if s.get("carry", "keep") in ["", "letter"]:
		tik.carry(s.carry)
	await hud.speak(s.say, _show_speaker)
	_hush()
	if s.has("effect"):
		_effect(s.effect, false)
	if step + 1 < chapter().steps.size():
		step += 1
		await _begin_step()
		return
	step = 0
	_clear_spots()
	Sound.play("done")
	if mission < Story.MISSIONS.size() - 1:
		mission += 1
		await _begin_mission(false)
	elif mission == Story.MISSIONS.size() - 1:
		await _ending()
	else:
		await _farewell()


func _ending() -> void:
	hud.goal("", "", "", 0, 0)
	feet.stop()
	Sound.mood("ending")
	await hud.fade(1.0, 1.2)
	for card: Array in Story.CARDS:
		await hud.card(card[0], card[1])
	for who: String in ["lilly", "korn", "nam"]:
		Settings.meet(who)
	mission += 1
	_effect("garden", true)
	await _begin_mission(true)


func _farewell() -> void:
	hud.goal("", "", "", 0, 0)
	Settings.finished = true
	Settings.save()
	Sound.mood("ending")
	await hud.fade(1.0, 1.4)
	await hud.card(Story.LAST_CARD[0], Story.LAST_CARD[1])
	await hud.credits(Story.CREDITS)
	finished.emit()


func _meet(who: String) -> void:
	if Cast.JOURNAL.has(who) and Settings.meet(who):
		Settings.save()
		hud.toast(who)


func _remember_refuge() -> void:
	_refuge = tik.global_position
	_refuge_yaw = rad_to_deg(tik.rotation.y)
	match task().get("hazard", ""):
		"spider":
			_refuge = Vector3(30.4, 0, -5.4)
			_refuge_yaw = 180.0
		"hornet":
			_refuge = Vector3(214.0, 0, -60.0)
			_refuge_yaw = 90.0


## Nobody dies here: a short blackout, and the ant is back at the last safe place.
func _setback(why: String) -> void:
	if busy:
		return
	busy = true
	tik.held = true
	hud.offer("")
	Sound.play("caught")
	view.shake(0.5)
	await hud.fade(1.0, 0.35)
	if why == "feet":
		_refuge = ground.nearest(Vector3(67.0, 0, clampf(tik.global_position.z, -86.0, 38.0)))
	tik.put(_refuge, _refuge_yaw)
	view.snap()
	_first("spider").settle(Vector3(46.0, 0, -37.6), 90)
	_first("ed").settle(Vector3(Story.START.ed[0][0], 0, Story.START.ed[0][1]), 0)
	await get_tree().create_timer(0.35).timeout
	hud.warn(SETBACKS[why], 4.5)
	await hud.fade(0.0, 0.5)
	tik.held = false
	busy = false


func _feel_strands(flat: Vector2) -> void:
	if tik.global_position.y > 0.5 or not GUARDED.has_point(flat):
		return
	for strand: Array in Plan.STRANDS:
		if Geometry2D.get_closest_point_to_segment(flat, strand[0], strand[1]).distance_to(flat) < 0.55 and _first("spider").alarm():
			Sound.play("web", tik.global_position)
			hud.warn("เส้นใยสั่น เธอรู้ตัวแล้ว รีบหลบใต้ตู้เย็น", 3.0)


## Applies a lasting change; a cut shows only the result, as when a saved game is loaded.
func _effect(what: String, cut: bool) -> void:
	if what == "map":
		Minimap.reveal_all(ground)
		return
	if what == "":
		return
	house.open_way(what, cut)
	ground.mark(Plan.WAYS[what].free, Ground.FREE)
	Minimap.draw_plan(ground)
	if what == "path":
		_march()
	if cut:
		return
	match what:
		"bridge":
			tik.carry("")
			Sound.play("splash", Vector3(56, 0, 15))
		"cap":
			Sound.play("clink", house.cap().global_position)
			var som := _first("som")
			som.go(Vector3(19.6, 0, 1.6), 60.0)
			som.tow(house.cap())
		"path":
			Sound.play("scrape", Vector3(62, 0, -37.5))


## The colony uses the new way: workers go to and fro between the nest and the hall.
func _march() -> void:
	if not _marchers.is_empty():
		return
	var line := ground.path(Vector3(-57.0, 0, 14.0), Vector3(30.4, 0, -5.0))
	line.append_array(ground.path(Vector3(30.4, 0, -6.0), Vector3(67.0, 0, -38.0)))
	for i in 9:
		var one := _creature("worker")
		one.march(line, i * line.size() / 9)
		_marchers.append(one)
