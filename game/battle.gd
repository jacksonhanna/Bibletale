extends CanvasLayer

const BulletScene: PackedScene = preload("res://game/battle_bullet.tscn")

signal finished(result: String)
signal _step(value: int)

const W := 1152.0
const H := 648.0
const BOX := Rect2(406, 300, 340, 160)
const SOUL_SPEED := 190.0
const MAX_RESOLVE := 60.0

var species: String = ""
var nickname: String = ""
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
@onready var animal_area: Node2D = $Animal
@onready var nickname_label: Label = $Nickname
@onready var resolve_fill: ColorRect = $ResolveFill
@onready var box: Panel = $Box
@onready var dodge_box: Panel = $DodgeBox
@onready var message_label: Label = $Box/Message
@onready var strike_bar: ColorRect = $Box/StrikeBar
@onready var strike_hint: Label = $Box/StrikeHint
@onready var marker: ColorRect = $Box/StrikeBar/Marker
@onready var soul_visual: Node2D = $Soul
@onready var bullet_container: Node2D = $Bullets
@onready var instructions: Label = $Instructions
@onready var shame_fill: ColorRect = $ShameFill
@onready var mood_label: Label = $Mood
var bullet_labels: Array[Label] = []


func _ready() -> void:
	nickname = Game.name_of(species)
	nickname_label.text = nickname.to_upper()
	for animal in animal_area.get_children():
		animal.visible = animal.name == species
	for _i in 32:
		var bullet: Label = BulletScene.instantiate()
		bullet_container.add_child(bullet)
		bullet_labels.append(bullet)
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
	_sync_visuals()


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


func _sync_visuals() -> void:
	var is_dodging: bool = state == "dodge"
	box.visible = not is_dodging
	dodge_box.visible = is_dodging
	message_label.visible = state in ["message", "menu", "wait"]
	message_label.text = message
	message_label.visible_characters = int(message_shown) if state == "message" else -1
	strike_bar.visible = state == "strike"
	strike_hint.visible = state == "strike"
	marker.position.x = 680.0 * strike_x - 3.0
	resolve_fill.size.x = 180.0 * clampf(resolve / MAX_RESOLVE, 0.0, 1.0)
	shame_fill.size.x = 300.0 * Game.shame / 100.0
	soul_visual.visible = is_dodging and (invuln <= 0.0 or fmod(clock, 0.16) < 0.08)
	soul_visual.position = soul + Vector2(0, 7)
	var animal_shake: float = sin(clock * 60.0) * 6.0 if hit_flash > 0.0 else 0.0
	animal_area.position.x = W * 0.5 - 10.0 + animal_shake
	mood_label.text = "..." if resolve <= 0.0 else "HA!"
	instructions.text = "Move the leaf. Dodge the laughter." if is_dodging else "A / D to choose, E to confirm" if state == "menu" else ""
	$Menu/Strike/SelectedBorder.visible = state == "menu" and menu_index == 0
	$Menu/CallName/SelectedBorder.visible = state == "menu" and menu_index == 1
	$Menu/Run/SelectedBorder.visible = state == "menu" and menu_index == 2
	for i in bullet_labels.size():
		var label: Label = bullet_labels[i]
		label.visible = is_dodging and i < bullets.size()
		if not label.visible:
			continue
		var bullet: Dictionary = bullets[i]
		label.text = bullet["text"]
		label.position = bullet["pos"] + Vector2(-bullet["w"] * 0.5, -9)
		label.size.x = bullet["w"]
