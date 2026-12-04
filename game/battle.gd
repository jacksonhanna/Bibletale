extends CanvasLayer

const Art = preload("res://game/art.gd")

signal finished(result: String)
signal _step(value: int)

const W := 1152.0
const H := 648.0
const BOX := Rect2(406, 300, 340, 160)
const SOUL_SPEED := 190.0
const MAX_RESOLVE := 60.0

var species: String = ""
var nickname: String = ""
var canvas: Control
var state: String = "message"
var message: String = ""
var message_shown: float = 0.0
var menu_index: int = 0
var menu_items: Array[String] = ["STRIKE", "CALL NAME", "RUN"]
var resolve: float = MAX_RESOLVE
var turn: int = 0
var called: bool = false
var soul: Vector2 = BOX.get_center()
var bullets: Array = []
var dodge_left: float = 0.0
var spawn_timer: float = 0.0
var invuln: float = 0.0
var strike_x: float = 0.0
var hit_flash: float = 0.0
var clock: float = 0.0
var open_frame: int = 0
var auto_timer: float = 0.0


func _ready() -> void:
	layer = 15
	nickname = Game.name_of(species)
	canvas = Control.new()
	canvas.size = Vector2(W, H)
	canvas.draw.connect(_draw_battle)
	add_child(canvas)
	_run.call_deferred()


func _confirm() -> bool:
	if Engine.get_process_frames() <= open_frame:
		return false
	if Game.debug("auto"):
		auto_timer += get_process_delta_time()
		if auto_timer > 0.15:
			auto_timer = 0.0
			return true
		return false
	return Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept")


func _message(text: String) -> void:
	message = Game.fill(text, species)
	message_shown = 0.0
	state = "message"
	open_frame = Engine.get_process_frames()
	await _step


func _menu() -> int:
	state = "menu"
	message = "What will Adam do?"
	message_shown = 999.0
	open_frame = Engine.get_process_frames()
	var pick: int = await _step
	return pick


func _strike() -> int:
	state = "strike"
	strike_x = 0.0
	open_frame = Engine.get_process_frames()
	var dmg: int = await _step
	return dmg


func _dodge(seconds: float) -> void:
	state = "dodge"
	soul = BOX.get_center()
	bullets.clear()
	dodge_left = seconds
	spawn_timer = 0.0
	await _step


func _run() -> void:
	await _message("{name} blocks your way. It is laughing at you.")
	await _message("This is the creature you named. It does not look at your face.")
	while true:
		var pick: int = await _menu()
		match pick:
			0:
				var dmg: int = await _strike()
				if dmg <= 0:
					await _message("Adam swings, and misses. {name} laughs harder.")
				else:
					resolve -= dmg
					hit_flash = 0.4
					await _message("Adam strikes {name}. It yelps. Nothing in Eden has ever been struck before.")
				if resolve <= 0.0:
					await _message("{name} stops laughing. It backs away and will not meet your eyes.")
					finished.emit("won")
					return
			1:
				called = true
				await _message("Adam calls out: \"{name}!\"")
				await _message("It flinches. It knows the name you gave it. But it does not answer to you anymore.")
			2:
				var chance: float = 1.0 if called else 0.45 + 0.2 * turn
				if randf() < chance:
					await _message("Adam runs, and crashes away through the undergrowth.")
					finished.emit("ran")
					return
				await _message("{name} cuts him off!")
		var seconds: float = 3.0 if called else 4.5
		await _dodge(seconds)
		called = false
		if Game.shame >= 100.0:
			await _message("The laughter is all Adam can hear.")
			finished.emit("lost")
			return
		turn += 1


func _process(delta: float) -> void:
	clock += delta
	hit_flash = maxf(0.0, hit_flash - delta)
	invuln = maxf(0.0, invuln - delta)
	canvas.queue_redraw()
	match state:
		"message":
			message_shown += delta * 60.0
			if _confirm():
				if message_shown < message.length():
					message_shown = 999.0
				else:
					state = "wait"
					_step.emit(0)
		"menu":
			if Input.is_action_just_pressed("move_left"):
				menu_index = posmod(menu_index - 1, menu_items.size())
			elif Input.is_action_just_pressed("move_right"):
				menu_index = posmod(menu_index + 1, menu_items.size())
			elif _confirm():
				state = "wait"
				_step.emit(menu_index)
		"strike":
			strike_x += delta / 1.1
			var stop: bool = _confirm() if not Game.debug("auto") else strike_x >= 0.5
			if stop or strike_x >= 1.0:
				var off: float = absf(strike_x - 0.5) * 2.0
				var dmg: int = 0 if strike_x >= 1.0 else int(lerpf(32.0, 8.0, off))
				state = "wait"
				_step.emit(dmg)
		"dodge":
			_update_dodge(delta)


func _update_dodge(delta: float) -> void:
	var dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	soul += dir * SOUL_SPEED * delta
	soul.x = clampf(soul.x, BOX.position.x + 10, BOX.end.x - 10)
	soul.y = clampf(soul.y, BOX.position.y + 10, BOX.end.y - 10)
	dodge_left -= delta
	spawn_timer -= delta
	if spawn_timer <= 0.0 and dodge_left > 0.6:
		_spawn_bullet()
		spawn_timer = 0.55 if called else 0.32
	for b in bullets:
		b["pos"] += b["vel"] * delta
		if b["kind"] == "bounce":
			var bp: Vector2 = b["pos"]
			if bp.y > BOX.end.y - 8 or bp.y < BOX.position.y + 8:
				var v: Vector2 = b["vel"]
				v.y = -v.y
				b["vel"] = v
		var r := Rect2(b["pos"] - Vector2(b["w"] * 0.5, 9), Vector2(b["w"], 16))
		if invuln <= 0.0 and r.grow(-2).has_point(soul):
			Game.add_shame(5.0)
			invuln = 0.9
	bullets = bullets.filter(func(b: Dictionary) -> bool: return BOX.grow(80).has_point(b["pos"]))
	if dodge_left <= 0.0:
		bullets.clear()
		state = "wait"
		_step.emit(0)


func _spawn_bullet() -> void:
	var taunts: Array = Game.SPECIES[species]["taunts"]
	var text: String = taunts[randi() % taunts.size()]
	var w: float = 11.0 * text.length() + 6.0
	var speed: float = 120.0 if called else 170.0
	var b: Dictionary = {"text": text, "w": w, "kind": "line"}
	match String(Game.SPECIES[species]["pattern"]):
		"rain":
			b["pos"] = Vector2(randf_range(BOX.position.x + 20, BOX.end.x - 20), BOX.position.y - 20)
			b["vel"] = Vector2(0, speed)
		"sweep":
			var from_left: bool = randf() < 0.5
			b["pos"] = Vector2(BOX.position.x - 40 if from_left else BOX.end.x + 40, randf_range(BOX.position.y + 15, BOX.end.y - 15))
			b["vel"] = Vector2(speed if from_left else -speed, 0)
		"bounce":
			b["kind"] = "bounce"
			b["pos"] = Vector2(BOX.end.x + 30, randf_range(BOX.position.y + 20, BOX.end.y - 20))
			b["vel"] = Vector2(-speed * 0.9, speed * (0.8 if randf() < 0.5 else -0.8))
		_:
			var a: float = randf() * TAU
			b["pos"] = BOX.get_center() + Vector2(cos(a), sin(a)) * 230.0
			b["vel"] = (soul - b["pos"]).normalized() * speed
	bullets.append(b)


func _draw_battle() -> void:
	var font: Font = ThemeDB.fallback_font
	canvas.draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.03, 0.06))
	for i in 16:
		var x: float = fmod(i * 97.0 + clock * 12.0, W)
		canvas.draw_line(Vector2(x, 0), Vector2(x - 120, H), Color(0.3, 0.1, 0.2, 0.15), 30)
	var mood: String = "sad" if resolve <= 0.0 else "laugh"
	var shake := Vector2(sin(clock * 60.0) * 6.0, 0) if hit_flash > 0.0 else Vector2.ZERO
	Art.draw_animal(canvas, species, Vector2(W * 0.5 - 10, 250) + shake, 5.0, 1.0, clock, mood, false)
	canvas.draw_string(font, Vector2(0, 40), nickname.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, W, 26, Color(1, 0.85, 0.5))
	var rr := Rect2(W * 0.5 - 90, 52, 180, 10)
	canvas.draw_rect(rr, Color(0.15, 0.1, 0.1))
	canvas.draw_rect(Rect2(rr.position, Vector2(rr.size.x * maxf(0.0, resolve) / MAX_RESOLVE, rr.size.y)), Color(0.95, 0.75, 0.3))

	var box: Rect2 = BOX
	if state != "dodge":
		box = Rect2(176, 300, 800, 160)
	canvas.draw_rect(box, Color(0, 0, 0))
	canvas.draw_rect(box, Color(1, 1, 1), false, 4.0)
	match state:
		"message", "menu", "wait":
			var shown: String = message.left(int(message_shown))
			canvas.draw_multiline_string(font, box.position + Vector2(24, 44), shown, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 48, 24, 4, Color(1, 1, 1))
		"strike":
			var bar := Rect2(box.position + Vector2(60, 60), Vector2(box.size.x - 120, 40))
			canvas.draw_rect(bar, Color(0.15, 0.15, 0.2))
			canvas.draw_rect(Rect2(bar.get_center() - Vector2(30, 20), Vector2(60, 40)), Color(0.9, 0.7, 0.2, 0.6))
			canvas.draw_rect(Rect2(bar.get_center() - Vector2(8, 20), Vector2(16, 40)), Color(1, 0.9, 0.4))
			canvas.draw_rect(bar, Color(1, 1, 1), false, 2.0)
			var cx: float = bar.position.x + bar.size.x * strike_x
			canvas.draw_rect(Rect2(cx - 3, bar.position.y - 8, 6, bar.size.y + 16), Color(1, 1, 1))
			canvas.draw_string(font, box.position + Vector2(0, 140), "Press E when the line is in the middle.", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 18, Color(0.8, 0.8, 0.8))
		"dodge":
			for b in bullets:
				canvas.draw_string(font, b["pos"] + Vector2(-b["w"] * 0.5, 7), b["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.4, 0.45))
			if invuln <= 0.0 or fmod(clock, 0.16) < 0.08:
				Art.fig_leaf(canvas, soul + Vector2(0, 7), 9.0, -PI * 0.5)
	var items_y: float = 500.0
	for i in menu_items.size():
		var r := Rect2(236 + i * 240, items_y, 200, 52)
		var sel: bool = state == "menu" and i == menu_index
		var col := Color(1.0, 0.8, 0.3) if sel else Color(0.7, 0.55, 0.3)
		canvas.draw_rect(r, Color(0, 0, 0))
		canvas.draw_rect(r, col, false, 3.0)
		canvas.draw_string(font, r.position + Vector2(0, 34), menu_items[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, col)
	canvas.draw_string(font, Vector2(236, 596), "SHAME", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.9))
	var sr := Rect2(310, 580, 300, 20)
	canvas.draw_rect(sr, Color(0.1, 0.05, 0.08))
	canvas.draw_rect(Rect2(sr.position, Vector2(sr.size.x * Game.shame / 100.0, sr.size.y)), Color(0.85, 0.2, 0.3))
	canvas.draw_rect(sr, Color(1, 1, 1), false, 2.0)
	if state == "menu":
		canvas.draw_string(font, Vector2(640, 596), "A / D to choose, E to confirm", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.7, 0.7))
	elif state == "dodge":
		canvas.draw_string(font, Vector2(640, 596), "Move the leaf. Dodge the laughter.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.7, 0.7))
