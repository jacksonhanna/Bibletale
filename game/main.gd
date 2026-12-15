extends Node

const Intro: PackedScene = preload("res://game/intro.tscn")
const World: PackedScene = preload("res://game/world.tscn")
const Ending: PackedScene = preload("res://game/ending.tscn")

var current: Node
var frames: int = 0
var shot_frames: int = 120


func _ready() -> void:
	Game.phase_requested.connect(goto)
	if Game.debug_args.has("frames"):
		shot_frames = int(Game.debug_args["frames"])
	var start: String = Game.debug_args.get("phase", "intro")
	if start in ["eve", "fall", "ending"]:
		Game.ensure_default_names()
	if start == "fall":
		Game.set_shame(20.0)
	goto(start)
	if Game.debug_args.has("inputtest"):
		var tester: Node = load("res://game/input_test.gd").new()
		add_child(tester)


func goto(phase: String) -> void:
	if current:
		current.queue_free()
	Game.phase = phase
	Game.cutscene = false
	match phase:
		"intro":
			Game.reset_story()
			current = Intro.instantiate()
		"ending":
			current = Ending.instantiate()
		_:
			current = World.instantiate()
	add_child(current)


func _process(_delta: float) -> void:
	if not Game.debug_args.has("shot"):
		return
	frames += 1
	if frames == shot_frames:
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png(Game.debug_args["shot"])
		get_tree().quit()
