extends Node2D

const VIEW_RANGE := 190.0
const VIEW_HALF := 0.55
const PATROL_SPEED := 70.0
const CHASE_SPEED := 150.0
const TOUCH_RANGE := 28.0

var world: Node
var species: String = ""
var hostile: bool = false
var home: Vector2
var patrol: Array = []
var sentry_angles: Array = []
var state: String = "idle"
var facing_angle: float = 0.0
var base_angle: float = 0.0
var target: Vector2
var timer: float = 0.0
var clock: float = 0.0
var wp: int = 0
var lose_timer: float = 0.0
var chase_timer: float = 0.0
var bubble: String = ""
var bubble_timer: float = 0.0
var moving: bool = false
var scale_art: float = 1.5
@onready var visual: Node2D = $Visual
@onready var overlay: Node2D = $AnimalOverlay


func setup(w: Node, sp: String, pos: Vector2, is_hostile: bool, points: Array, angles: Array) -> void:
	world = w
	species = sp
	position = pos
	home = pos
	target = pos
	hostile = is_hostile
	patrol = points
	sentry_angles = angles
	clock = randf() * 10.0
	if sp == "elephant":
		scale_art = 1.7
	elif sp == "rabbit" or sp == "parrot":
		scale_art = 1.4
	if not hostile:
		state = "idle"
	elif Game.defeated.has(sp):
		state = "defeated"
	else:
		state = "patrol"
		if not sentry_angles.is_empty():
			facing_angle = float(sentry_angles[0])
		elif patrol.size() >= 2:
			facing_angle = (patrol[1] - patrol[0]).angle()


func _process(delta: float) -> void:
	clock += delta
	bubble_timer -= delta
	moving = false
	if not Game.frozen():
		if hostile:
			_hostile(delta)
		else:
			_wander(delta)
	_sync_visuals()


func _wander(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		target = home + Vector2(randf_range(-45, 45), randf_range(-30, 30))
		timer = randf_range(2.0, 4.0)
	_move_toward(target, 32.0, delta)


func _move_toward(goal: Vector2, speed: float, delta: float) -> bool:
	var to: Vector2 = goal - position
	if to.length() < 3.0:
		return true
	var step: Vector2 = to.normalized() * minf(speed * delta, to.length())
	position += step
	facing_angle = to.angle()
	moving = true
	return false


func _hostile(delta: float) -> void:
	match state:
		"patrol":
			if patrol.size() >= 2:
				if _move_toward(patrol[wp], PATROL_SPEED, delta):
					state = "wait"
					timer = 1.4
					base_angle = facing_angle
			elif not sentry_angles.is_empty():
				timer -= delta
				if timer <= 0.0:
					wp = (wp + 1) % sentry_angles.size()
					facing_angle = float(sentry_angles[wp])
					timer = 1.9
		"wait":
			timer -= delta
			facing_angle = base_angle + sin((1.4 - timer) * 3.0) * 0.7
			if timer <= 0.0:
				wp = (wp + 1) % patrol.size()
				state = "patrol"
		"alert":
			timer -= delta
			if timer <= 0.0:
				state = "chase"
				chase_timer = 0.0
				lose_timer = 0.0
		"chase":
			var p: Vector2 = world.player.position
			_move_toward(p, CHASE_SPEED, delta)
			chase_timer += delta
			lose_timer = lose_timer + delta if world.player_hidden() else 0.0
			if position.distance_to(p) < TOUCH_RANGE:
				world.begin_battle(self)
			elif lose_timer > 1.0 or chase_timer > 4.5:
				state = "return"
				say("Hmph.", 1.2)
		"return":
			if _move_toward(_post(), PATROL_SPEED, delta):
				state = "patrol"
		"stunned":
			timer -= delta
			if timer <= 0.0:
				state = "return"
	if state in ["patrol", "wait", "return"] and can_see_player():
		_spotted()


func _post() -> Vector2:
	if patrol.size() >= 2:
		return patrol[wp]
	return home


func can_see_player() -> bool:
	if world.grace > 0.0:
		return false
	var to: Vector2 = world.player.position - position
	var d: float = to.length()
	if d < 34.0 and not world.player_hidden():
		return true
	if d > VIEW_RANGE or world.player_hidden():
		return false
	return absf(wrapf(to.angle() - facing_angle, -PI, PI)) < VIEW_HALF


func _spotted() -> void:
	state = "alert"
	timer = 0.7
	say(Game.SPECIES[species]["laugh"], 2.2)
	world.on_spotted(self)


func stun(seconds: float) -> void:
	state = "stunned"
	timer = seconds
	say("...", seconds)


func defeat() -> void:
	state = "defeated"
	Game.defeated[species] = true
	say("...", 3.0)


func reset_to_start() -> void:
	position = home
	wp = 0
	if Game.defeated.has(species):
		state = "defeated"
	else:
		state = "patrol"


func say(text: String, seconds: float) -> void:
	bubble = text
	bubble_timer = seconds
	_sync_visuals()


func interact() -> void:
	var data: Dictionary = Game.SPECIES[species]
	if not Game.names.has(species):
		await Dialogue.say(data["intro"])
		var options: Array = data["names"].duplicate()
		options.append("Something else...")
		var pick: int = await Dialogue.choose("What will you call this creature?", options, "Adam", "adam")
		var chosen_name: String
		if pick == options.size() - 1:
			chosen_name = await Dialogue.ask_name("Type a name, then press Enter.", data["names"][0])
		else:
			chosen_name = options[pick]
		Game.names[species] = chosen_name
		await Dialogue.say(Game.fill(data["lines"][0], species), chosen_name, species)
		Game.talk_index[species] = 1
		world.on_named(species)
		return
	var lines: Array = data["lines"]
	var i: int = Game.talk_index.get(species, 1)
	if i >= lines.size():
		i = 1
	await Dialogue.say(Game.fill(lines[i], species), Game.name_of(species), species)
	Game.talk_index[species] = i + 1


func _mood() -> String:
	if not hostile:
		return "calm"
	match state:
		"alert", "chase":
			return "laugh"
		"defeated", "stunned":
			return "sad"
	return "hostile"


func _sync_visuals() -> void:
	visual.scale = Vector2(scale_art * (1.0 if cos(facing_angle) >= 0.0 else -1.0), scale_art)
	visual.position.y = sin(clock * 12.0) * 1.5 if moving else 0.0
	var cone: Polygon2D = overlay.get_node("VisionCone")
	cone.visible = hostile and state in ["patrol", "wait", "return", "alert", "chase"]
	cone.rotation = facing_angle
	cone.color = Color(1.0, 0.2, 0.2, 0.26) if state in ["alert", "chase"] else Color(1.0, 0.85, 0.3, 0.16)
	var name_label: Label = overlay.get_node("Name")
	name_label.text = Game.names.get(species, "?")
	name_label.visible = not hostile
	var speech: Node2D = overlay.get_node("Bubble")
	speech.visible = bubble_timer > 0.0 and bubble != ""
	(speech.get_node("Text") as Label).text = bubble
	var mood_label: Label = overlay.get_node("Mood")
	mood_label.text = "HA!" if _mood() == "laugh" else "..." if _mood() == "sad" else ""
	mood_label.visible = mood_label.text != ""
