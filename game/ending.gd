extends Node2D

const W := 1152.0
const H := 648.0

var clock: float = 0.0
var scene_name: String = "thicket"
var dress: String = "fig"
var god_pos: Vector2 = Vector2(W + 120.0, 200.0)
var god_alpha: float = 0.0
var end_card: bool = false


func _ready() -> void:
	_sync_visuals()
	_run.call_deferred()


func _process(delta: float) -> void:
	clock += delta
	_sync_visuals()
	if end_card and Engine.get_process_frames() > 2 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept")):
		end_card = false
		Game.request_phase("intro")


func _fade(alpha: float, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property($Fade/Rect, "color:a", alpha, seconds)
	await tween.finished


func _run() -> void:
	Game.cutscene = true
	await _fade(0.0, 1.0)
	await Dialogue.say("They heard the voice of the LORD God walking in the garden in the cool of the day. The man and his wife hid themselves among the trees of the garden.")
	var tween: Tween = create_tween()
	tween.tween_property(self, "god_pos", Vector2(880, 170), 3.0)
	tween.parallel().tween_property(self, "god_alpha", 1.0, 2.0)
	await tween.finished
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


func _sync_visuals() -> void:
	$Thicket.visible = scene_name == "thicket"
	$Gate.visible = scene_name == "gate"
	$EndCard.visible = scene_name == "card"
	$Thicket/God.position = god_pos
	$Thicket/God.modulate.a = god_alpha
	$Thicket/Adam.set("dress", dress)
	$Thicket/Eve.set("dress", dress)
	$Thicket/Tint.modulate.a = 0.25
	$Gate/Sword.rotation = clock * 3.0
	$EndCard/Replay.modulate.a = 0.5 + 0.5 * sin(clock * 3.0)
	var named: PackedStringArray = []
	for species in Game.SPECIES_ORDER:
		named.append("%s the %s" % [Game.name_of(species), species])
	$EndCard/NamedCreatures.text = "The creatures Adam named: " + ", ".join(named) + "."
