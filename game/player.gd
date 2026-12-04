extends Node2D

const Art = preload("res://game/art.gd")

const SPEED := 210.0

var world: Node
var who: String = "adam"
var dress: String = "fern"
var facing: Vector2 = Vector2.DOWN
var moving: bool = false
var clock: float = 0.0
var hidden_alpha: float = 1.0
var scripted: bool = false
var scripted_moving: bool = false


func _process(delta: float) -> void:
	clock += delta
	moving = scripted_moving
	if not scripted and Game.can_act():
		var dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir != Vector2.ZERO:
			facing = dir.normalized()
			moving = true
			_try_move(Vector2(dir.x, 0) * SPEED * delta)
			_try_move(Vector2(0, dir.y) * SPEED * delta)
	modulate.a = hidden_alpha
	queue_redraw()


func _try_move(step: Vector2) -> void:
	var next: Vector2 = position + step
	if not world.blocked(feet_rect(next)):
		position = next


func feet_rect(at: Vector2) -> Rect2:
	return Rect2(at + Vector2(-10, -6), Vector2(20, 10))


func walk_to(target: Vector2, duration: float) -> void:
	scripted = true
	if target != position:
		facing = (target - position).normalized()
	scripted_moving = true
	var tw := create_tween()
	tw.tween_property(self, "position", target, duration)
	await tw.finished
	scripted_moving = false
	scripted = false


func _draw() -> void:
	Art.draw_person(self, Vector2.ZERO, 1.15, who, dress, clock, moving, facing)
