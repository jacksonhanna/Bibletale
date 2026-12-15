extends Node2D

const BattleScene: PackedScene = preload("res://game/battle.tscn")
const AdamScene: PackedScene = preload("res://game/adam.tscn")
const EveScene: PackedScene = preload("res://game/eve.tscn")
const TreeScene: PackedScene = preload("res://game/tree.tscn")
const BushScene: PackedScene = preload("res://game/bush.tscn")
const LaughLabelScene: PackedScene = preload("res://game/laugh_label.tscn")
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
@onready var entities: Node2D = $Entities
@onready var props_back: Node2D = $PropsBack
@onready var props_front: Node2D = $PropsFront
@onready var room_background: Node2D = $RoomBackground
@onready var hud: CanvasLayer = $HUD
@onready var title_label: Label = $HUD/Title
@onready var objective_label: Label = $HUD/Objective
@onready var shame_bar: Control = $HUD/ShameBar
@onready var fade: ColorRect = $HUD/FadeLayer/Fade
@onready var flash: ColorRect = $HUD/Flash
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

var laugh_labels: Array[Label] = []


func _ready() -> void:
	tint = $PhaseTint
	tint.color = FALLEN_TINT if Game.phase == "fall" else Color.WHITE
	player = AdamScene.instantiate()
	player.world = self
	entities.add_child(player)
	eve = EveScene.instantiate()
	eve.world = self
	eve.scripted = true
	eve.visible = false
	entities.add_child(eve)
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
	for node in props_back.get_children():
		node.queue_free()
	for node in props_front.get_children():
		node.queue_free()
	for spec in _animal_layout(id):
		var species: String = spec[0]
		var animal_pos: Vector2 = spec[1]
		var patrol: Array = spec[2]
		var angles: Array = spec[3]
		var animal_scene: PackedScene = ANIMAL_SCENES[species]
		var a: Node2D = animal_scene.instantiate()
		a.position = animal_pos
		entities.add_child(a)
		a.setup(self, species, animal_pos, Game.phase == "fall", patrol, angles)
		animals.append(a)
	_sync_room_visuals(ex)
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


func _sync_room_visuals(exits: Dictionary) -> void:
	var ground: Color = def["ground"]
	(room_background.get_node("Ground") as Polygon2D).color = ground
	var path_color: Color = ground.lerp(Color(0.75, 0.65, 0.45), 0.55)
	for direction in ["North", "South", "West", "East"]:
		var enabled: bool = bool(exits[direction.to_lower().left(1)])
		var path: Polygon2D = room_background.get_node("Path" + direction)
		path.visible = enabled
		path.color = path_color
		var path_overlay: Polygon2D = room_background.get_node("PathOverlay" + direction)
		path_overlay.visible = enabled
		path_overlay.color = ground.lerp(Color(0.75, 0.65, 0.45), 0.7)
	var water: Array = def["water"]
	var river: bool = def.has("river")
	room_background.get_node("Pool").visible = not river and not water.is_empty()
	room_background.get_node("River").visible = river
	if not river and not water.is_empty():
		room_background.get_node("Pool").position = water[0].position
	room_background.get_node("ThicketGround").visible = def.has("thicket")
	room_background.get_node("FlowerPatch").visible = def.has("flowers")
	$AmbientLife.visible = Game.phase != "fall"
	$AmbientLife.room_seed = room.x * 7 + room.y * 13
	$God.visible = room == GLADE and Game.phase != "fall"
	$Serpent.visible = serpent_visible
	$Fruit.visible = fruit_visible
	$Fruit.position = fruit_pos
	_add_room_trees()
	_add_room_bushes()


func _add_room_trees() -> void:
	for tree_data in def["trees"]:
		var tree_pos := Vector2(float(tree_data[0]), float(tree_data[1]))
		var kind: String = tree_data[2]
		var trunk: Node2D = TreeScene.instantiate()
		trunk.set("kind", kind)
		trunk.position = tree_pos
		props_back.add_child(trunk)
		var canopy: Node2D = TreeScene.instantiate()
		canopy.set("kind", kind)
		canopy.set("canopy_only", true)
		canopy.set("fruit_taken", fruit_taken and kind == "knowledge")
		canopy.position = tree_pos
		props_front.add_child(canopy)


func _add_room_bushes() -> void:
	for bush_rect: Rect2 in def["bushes"]:
		_add_bush(bush_rect)
	if def.has("thicket"):
		_add_bush(def["thicket"])
	for wall: Rect2 in solids:
		if wall.size.x >= EDGE - 0.5 and wall.size.y >= EDGE - 0.5 and (wall.position.x <= 0.5 or wall.position.y <= 0.5 or wall.end.x >= W - 0.5 or wall.end.y >= H - 0.5):
			_add_bush(wall.grow(6.0))


func _add_bush(rect: Rect2) -> void:
	var bush: Node2D = BushScene.instantiate()
	bush.position = rect.position
	bush.scale = Vector2(rect.size.x / 120.0, rect.size.y / 70.0)
	props_front.add_child(bush)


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
	shame_bar.visible = Game.phase == "fall"
	($HUD/ShameBar/Fill as ColorRect).size.x = 170.0 * Game.shame / 100.0
	$AmbientLife.visible = Game.phase != "fall"
	$Serpent.visible = serpent_visible
	$Fruit.visible = fruit_visible
	$Fruit.position = fruit_pos
	for prop in props_front.get_children():
		var canopy: Node = prop.get_node_or_null("CanopyGroup")
		if canopy:
			prop.set("fruit_taken", fruit_taken)
	$Prompt.visible = prompt_target != null and Game.can_act()
	if $Prompt.visible:
		var prompt_at: Vector2 = GOD_POS if prompt_target is String else prompt_target.position
		$Prompt.position = prompt_at + Vector2(0, -70)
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
	var b: CanvasLayer = BattleScene.instantiate()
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
	var l: Label = LaughLabelScene.instantiate()
	l.text = Game.SPECIES[species]["laugh"]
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
