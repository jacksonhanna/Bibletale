extends Node2D

const Art = preload("res://game/art.gd")
const PlayerScript = preload("res://game/player.gd")
const Battle = preload("res://game/battle.gd")
const ANIMAL_SCENES := {
	"horse": preload("res://game/animals/horse.tscn"),
	"sheep": preload("res://game/animals/sheep.tscn"),
	"rabbit": preload("res://game/animals/rabbit.tscn"),
	"monkey": preload("res://game/animals/monkey.tscn"),
	"parrot": preload("res://game/animals/parrot.tscn"),
	"lion": preload("res://game/animals/lion.tscn"),
	"elephant": preload("res://game/animals/elephant.tscn"),
}

const W := 1152.0
const H := 648.0
const EDGE := 40.0
const GAP_Y := Vector2(264, 384)
const GAP_X := Vector2(516, 636)

const GLADE := Vector2i(1, 1)
const NORTH := Vector2i(1, 0)
const EAST := Vector2i(2, 1)
const WEST := Vector2i(0, 1)
const SOUTH := Vector2i(1, 2)
const GOD_POS := Vector2(576, 230)
const FALLEN_TINT := Color(0.74, 0.66, 0.80)

var room: Vector2i = GLADE
var def: Dictionary = {}
var solids: Array[Rect2] = []
var entities: Node2D
var overlay: Node2D
var player: Node2D
var eve: Node2D
var animals: Array = []
var tint: CanvasModulate
var clock: float = 0.0
var grace: float = 0.0
var entry_pos: Vector2
var transitioning: bool = false
var prompt_target: Variant = null
var serpent_visible: bool = false
var fruit_taken: bool = false
var fruit_visible: bool = false
var fruit_pos: Vector2 = Vector2.ZERO

var hud: CanvasLayer
var title_label: Label
var objective_label: Label
var shame_bar: Control
var fade: ColorRect
var flash: ColorRect
var laugh_labels: Array[Label] = []


func _ready() -> void:
	tint = CanvasModulate.new()
	tint.color = FALLEN_TINT if Game.phase == "fall" else Color.WHITE
	add_child(tint)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	overlay = Node2D.new()
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	player = PlayerScript.new()
	player.world = self
	entities.add_child(player)
	eve = PlayerScript.new()
	eve.world = self
	eve.who = "eve"
	eve.scripted = true
	eve.visible = false
	entities.add_child(eve)
	_build_hud()
	if Game.phase == "fall":
		player.dress = "fig"
		eve.dress = "fig"
	var start_room: Vector2i = GLADE
	var start_pos := Vector2(576, 440)
	if Game.phase == "fall":
		start_room = NORTH
		start_pos = Vector2(600, 400)
	if Game.debug_args.has("room"):
		var parts: PackedStringArray = String(Game.debug_args["room"]).split(",")
		start_room = Vector2i(int(parts[0]), int(parts[1]))
		start_pos = Vector2(W - 70, 324) if start_room == WEST else Vector2(576, 330)
	_load_room(start_room, start_pos)
	_begin.call_deferred()


func _begin() -> void:
	match Game.phase:
		"garden":
			await _opening()
		"eve":
			_set_objective("Find Eve among the trees in the north.")
			if room == NORTH:
				await _climax()
		"fall":
			_set_objective("Hide in the thicket of the western wood. Stay out of the animals' sight.")
	if Game.debug("battle") and not animals.is_empty():
		await begin_battle(animals[0])
		print("BIBLETALE_BATTLE_DONE shame=%d defeated=%s" % [Game.shame, Game.defeated])
		get_tree().quit()
	elif Game.debug("auto"):
		_auto_play()


# ---------------------------------------------------------------- rooms

func _room_def(id: Vector2i) -> Dictionary:
	match id:
		GLADE:
			return {
				"title": "The Glade",
				"ground": Color(0.36, 0.62, 0.28),
				"trees": [[130, 160, "oak"], [1020, 160, "oak"], [140, 580, "fig"], [1010, 580, "oak"]],
				"bushes": [Rect2(470, 110, 120, 64), Rect2(300, 250, 110, 64), Rect2(90, 300, 120, 80), Rect2(760, 300, 110, 64), Rect2(470, 480, 120, 64)],
				"water": [Rect2(860, 470, 140, 70)],
				"path": true,
			}
		NORTH:
			return {
				"title": "The Middle of the Garden",
				"ground": Color(0.33, 0.58, 0.30),
				"trees": [[360, 260, "life"], [760, 250, "knowledge"], [120, 140, "oak"], [1030, 150, "oak"]],
				"bushes": [Rect2(160, 420, 120, 70), Rect2(540, 360, 120, 70), Rect2(880, 430, 120, 70), Rect2(370, 520, 110, 60)],
				"water": [],
			}
		EAST:
			return {
				"title": "The Eastern Meadow",
				"ground": Color(0.42, 0.66, 0.30),
				"trees": [[300, 210, "fig"], [860, 190, "fig"], [720, 540, "fig"], [1010, 420, "oak"]],
				"bushes": [Rect2(480, 140, 120, 64), Rect2(180, 450, 120, 70), Rect2(880, 270, 100, 60)],
				"water": [],
				"flowers": 90,
			}
		WEST:
			return {
				"title": "The Western Wood",
				"ground": Color(0.27, 0.50, 0.24),
				"trees": [[300, 140, "oak"], [500, 120, "oak"], [860, 130, "oak"], [1000, 520, "oak"], [560, 580, "oak"], [270, 570, "oak"], [960, 200, "oak"]],
				"bushes": [Rect2(860, 270, 110, 80), Rect2(520, 270, 120, 80), Rect2(560, 430, 100, 60)],
				"water": [],
				"thicket": Rect2(46, 220, 180, 210),
			}
		SOUTH:
			return {
				"title": "The River",
				"ground": Color(0.38, 0.62, 0.30),
				"trees": [[160, 200, "oak"], [990, 210, "oak"], [600, 170, "fig"]],
				"bushes": [Rect2(300, 300, 110, 60), Rect2(760, 320, 110, 60)],
				"water": [Rect2(EDGE, 440, W - EDGE * 2.0, 120)],
				"river": true,
			}
	return {}


func _animal_layout(id: Vector2i) -> Array:
	if Game.phase == "fall":
		match id:
			NORTH:
				return [
					["parrot", Vector2(240, 520), [Vector2(240, 520), Vector2(920, 520)], []],
					["rabbit", Vector2(720, 560), [], [PI, PI * 0.5, 0.0, -PI * 0.5]],
				]
			GLADE:
				return [
					["horse", Vector2(300, 200), [Vector2(300, 200), Vector2(860, 200), Vector2(860, 450), Vector2(300, 450)], []],
					["sheep", Vector2(600, 330), [], [PI, -PI * 0.5, 0.0, PI * 0.5]],
					["lion", Vector2(250, 140), [Vector2(250, 140), Vector2(250, 540)], []],
				]
			WEST:
				return [
					["monkey", Vector2(740, 120), [Vector2(740, 120), Vector2(740, 560)], []],
					["elephant", Vector2(360, 170), [Vector2(360, 170), Vector2(360, 520)], []],
				]
		return []
	match id:
		GLADE:
			return [["horse", Vector2(800, 400), [], []], ["sheep", Vector2(340, 420), [], []]]
		EAST:
			return [["rabbit", Vector2(620, 340), [], []]]
		WEST:
			return [["monkey", Vector2(640, 380), [], []], ["parrot", Vector2(420, 220), [], []]]
		SOUTH:
			return [["lion", Vector2(450, 330), [], []], ["elephant", Vector2(820, 320), [], []]]
	return []


func _exits(id: Vector2i) -> Dictionary:
	return {
		"n": _room_def(id + Vector2i(0, -1)).size() > 0,
		"s": _room_def(id + Vector2i(0, 1)).size() > 0,
		"w": _room_def(id + Vector2i(-1, 0)).size() > 0,
		"e": _room_def(id + Vector2i(1, 0)).size() > 0,
	}


func _load_room(id: Vector2i, pos: Vector2) -> void:
	room = id
	def = _room_def(id)
	solids.clear()
	var ex: Dictionary = _exits(id)
	_edge(ex["n"], true, 0.0)
	_edge(ex["s"], true, H - EDGE)
	_edge(ex["w"], false, 0.0)
	_edge(ex["e"], false, W - EDGE)
	for t in def["trees"]:
		solids.append(Rect2(float(t[0]) - 12, float(t[1]) - 10, 24, 14))
	for w in def["water"]:
		solids.append(w)
	for a in animals:
		a.queue_free()
	animals.clear()
	for spec in _animal_layout(id):
		var species: String = spec[0]
		var animal_pos: Vector2 = spec[1]
		var patrol: Array = spec[2]
		var angles: Array = spec[3]
		var animal_scene: PackedScene = ANIMAL_SCENES[species]
		var a: Node2D = animal_scene.instantiate()
		a.species = species
		a.position = animal_pos
		entities.add_child(a)
		a.setup(self, Game.phase == "fall", animal_pos, patrol, angles)
		animals.append(a)
	player.position = pos
	entry_pos = pos
	grace = 1.2
	eve.visible = Game.phase == "fall" and id == WEST
	if eve.visible:
		eve.position = Vector2(136, 262)
		eve.facing = Vector2.DOWN
	title_label.text = def["title"]
	title_label.modulate.a = 1.0
	create_tween().tween_property(title_label, "modulate:a", 0.0, 2.5).set_delay(1.5)
	queue_redraw()


func _edge(open: bool, horizontal: bool, at: float) -> void:
	if horizontal:
		if open:
			solids.append(Rect2(0, at, GAP_X.x, EDGE))
			solids.append(Rect2(GAP_X.y, at, W - GAP_X.y, EDGE))
		else:
			solids.append(Rect2(0, at, W, EDGE))
	else:
		if open:
			solids.append(Rect2(at, 0, EDGE, GAP_Y.x))
			solids.append(Rect2(at, GAP_Y.y, EDGE, H - GAP_Y.y))
		else:
			solids.append(Rect2(at, 0, EDGE, H))


func blocked(r: Rect2) -> bool:
	for s in solids:
		if s.intersects(r):
			return true
	return false


func player_hidden() -> bool:
	var feet: Vector2 = player.position + Vector2(0, -4)
	for b in def.get("bushes", []):
		if b.grow(-6).has_point(feet):
			return true
	if def.has("thicket") and def["thicket"].has_point(feet):
		return true
	return false


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	clock += delta
	grace = maxf(0.0, grace - delta)
	queue_redraw()
	overlay.queue_redraw()
	shame_bar.queue_redraw()
	shame_bar.visible = Game.phase == "fall"
	var hidden: bool = player_hidden()
	player.hidden_alpha = 0.55 if hidden else 1.0
	if transitioning or not Game.can_act():
		prompt_target = null
		return
	if Game.phase == "fall":
		if hidden and not _anyone_chasing():
			Game.add_shame(-4.0 * delta)
		if Game.shame >= 100.0:
			_overwhelmed()
			return
		if room == WEST and def["thicket"].has_point(player.position):
			_reach_thicket()
			return
	_check_exits()
	_check_interact()


func _anyone_chasing() -> bool:
	for a in animals:
		if a.state in ["alert", "chase"]:
			return true
	return false


func _check_exits() -> void:
	var p: Vector2 = player.position
	var ex: Dictionary = _exits(room)
	if p.x < 8 and ex["w"]:
		_go_room(room + Vector2i(-1, 0), Vector2(W - 30, p.y))
	elif p.x > W - 8 and ex["e"]:
		_go_room(room + Vector2i(1, 0), Vector2(30, p.y))
	elif p.y < 14 and ex["n"]:
		_go_room(room + Vector2i(0, -1), Vector2(p.x, H - 22))
	elif p.y > H - 4 and ex["s"]:
		_go_room(room + Vector2i(0, 1), Vector2(p.x, 48))


func _go_room(id: Vector2i, pos: Vector2) -> void:
	transitioning = true
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.18)
	await tw.finished
	_load_room(id, pos)
	tw = create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.25)
	await tw.finished
	transitioning = false
	if Game.phase == "eve" and id == NORTH:
		await _climax()


func _check_interact() -> void:
	prompt_target = null
	if Game.phase == "fall":
		return
	var best_d: float = 70.0
	for a in animals:
		var d: float = a.position.distance_to(player.position)
		if d < best_d:
			best_d = d
			prompt_target = a
	if room == GLADE and GOD_POS.distance_to(player.position + Vector2(0, -30)) < 110:
		prompt_target = "god"
	if prompt_target != null and Input.is_action_just_pressed("interact"):
		_interact(prompt_target)


func _interact(target: Variant) -> void:
	Game.cutscene = true
	if target is String:
		await _talk_to_god()
	else:
		await target.interact()
	Game.cutscene = false
	if Game.phase == "garden" and Game.all_named():
		await _create_eve()


func on_named(_species: String) -> void:
	_update_naming_objective()


func _update_naming_objective() -> void:
	_set_objective("Name the animals of the garden (%d/%d). Look north, south, east and west." % [Game.named_count(), Game.SPECIES_ORDER.size()])


func on_spotted(animal: Node2D) -> void:
	Game.add_shame(8.0)
	flash.color = Color(1.0, 0.2, 0.2, 0.35)
	create_tween().tween_property(flash, "color:a", 0.0, 0.5)
	if animal.species == "monkey" or animal.species == "horse":
		_distant_laugh(animal.species)


func begin_battle(animal: Node2D) -> void:
	if Game.in_battle:
		return
	Game.in_battle = true
	var b: CanvasLayer = Battle.new()
	b.species = animal.species
	add_child(b)
	var result: String = await b.finished
	b.queue_free()
	Game.in_battle = false
	match result:
		"won":
			animal.defeat()
		"ran":
			animal.stun(5.0)
			var away: Vector2 = (player.position - animal.position).normalized()
			if away == Vector2.ZERO:
				away = Vector2.DOWN
			var dest: Vector2 = player.position + away * 70.0
			if not blocked(player.feet_rect(dest)):
				player.position = dest
		"lost":
			await _overwhelmed()


func _overwhelmed() -> void:
	Game.cutscene = true
	await Dialogue.say("The laughter is all Adam can hear. He covers his face and stumbles back the way he came.")
	Game.set_shame(45.0)
	player.position = entry_pos
	for a in animals:
		a.reset_to_start()
	grace = 1.5
	Game.cutscene = false


# ---------------------------------------------------------------- story

func _opening() -> void:
	Game.cutscene = true
	await Dialogue.say("Adam opens his eyes. Everything is green, and warm, and new.")
	await Dialogue.say("The LORD God took the man, and put him into the garden of Eden to cultivate it and to keep it.")
	await Dialogue.say("You may freely eat of every tree of the garden.", "The LORD God", "god")
	await Dialogue.say("But you shall not eat of the tree of the knowledge of good and evil. It stands in the middle of the garden, to the north. In the day that you eat of it, you will surely die.", "The LORD God", "god")
	await Dialogue.say("Out of the ground I have formed every animal of the field and every bird of the sky. They will come to you. Whatever you call each living creature, that will be its name.", "The LORD God", "god")
	await Dialogue.say("Walk with WASD or the arrow keys. Walk up to a creature and press E.")
	_update_naming_objective()
	Game.cutscene = false


func _talk_to_god() -> void:
	if Game.phase == "garden":
		var left: int = Game.SPECIES_ORDER.size() - Game.named_count()
		await Dialogue.say("%d of the living creatures still wait for names, Adam. Some are in the meadow to the east, some in the wood to the west, some by the river to the south." % left, "The LORD God", "god")
	else:
		await Dialogue.say("Eve has gone to see the trees in the middle of the garden. Remember what I told you about the tree of the knowledge of good and evil.", "The LORD God", "god")


func _create_eve() -> void:
	Game.cutscene = true
	await Dialogue.say("The man gave names to all the livestock, to the birds of the sky, and to every animal of the field.")
	await Dialogue.say("But for the man there was not found a helper comparable to him.")
	if room != GLADE:
		await _fade_to(1.0, 0.5)
		_load_room(GLADE, Vector2(540, 440))
		await _fade_to(0.0, 0.5)
	await Dialogue.say("It is not good for the man to be alone. I will make him a helper comparable to him.", "The LORD God", "god")
	await Dialogue.say("The LORD God caused a deep sleep to fall on the man, and he slept.")
	await _fade_to(1.0, 1.2)
	eve.visible = true
	eve.dress = "fern"
	eve.position = player.position + Vector2(70, 0)
	eve.facing = Vector2.LEFT
	player.facing = Vector2.RIGHT
	await get_tree().create_timer(0.6).timeout
	await _fade_to(0.0, 1.2)
	await Dialogue.say("He took one of the man's ribs, and closed up the flesh. He made a woman from the rib, and brought her to the man.")
	await Dialogue.say("This is now bone of my bones, and flesh of my flesh! She will be called \"woman,\" because she was taken out of man.", "Adam", "adam")
	await Dialogue.say("The man and his wife were both naked, and they were not ashamed.")
	await Dialogue.say("Adam! Everything here is so alive. You named all of them? Show me later. First I want to see the trees in the middle of the garden.", "Eve", "eve")
	await eve.walk_to(Vector2(576, 30), 1.6)
	eve.visible = false
	Game.phase = "eve"
	_set_objective("Find Eve among the trees in the north.")
	Game.cutscene = false


func _climax() -> void:
	Game.cutscene = true
	var tree_top := Vector2(760, 184)
	eve.visible = true
	eve.position = Vector2(705, 330)
	eve.facing = Vector2.RIGHT
	serpent_visible = true
	await player.walk_to(Vector2(630, 335), 1.4)
	player.facing = Vector2.RIGHT
	await Dialogue.say("Now the serpent was more subtle than any animal of the field which the LORD God had made.")
	await Dialogue.say("Has God really said, \"You shall not eat of any tree of the garden\"?", "The serpent", "serpent")
	await Dialogue.say("We may eat fruit from the trees of the garden. But not from this one. God said, \"You shall not eat of it, and you shall not touch it, lest you die.\"", "Eve", "eve")
	await Dialogue.say("You won't really die. God knows that in the day you eat it, your eyes will be opened, and you will be like God, knowing good and evil.", "The serpent", "serpent")
	await Dialogue.say("The woman saw that the tree was good for food, and a delight to the eyes, and to be desired to make one wise.")
	fruit_taken = true
	fruit_visible = true
	fruit_pos = tree_top + Vector2(26, 10)
	var tw := create_tween()
	tw.tween_property(self, "fruit_pos", eve.position + Vector2(10, -30), 1.0)
	await tw.finished
	await Dialogue.say("She took some of its fruit, and ate.")
	var react: int = await Dialogue.choose("Adam watches her eat. What does he say?", ["Eve... what have you done?", "(Say nothing.)", "Is it... good?"], "Adam", "adam")
	match react:
		0:
			await Dialogue.say("Nothing happened, Adam. Look at me. I'm still here.", "Eve", "eve")
		1:
			await Dialogue.say("Say something, Adam. You were standing right here the whole time.", "Eve", "eve")
		2:
			await Dialogue.say("It's better than anything. Better than anything He gave us.", "Eve", "eve")
	await Dialogue.say("Take it. Eat with me.", "Eve", "eve")
	var refusals: Array = [
		["He told me not to. He told me before you were even made.", "And He told me through you. Maybe you heard Him wrong.", "Eve", "eve"],
		["I...", "She holds the fruit out to you. The serpent watches without blinking.", "", ""],
	]
	var took: bool = false
	for r in refusals:
		var pick: int = await Dialogue.choose("Eve holds the fruit out to Adam.", ["Take the fruit.", "Step back."], "", "")
		if pick == 0:
			took = true
			break
		await Dialogue.say(r[0], "Adam", "adam")
		await Dialogue.say(r[1], r[2], r[3])
	if not took:
		await Dialogue.choose("Eve holds the fruit out to Adam. He reaches for it.", ["Take the fruit."], "", "")
	tw = create_tween()
	tw.tween_property(self, "fruit_pos", player.position + Vector2(12, -30), 0.6)
	await tw.finished
	await Dialogue.say("She gave some to her husband, who was with her, and he ate it.")
	fruit_visible = false
	flash.color = Color(1, 1, 1, 1)
	create_tween().tween_property(flash, "color:a", 0.0, 1.6)
	create_tween().tween_property(tint, "color", FALLEN_TINT, 2.0)
	await get_tree().create_timer(1.0).timeout
	await Dialogue.say("Then the eyes of both of them were opened, and they knew that they were naked.")
	await Dialogue.say("Eve, don't look at me. Don't look at me.", "Adam", "adam_fallen")
	await _fade_to(1.0, 0.6)
	player.dress = "fig"
	eve.dress = "fig"
	player.position = Vector2(600, 400)
	await _fade_to(0.0, 0.6)
	await Dialogue.say("They sewed fig leaves together, and made coverings for themselves.")
	_distant_laugh("monkey")
	await Dialogue.say("Somewhere in the trees, {monkey} the monkey begins to laugh. Then {horse} the horse joins in.")
	_distant_laugh("horse")
	await Dialogue.say("They can see us. All of them. The ones you named.", "Eve", "eve_fallen")
	await Dialogue.say("The thicket in the western wood. Hide there. Go around the animals. Don't let them see you.", "Eve", "eve_fallen")
	serpent_visible = false
	await eve.walk_to(Vector2(576, H + 30), 1.4)
	eve.visible = false
	Game.phase = "fall"
	Game.set_shame(25.0)
	_load_room(NORTH, player.position)
	grace = 2.0
	_set_objective("Hide in the thicket of the western wood. Stay out of the animals' sight.")
	await Dialogue.say("Animals see only the way they face. Stay out of their sight cones. Bushes hide you, and calm your shame.")
	Game.cutscene = false


func _reach_thicket() -> void:
	Game.cutscene = true
	await Dialogue.say("Adam pushes deep into the thicket. Eve is already there, curled up in the dark leaves.")
	await _fade_to(1.0, 1.0)
	Game.request_phase("ending")


func _distant_laugh(species: String) -> void:
	var l := Label.new()
	l.text = Game.SPECIES[species]["laugh"]
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0.3, 0.0, 0.0))
	l.add_theme_constant_override("outline_size", 6)
	l.position = Vector2(randf_range(60, 700), randf_range(80, 300))
	hud.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 40, 2.2)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 2.2)
	tw.tween_callback(l.queue_free)


func _fade_to(alpha: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, seconds)
	await tw.finished


func _set_objective(text: String) -> void:
	objective_label.text = text


func _auto_play() -> void:
	while Game.frozen():
		await get_tree().process_frame
	if Game.phase == "garden":
		for id in [GLADE, EAST, WEST, SOUTH]:
			_load_room(id, Vector2(576, 330))
			for a in animals.duplicate():
				await _interact(a)
		while Game.phase != "eve":
			await get_tree().process_frame
	if Game.phase == "eve":
		await _go_room(NORTH, Vector2(576, H - 40))
	if Game.phase == "fall":
		await _go_room(WEST, Vector2(W - 60, 324))
		player.position = def["thicket"].get_center()


# ---------------------------------------------------------------- drawing

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	title_label = Label.new()
	title_label.position = Vector2(20, 12)
	title_label.add_theme_font_size_override("font_size", 26)
	title_label.add_theme_color_override("font_outline_color", Color.BLACK)
	title_label.add_theme_constant_override("outline_size", 6)
	hud.add_child(title_label)
	objective_label = Label.new()
	objective_label.position = Vector2(20, 606)
	objective_label.size = Vector2(800, 30)
	objective_label.add_theme_font_size_override("font_size", 18)
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	objective_label.add_theme_color_override("font_outline_color", Color.BLACK)
	objective_label.add_theme_constant_override("outline_size", 6)
	hud.add_child(objective_label)
	shame_bar = Control.new()
	shame_bar.position = Vector2(W - 270, 14)
	shame_bar.size = Vector2(250, 40)
	shame_bar.draw.connect(_draw_shame_bar)
	hud.add_child(shame_bar)
	flash = ColorRect.new()
	flash.size = Vector2(W, H)
	flash.color = Color(1, 0, 0, 0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	var top := CanvasLayer.new()
	top.layer = 30
	add_child(top)
	fade = ColorRect.new()
	fade.size = Vector2(W, H)
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fade)


func _draw_shame_bar() -> void:
	var font: Font = ThemeDB.fallback_font
	shame_bar.draw_string(font, Vector2(0, 22), "SHAME", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.9))
	var r := Rect2(70, 6, 170, 22)
	shame_bar.draw_rect(r, Color(0.1, 0.05, 0.08))
	shame_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * Game.shame / 100.0, r.size.y)), Color(0.85, 0.2, 0.3))
	shame_bar.draw_rect(r, Color(1, 1, 1), false, 2.0)


func _draw() -> void:
	if def.is_empty():
		return
	var ground: Color = def["ground"]
	draw_rect(Rect2(0, 0, W, H), ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room)
	for i in 160:
		var gp := Vector2(rng.randf_range(0, W), rng.randf_range(0, H))
		draw_line(gp, gp + Vector2(-2, -7), ground.darkened(0.15), 2.0)
		draw_line(gp + Vector2(3, 0), gp + Vector2(4, -8), ground.lightened(0.1), 2.0)
	var flowers: int = def.get("flowers", 30)
	for i in flowers:
		var fp := Vector2(rng.randf_range(50, W - 50), rng.randf_range(50, H - 50))
		var fc: Color = [Color(1, 0.8, 0.9), Color(1, 1, 0.6), Color(0.8, 0.8, 1.0), Color(1, 1, 1)][i % 4]
		draw_circle(fp, 3.0, fc)
		draw_circle(fp, 1.2, Color(1, 0.8, 0.2))
	var ex: Dictionary = _exits(room)
	var path_col: Color = ground.lerp(Color(0.75, 0.65, 0.45), 0.55)
	if ex["n"]:
		draw_rect(Rect2(GAP_X.x + 20, 0, GAP_X.y - GAP_X.x - 40, H * 0.5), path_col)
	if ex["s"]:
		draw_rect(Rect2(GAP_X.x + 20, H * 0.5, GAP_X.y - GAP_X.x - 40, H * 0.5), path_col)
	if ex["w"]:
		draw_rect(Rect2(0, GAP_Y.x + 20, W * 0.5, GAP_Y.y - GAP_Y.x - 40), path_col)
	if ex["e"]:
		draw_rect(Rect2(W * 0.5, GAP_Y.x + 20, W * 0.5, GAP_Y.y - GAP_Y.x - 40), path_col)
	draw_circle(Vector2(W * 0.5, H * 0.5), 60, path_col)
	for w in def["water"]:
		draw_rect(w, Color(0.20, 0.45, 0.78))
		for row in int(w.size.y / 18.0):
			var y: float = w.position.y + 10 + row * 18
			var pts := PackedVector2Array()
			for i in 30:
				var x: float = w.position.x + w.size.x * i / 29.0
				pts.append(Vector2(x, y + sin(x * 0.04 + clock * 2.0 + row) * 2.5))
			draw_polyline(pts, Color(1, 1, 1, 0.25), 2.0)
	if def.has("thicket"):
		draw_rect(def["thicket"].grow(10), Color(0.05, 0.18, 0.08))
	for t in def["trees"]:
		Art.tree_trunk(self, Vector2(float(t[0]), float(t[1])), 1.0, t[2])
	if room == GLADE and Game.phase != "fall":
		Art.glory(self, GOD_POS, 1.0, clock, 0.9)


func _draw_ambient_life() -> void:
	var seed_base: int = room.x * 7 + room.y * 13
	for i in 9:
		var k: float = float(seed_base + i)
		var c := Vector2(fmod(k * 173.0, W - 200) + 100, fmod(k * 97.0, H - 220) + 90)
		var p: Vector2 = c + Vector2(cos(clock * 0.7 + k) * 60.0, sin(clock * 1.1 + k * 2.0) * 30.0)
		var flap: float = absf(sin(clock * 14.0 + k)) * 5.0 + 1.0
		var col: Color = [Color(1.0, 0.85, 0.3), Color(0.95, 0.55, 0.85), Color(0.6, 0.8, 1.0)][i % 3]
		Art.ellipse(overlay, p + Vector2(-3, 0), flap, 4.0, col)
		Art.ellipse(overlay, p + Vector2(3, 0), flap, 4.0, col)
	for i in 4:
		var k2: float = float(seed_base + i * 3)
		var x: float = fmod(clock * (50.0 + i * 12.0) + k2 * 211.0, W + 100) - 50
		var y: float = 70.0 + fmod(k2 * 53.0, 160.0) + sin(clock * 2.0 + k2) * 10.0
		var wing: float = sin(clock * 9.0 + k2) * 5.0
		overlay.draw_polyline(PackedVector2Array([Vector2(x - 8, y - wing), Vector2(x, y), Vector2(x + 8, y - wing)]), Color(0.15, 0.12, 0.1), 2.0)


func _draw_hedges() -> void:
	for s in solids:
		if s.size.x >= EDGE - 0.5 and s.size.y >= EDGE - 0.5 and (s.position.x <= 0.5 or s.position.y <= 0.5 or s.end.x >= W - 0.5 or s.end.y >= H - 0.5):
			Art.bush(overlay, s.grow(6), clock, 1.0, Color(0.8, 0.85, 0.8))


func _draw_overlay() -> void:
	if def.is_empty():
		return
	var hidden_feet: Vector2 = player.position + Vector2(0, -4)
	for b in def["bushes"]:
		var alpha: float = 0.72 if b.grow(-6).has_point(hidden_feet) else 1.0
		Art.bush(overlay, b, clock, alpha, Color.WHITE)
	if def.has("thicket"):
		var inside: bool = def["thicket"].has_point(hidden_feet)
		Art.bush(overlay, def["thicket"], clock, 0.75 if inside else 1.0, Color(0.7, 0.8, 0.7))
	for t in def["trees"]:
		Art.tree_canopy(overlay, Vector2(float(t[0]), float(t[1])), 1.0, t[2], clock, fruit_taken and t[2] == "knowledge")
	if serpent_visible:
		Art.draw_serpent(overlay, Vector2(790, 236), 2.2, clock, -1.0)
	if fruit_visible:
		overlay.draw_circle(fruit_pos, 6.0, Color(0.8, 0.08, 0.1))
		overlay.draw_line(fruit_pos + Vector2(0, -6), fruit_pos + Vector2(1, -9), Color(0.3, 0.2, 0.1), 1.5)
	_draw_hedges()
	if Game.phase != "fall":
		_draw_ambient_life()
	if prompt_target != null and Game.can_act():
		var at: Vector2 = GOD_POS + Vector2(0, -70) if prompt_target is String else prompt_target.position + Vector2(0, -70)
		overlay.draw_rect(Rect2(at - Vector2(16, 14), Vector2(32, 26)), Color(0, 0, 0, 0.75))
		overlay.draw_rect(Rect2(at - Vector2(16, 14), Vector2(32, 26)), Color(1, 1, 1), false, 2.0)
		overlay.draw_string(ThemeDB.fallback_font, at + Vector2(-6, 6), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
