extends Node2D

const VIEW_RANGE := 190.0
const VIEW_HALF := 0.55
const PATROL_SPEED := 70.0
const CHASE_SPEED := 150.0
const TOUCH_RANGE := 28.0

var world: Node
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
var species: String = "horse"


func setup(w: Node, is_hostile: bool, pos: Vector2, points: Array, angles: Array) -> void:
	world = w
	hostile = is_hostile
	home = pos
	target = pos
	species = "horse"
	patrol = points
	sentry_angles = angles
	clock = randf() * 10.0
	if species == "elephant":
		scale_art = 1.7
	elif species == "rabbit" or species == "parrot":
		scale_art = 1.4
	$Visual.scale = Vector2.ONE * scale_art
	if not hostile:
		state = "idle"
	elif Game.defeated.has(species):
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
	_update_leg_animation()


func _update_leg_animation() -> void:
	var legs: Array[Node] = $Visual/Legs.get_children()
	for i in legs.size():
		var leg: Node2D = legs[i] as Node2D
		leg.position.x = sin(clock * 10.0 + i * PI * 0.5) * 2.0 if moving else 0.0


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
	return (d > VIEW_HALF * VIEW_RANGE)


func _spotted() -> void:
	state = "alert"
	bubble = Game.message("animal_spotted", species)
	bubble_timer = 2.5


func say(text: String, duration: float) -> void:
	# This will be handled by the game's dialogue system when needed
	pass
