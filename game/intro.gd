extends Node2D

const Art = preload("res://game/art.gd")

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
var hint: Label


func _ready() -> void:
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	hint.position = Vector2(W - 220, 8)
	hint.text = "[Esc] skip intro"
	add_child(hint)
	_run.call_deferred()


func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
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
		for line in step["lines"]:
			await Dialogue.say(line, "", "")
			if skipping:
				return
	Game.request_phase("garden")


func _draw() -> void:
	if title:
		_draw_title()
		return
	if day >= 8:
		_draw_dust()
		return
	_draw_sky()
	_draw_water()
	if day >= 5:
		_draw_fish()
	if day >= 3:
		_draw_land()
	if day >= 5:
		_draw_life()
	if day >= 6:
		_draw_animals()
	if man_reveal > 0.0:
		_draw_man()
	if day == 7:
		draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.55, 0.25, 0.18 * reveal))


func _draw_title() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.04))
	for i in 80:
		var sx: float = fmod(i * 137.5, W)
		var sy: float = fmod(i * 91.3, H)
		draw_circle(Vector2(sx, sy), 1.0 + fmod(i, 3) * 0.5, Color(1, 1, 1, 0.3 + 0.3 * sin(clock * 2.0 + i)))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(0, 250), "BIBLETALE", HORIZONTAL_ALIGNMENT_CENTER, W, 72, Color(1.0, 0.9, 0.6))
	draw_string(font, Vector2(0, 300), "Genesis 1 - 3", HORIZONTAL_ALIGNMENT_CENTER, W, 26, Color(0.85, 0.85, 0.9))
	var a: float = 0.5 + 0.5 * sin(clock * 3.0)
	draw_string(font, Vector2(0, 420), "Press E to begin", HORIZONTAL_ALIGNMENT_CENTER, W, 26, Color(1, 1, 1, a))
	draw_string(font, Vector2(0, 470), "WASD / arrows: move     E: talk, confirm     Enter: type a name", HORIZONTAL_ALIGNMENT_CENTER, W, 18, Color(0.7, 0.7, 0.75))


func _draw_sky() -> void:
	if day == 0:
		draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.01, 0.02))
		return
	if day == 1:
		draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.04))
		for i in range(14, 0, -1):
			draw_circle(Vector2(W * 0.5, 120), i * 40.0 * reveal, Color(1.0, 0.95, 0.8, 0.07))
		return
	var top: Color = Color(0.25, 0.45, 0.85)
	var bottom: Color = Color(0.70, 0.85, 0.98)
	for i in 12:
		var y: float = HORIZON * i / 12.0
		draw_rect(Rect2(0, y, W, HORIZON / 12.0 + 1.0), top.lerp(bottom, i / 11.0))
	if day >= 4:
		var sun := Vector2(200, 60 + (1.0 - (reveal if day == 4 else 1.0)) * 260)
		draw_circle(sun, 54, Color(1.0, 0.9, 0.4, 0.25))
		draw_circle(sun, 38, Color(1.0, 0.88, 0.35))
		var moon := Vector2(960, 80)
		draw_circle(moon, 24, Color(0.95, 0.95, 0.9, 0.85))
		draw_circle(moon + Vector2(9, -5), 21, top.lerp(bottom, 0.2))
		for i in 30:
			var star := Vector2(fmod(i * 211.0, W * 0.45) + W * 0.5, fmod(i * 67.0, 200.0) + 10)
			draw_circle(star, 1.3, Color(1, 1, 1, 0.5 + 0.4 * sin(clock * 3.0 + i)))


func _draw_water() -> void:
	var col: Color = Color(0.03, 0.04, 0.08)
	var y0: float = 0.0 if day <= 1 else HORIZON
	if day == 1:
		col = Color(0.08, 0.10, 0.18)
		y0 = 380.0
	elif day >= 2:
		col = Color(0.12, 0.35, 0.62)
	draw_rect(Rect2(0, y0, W, H - y0), col)
	for row in 10:
		var y: float = maxf(y0, HORIZON) + 20 + row * 32
		var pts := PackedVector2Array()
		for i in 40:
			var x: float = i * W / 39.0
			pts.append(Vector2(x, y + sin(x * 0.02 + clock * 1.5 + row) * 4.0))
		draw_polyline(pts, Color(1, 1, 1, 0.08 if day == 0 else 0.15), 2.0)
	if day == 0:
		var p := Vector2(W * 0.5 + sin(clock * 0.7) * 120.0, 300 + sin(clock * 1.3) * 10.0)
		for i in range(8, 0, -1):
			draw_circle(p, i * 12.0, Color(0.9, 0.9, 1.0, 0.03))


func _draw_land() -> void:
	var rise: float = (1.0 - reveal) * 220.0 if day == 3 else 0.0
	var hill := PackedVector2Array()
	hill.append(Vector2(-10, H))
	for i in 25:
		var x: float = -10 + i * (W + 20) / 24.0
		hill.append(Vector2(x, minf(H - 2.0, 390 + rise + sin(i * 0.7) * 40.0 + cos(i * 0.31) * 30.0)))
	hill.append(Vector2(W + 10, H))
	Art.poly(self, hill, Color(0.30, 0.55, 0.22))
	var grow: float = reveal if day == 3 else 1.0
	for i in 9:
		var tp := Vector2(70 + i * 128, 420 + rise + sin(i * 2.1) * 25.0)
		Art.tree_trunk(self, tp, 0.55 * grow, "oak")
		Art.tree_canopy(self, tp, 0.55 * grow, "fig" if i % 3 == 0 else "oak", clock)
	for i in 40:
		var gp := Vector2(fmod(i * 97.0, W), 470 + rise + fmod(i * 53.0, 160.0))
		draw_line(gp, gp + Vector2(-3, -10 * grow), Color(0.2, 0.6, 0.2), 2.0)
		draw_line(gp, gp + Vector2(3, -12 * grow), Color(0.25, 0.65, 0.25), 2.0)
		if i % 4 == 0:
			draw_circle(gp + Vector2(0, -12 * grow), 3.0 * grow, Color(1.0, 0.7, 0.8))


func _draw_life() -> void:
	var a: float = reveal if day == 5 else 1.0
	for i in 7:
		var x: float = fmod(clock * (40 + i * 9) + i * 170.0, W + 80) - 40
		var y: float = 90 + i * 22 + sin(clock * 2.0 + i) * 8.0
		var flap: float = sin(clock * 8.0 + i) * 6.0
		draw_polyline(PackedVector2Array([Vector2(x - 10, y - flap), Vector2(x, y), Vector2(x + 10, y - flap)]), Color(0.1, 0.1, 0.15, a), 2.5)


func _draw_fish() -> void:
	var a: float = reveal if day == 5 else 1.0
	for i in 6:
		var fx: float = W - fmod(clock * (30 + i * 7) + i * 230.0, W + 60)
		var fy: float = 336 + i * 4
		draw_circle(Vector2(fx, fy), 5, Color(1.0, 0.6, 0.2, 0.7 * a))
		Art.poly(self, PackedVector2Array([Vector2(fx + 4, fy), Vector2(fx + 11, fy - 5), Vector2(fx + 11, fy + 5)]), Color(1.0, 0.6, 0.2, 0.7 * a))


func _draw_animals() -> void:
	var a: float = reveal if day == 6 else 1.0
	var spots: Array = [["horse", 180, 520], ["sheep", 330, 560], ["lion", 520, 540], ["elephant", 760, 520], ["rabbit", 900, 580], ["monkey", 1030, 540], ["parrot", 620, 600]]
	for spot in spots:
		var p := Vector2(float(spot[1]), float(spot[2]) + (1.0 - a) * 40.0)
		Art.draw_animal(self, spot[0], p, 1.7 * a, 1.0 if int(spot[1]) < 600 else -1.0, clock, "calm")


func _draw_man() -> void:
	var p := Vector2(W * 0.5, 470 + (1.0 - man_reveal) * 70.0)
	for i in range(10, 0, -1):
		draw_circle(p + Vector2(0, -50), i * 10.0 * man_reveal, Color(1.0, 0.95, 0.75, 0.04))
	Art.draw_person(self, p, 2.2, "adam", "fern", clock, false, Vector2.DOWN)
	var front := PackedVector2Array([Vector2(W * 0.5 - 160, H), Vector2(W * 0.5 - 140, 440), Vector2(W * 0.5 - 60, 420), Vector2(W * 0.5 + 60, 420), Vector2(W * 0.5 + 140, 440), Vector2(W * 0.5 + 160, H)])
	Art.poly(self, front, Color(0.24, 0.47, 0.18))
	for i in 12:
		var gx: float = W * 0.5 - 130 + i * 24
		draw_line(Vector2(gx, 432), Vector2(gx - 4, 412), Color(0.2, 0.55, 0.2), 3.0)


func _draw_dust() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.35, 0.25, 0.16))
	for i in 140:
		var a: float = clock * 0.8 + i * 0.37
		var r: float = 40.0 + fmod(i * 13.0, 220.0)
		var p := Vector2(W * 0.5, 280) + Vector2(cos(a), sin(a) * 0.5) * r
		draw_circle(p, 2.0, Color(0.85, 0.7, 0.5, 0.6))
	Art.glory(self, Vector2(W * 0.5, 230), 1.4, clock, 0.8)
