extends Node2D

const Art = preload("res://game/art.gd")

const W := 1152.0
const H := 648.0

var clock: float = 0.0
var scene_name: String = "thicket"
var dress: String = "fig"
var god_pos: Vector2 = Vector2(W + 120, 200)
var god_alpha: float = 0.0
var fade: ColorRect
var end_card: bool = false


func _ready() -> void:
	var top := CanvasLayer.new()
	top.layer = 30
	add_child(top)
	fade = ColorRect.new()
	fade.size = Vector2(W, H)
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fade)
	_run.call_deferred()


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
	if end_card and Engine.get_process_frames() > 2 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept")):
		end_card = false
		Game.request_phase("intro")


func _fade(alpha: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, seconds)
	await tw.finished


func _run() -> void:
	Game.cutscene = true
	await _fade(0.0, 1.0)
	await Dialogue.say("They heard the voice of the LORD God walking in the garden in the cool of the day. The man and his wife hid themselves among the trees of the garden.")
	var tw := create_tween()
	tw.tween_property(self, "god_pos", Vector2(880, 170), 3.0)
	tw.parallel().tween_property(self, "god_alpha", 1.0, 2.0)
	await tw.finished
	await Dialogue.say("Where are you?", "The LORD God", "god")
	await Dialogue.say("I heard your voice in the garden, and I was afraid, because I was naked. So I hid myself.", "Adam", "adam_fallen")
	await Dialogue.say("Who told you that you were naked? Have you eaten from the tree that I commanded you not to eat from?", "The LORD God", "god")
	var pick: int = await Dialogue.choose("What does Adam answer?", ["\"The woman you gave me... she gave me the fruit.\"", "\"I ate it. It was me.\""], "Adam", "adam_fallen")
	if pick == 1:
		await Dialogue.say("Adam opens his mouth to say it. But that is not what comes out.")
	await Dialogue.say("The woman whom you gave to be with me, she gave me fruit from the tree, and I ate it.", "Adam", "adam_fallen")
	await Dialogue.say("What is this you have done?", "The LORD God", "god")
	await Dialogue.say("The serpent deceived me, and I ate.", "Eve", "eve_fallen")
	await Dialogue.say("To the serpent He said: \"I will put hostility between you and the woman, and between your offspring and her offspring. He will bruise your head, and you will bruise his heel.\"")
	await Dialogue.say("There was a hard road ahead of them now: pain, and thorns, and sweat, and dust. But there was a promise in it too.")
	await _fade(1.0, 0.8)
	dress = "skins"
	await _fade(0.0, 0.8)
	await Dialogue.say("The LORD God made garments of animal skins for Adam and for his wife, and clothed them.")
	await Dialogue.say("Even here, He covered them.", "", "")
	await _fade(1.0, 1.0)
	scene_name = "gate"
	await _fade(0.0, 1.0)
	await Dialogue.say("So He drove out the man. At the east of the garden of Eden He placed cherubim, and a flaming sword which turned every way, to guard the way to the tree of life.")
	await _fade(1.0, 1.2)
	scene_name = "card"
	await _fade(0.0, 1.2)
	Game.cutscene = false
	end_card = true
	if Game.debug("auto"):
		await get_tree().create_timer(0.5).timeout
		print("BIBLETALE_AUTO_COMPLETE")
		get_tree().quit()


func _draw() -> void:
	match scene_name:
		"thicket":
			_draw_thicket()
		"gate":
			_draw_gate()
		"card":
			_draw_card()


func _draw_thicket() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.10, 0.16, 0.14))
	for i in 9:
		var x: float = 60 + i * 130
		Art.tree_trunk(self, Vector2(x, 200 + (i % 2) * 30), 1.3, "oak")
		Art.tree_canopy(self, Vector2(x, 200 + (i % 2) * 30), 1.3, "oak", clock)
	if god_alpha > 0.0:
		Art.glory(self, god_pos, 1.3, clock, god_alpha)
	Art.draw_person(self, Vector2(500, 390), 2.6, "adam", dress, clock, false, Vector2(0.4, 1))
	Art.draw_person(self, Vector2(640, 396), 2.5, "eve", dress, clock, false, Vector2(-0.4, 1))
	Art.bush(self, Rect2(300, 340, 560, 320), clock, 1.0, Color(0.75, 0.85, 0.75))
	draw_rect(Rect2(0, 0, W, H), Color(0.3, 0.25, 0.45, 0.25))


func _draw_gate() -> void:
	draw_rect(Rect2(0, 0, W, 360), Color(0.95, 0.6, 0.35))
	draw_rect(Rect2(0, 360, W, H - 360), Color(0.55, 0.45, 0.30))
	draw_rect(Rect2(700, 150, 452, 230), Color(0.20, 0.45, 0.22))
	for i in 5:
		Art.tree_canopy(self, Vector2(760 + i * 90, 300), 1.1, "oak", clock)
	var c := Vector2(700, 300)
	for i in 3:
		var a: float = clock * 3.0 + i * TAU / 3.0
		var tip: Vector2 = c + Vector2(cos(a), sin(a)) * 70.0
		draw_line(c, tip, Color(1.0, 0.85, 0.4), 5.0)
		draw_circle(tip, 9.0 + sin(clock * 20.0 + i) * 2.0, Color(1.0, 0.5, 0.1, 0.8))
	for side in [-1.0, 1.0]:
		var cp: Vector2 = c + Vector2(side * 70.0, 20.0)
		Art.glory(self, cp, 0.7, clock + side, 0.8)
	Art.draw_person(self, Vector2(300, 520), 2.0, "adam", "skins", clock, false, Vector2.LEFT)
	Art.draw_person(self, Vector2(220, 526), 1.95, "eve", "skins", clock, false, Vector2.LEFT)
	for i in 14:
		var gx: float = 120 + i * 22
		draw_line(Vector2(gx, 540), Vector2(gx - 5, 505 + (i % 3) * 6), Color(0.45, 0.35, 0.2), 3.0)


func _draw_card() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.04))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(0, 230), "BIBLETALE", HORIZONTAL_ALIGNMENT_CENTER, W, 64, Color(1.0, 0.9, 0.6))
	draw_string(font, Vector2(0, 290), "Genesis 1 - 3", HORIZONTAL_ALIGNMENT_CENTER, W, 26, Color(0.85, 0.85, 0.9))
	var named: PackedStringArray = []
	for sp in Game.SPECIES_ORDER:
		named.append("%s the %s" % [Game.name_of(sp), sp])
	draw_string(font, Vector2(80, 360), "The creatures Adam named: " + ", ".join(named) + ".", HORIZONTAL_ALIGNMENT_CENTER, W - 160, 18, Color(0.75, 0.75, 0.8))
	draw_string(font, Vector2(0, 420), "To be continued.", HORIZONTAL_ALIGNMENT_CENTER, W, 22, Color(0.9, 0.9, 0.9))
	var a: float = 0.5 + 0.5 * sin(clock * 3.0)
	draw_string(font, Vector2(0, 520), "Press E to play again", HORIZONTAL_ALIGNMENT_CENTER, W, 22, Color(1, 1, 1, a))
	draw_string(font, Vector2(0, 610), "Scripture adapted from the World English Bible (public domain).", HORIZONTAL_ALIGNMENT_CENTER, W, 14, Color(0.6, 0.6, 0.65))
