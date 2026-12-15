extends Node2D

signal start_pressed

const W := 1152.0
const H := 648.0
const HORIZON := 330.0

# Narration adapted from Genesis 1:1 to 2:8, World English Bible (public domain).
const STEPS: Array = [
	{"day": 0, "lines": [
		"In the beginning, God created the heavens and the earth.",
		"The earth was formless and empty. Darkness was on the surface of the deep, and God's Spirit was hovering over the surface of the waters.",
	]},
	{"day": 1, "lines": [
		"God said, \"Let there be light,\" and there was light.",
		"God saw the light, and saw that it was good. He divided the light from the darkness. There was evening and there was morning, the first day.",
	]},
	{"day": 2, "lines": [
		"God said, \"Let there be an expanse in the middle of the waters.\" He called the expanse \"sky.\"",
		"There was evening and there was morning, a second day.",
	]},
	{"day": 3, "lines": [
		"God said, \"Let the waters under the sky be gathered together to one place, and let the dry land appear.\"",
		"\"Let the earth yield grass, herbs yielding seeds, and fruit trees bearing fruit.\" And it was so. God saw that it was good.",
		"There was evening and there was morning, a third day.",
	]},
	{"day": 4, "lines": [
		"God made the two great lights: the greater light to rule the day, and the lesser light to rule the night. He also made the stars.",
		"There was evening and there was morning, a fourth day.",
	]},
	{"day": 5, "lines": [
		"God said, \"Let the waters swarm with living creatures, and let birds fly above the earth in the open expanse of the sky.\"",
		"God blessed them. There was evening and there was morning, a fifth day.",
	]},
	{"day": 6, "lines": [
		"God said, \"Let the earth produce living creatures after their kind: livestock, creeping things, and animals of the earth.\" And it was so.",
	]},
	{"day": 6, "man": true, "lines": [
		"God said, \"Let us make man in our image, after our likeness.\"",
		"God created man in his own image. In God's image he created him; male and female he created them.",
		"God saw everything that he had made, and, behold, it was very good. There was evening and there was morning, a sixth day.",
	]},
	{"day": 7, "lines": [
		"On the seventh day God finished his work which he had done, and he rested from all his work. God blessed the seventh day, and made it holy.",
	]},
	{"day": 8, "lines": [
		"The LORD God formed man from the dust of the ground, and breathed into his nostrils the breath of life. Man became a living soul.",
		"The LORD God planted a garden eastward, in Eden, and there he put the man whom he had formed.",
	]},
]

var day: int = -1
var reveal: float = 1.0
var man_reveal: float = 0.0
var clock: float = 0.0
var title: bool = true
var skipping: bool = false


func _ready() -> void:
	_run.call_deferred()


func _process(delta: float) -> void:
	clock += delta
	_sync_visuals()
	if title and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept") or Game.debug("auto")):
		start_pressed.emit()
	if Input.is_action_just_pressed("ui_cancel") and not skipping:
		_skip()


func _skip() -> void:
	skipping = true
	Dialogue.cancel()
	start_pressed.emit()
	Game.request_phase("garden")


func _run() -> void:
	if Game.debug_args.has("day"):
		title = false
		var target: int = int(Game.debug_args["day"])
		for step in STEPS:
			if int(step["day"]) <= target:
				day = int(step["day"])
				if step.has("man"):
					man_reveal = 1.0
		_sync_visuals()
		await Dialogue.say(STEPS[0]["lines"][0], "", "")
		return
	await start_pressed
	title = false
	if skipping:
		return
	for step in STEPS:
		var d: int = int(step["day"])
		if d != day:
			day = d
			reveal = 0.0
			create_tween().tween_property(self, "reveal", 1.0, 1.8)
		if step.has("man"):
			create_tween().tween_property(self, "man_reveal", 1.0, 2.5)
		_sync_visuals()
		for line in step["lines"]:
			await Dialogue.say(line, "", "")
			if skipping:
				return
	Game.request_phase("garden")


func _sync_visuals() -> void:
	$Title.visible = title
	$Title/Begin.modulate.a = 0.5 + 0.5 * sin(clock * 3.0)
	$Creation.visible = not title and day < 8
	$Dust.visible = not title and day >= 8
	if title or day < 0:
		return

	var night: bool = day <= 1
	$Creation/Sky/Night.visible = night
	$Creation/Sky/Bands.visible = day >= 2
	$Creation/Sky/NightGlow.visible = day == 1
	$Creation/Sky/Sun.visible = day >= 4
	$Creation/Sky/Moon.visible = day >= 4
	$Creation/Sky/Stars.visible = day >= 4
	$Creation/Sky/Sun.position.y = 60.0 + (1.0 - (reveal if day == 4 else 1.0)) * 260.0
	$Creation/Sky/Stars.modulate.a = 0.5 + 0.4 * sin(clock * 3.0)

	var water: ColorRect = $Creation/Water
	water.visible = true
	water.position.y = 0.0 if day == 0 else 380.0 if day == 1 else HORIZON
	water.size.y = H if day == 0 else H - 380.0 if day == 1 else H - HORIZON
	water.color = Color(0.01, 0.01, 0.02) if day == 0 else Color(0.08, 0.10, 0.18) if day == 1 else Color(0.12, 0.35, 0.62)
	$Creation/Waves.visible = day >= 2
	for i in $Creation/Waves.get_child_count():
		var wave: Line2D = $Creation/Waves.get_child(i)
		wave.position.y = HORIZON + 20.0 + i * 32.0 + sin(clock * 1.5 + i) * 4.0
	$Creation/Spirit.visible = day <= 1
	$Creation/Spirit.position = Vector2(W * 0.5 + sin(clock * 0.7) * 120.0, 300.0 + sin(clock * 1.3) * 10.0)
	$Creation/Spirit.modulate.a = 0.65 if day == 0 else 0.0

	$Creation/Land.visible = day >= 3
	var rise: float = (1.0 - reveal) * 220.0 if day == 3 else 0.0
	$Creation/Land/Hill.position.y = rise
	$Creation/Land/Trees.modulate.a = reveal if day == 3 else 1.0
	$Creation/Land/Flowers.modulate.a = reveal if day == 3 else 1.0
	$Creation/Fish.visible = day >= 5
	$Creation/Fish.modulate.a = reveal if day == 5 else 1.0
	for i in $Creation/Fish.get_child_count():
		var fish: Node2D = $Creation/Fish.get_child(i)
		fish.position.x = W - fposmod(clock * (30.0 + i * 7.0) + i * 230.0, W + 60.0)
	$Creation/Life.visible = day >= 5
	$Creation/Life.modulate.a = reveal if day == 5 else 1.0
	for i in $Creation/Life.get_child_count():
		var bird: Line2D = $Creation/Life.get_child(i)
		bird.position = Vector2(fposmod(clock * (40.0 + i * 9.0) + i * 170.0, W + 80.0) - 40.0, 90.0 + i * 22.0 + sin(clock * 2.0 + i) * 8.0)
		bird.rotation = sin(clock * 8.0 + i) * 0.2
	$Creation/Animals.visible = day >= 6
	$Creation/Animals.modulate.a = reveal if day == 6 else 1.0
	for animal in $Creation/Animals.get_children():
		animal.position.y = animal.get_meta("base_y") + (1.0 - (reveal if day == 6 else 1.0)) * 40.0
	$Creation/Man.visible = man_reveal > 0.0
	$Creation/Man.modulate.a = man_reveal
	$Creation/Man/Adam.position = Vector2(W * 0.5, 470.0 + (1.0 - man_reveal) * 70.0)
	$Creation/RestOverlay.visible = day == 7
	$Creation/RestOverlay.modulate.a = reveal

	for i in $Dust/Motes.get_child_count():
		var mote: Polygon2D = $Dust/Motes.get_child(i)
		var a: float = clock * 0.8 + i * 0.37
		var r: float = 40.0 + fposmod(i * 13.0, 220.0)
		mote.position = Vector2(W * 0.5, 280.0) + Vector2(cos(a), sin(a) * 0.5) * r
	$Dust/Glory.rotation = clock * 0.08
