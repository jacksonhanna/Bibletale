extends RefCounted

# Modesty rule: every human is drawn neck-up, plus shoulder tops. Anything lower
# is always painted over by foliage, fig leaves or skins in draw_person().

const SKIN := Color(0.78, 0.56, 0.40)
const SKIN_SHADE := Color(0.64, 0.44, 0.30)
const ADAM_HAIR := Color(0.27, 0.16, 0.09)
const EVE_HAIR := Color(0.12, 0.07, 0.05)
const FERN := Color(0.24, 0.58, 0.24)
const FERN_DARK := Color(0.12, 0.38, 0.15)
const FIG := Color(0.44, 0.56, 0.20)
const FIG_DARK := Color(0.29, 0.39, 0.13)
const HIDE := Color(0.55, 0.40, 0.25)
const HIDE_DARK := Color(0.40, 0.28, 0.17)
const INK := Color(0.08, 0.06, 0.05)


static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() >= 3 and not Geometry2D.triangulate_polygon(pts).is_empty():
		ci.draw_colored_polygon(pts, col)


static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a: float = TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	poly(ci, pts, col)


static func leaf(ci: CanvasItem, base: Vector2, length: float, width: float, angle: float, col: Color, vein: Color) -> void:
	var dir: Vector2 = Vector2.RIGHT.rotated(angle)
	var n: Vector2 = dir.orthogonal()
	var pts := PackedVector2Array()
	for i in 9:
		var t: float = i / 8.0
		pts.append(base + dir * length * t + n * width * sin(t * PI))
	for i in range(7, 0, -1):
		var t: float = i / 8.0
		pts.append(base + dir * length * t - n * width * sin(t * PI))
	poly(ci, pts, col)
	ci.draw_line(base, base + dir * length * 0.9, vein, maxf(1.0, width * 0.15))


static func fig_leaf(ci: CanvasItem, base: Vector2, size: float, angle: float) -> void:
	for k in [-0.7, 0.0, 0.7]:
		leaf(ci, base, size * (1.0 if k == 0.0 else 0.8), size * 0.38, angle + k, FIG, FIG_DARK)


static func glory(ci: CanvasItem, p: Vector2, s: float, t: float, alpha: float = 1.0) -> void:
	for i in 10:
		var a: float = t * 0.4 + TAU * i / 10.0
		var r1: float = 26.0 * s
		var r2: float = (60.0 + sin(t * 2.0 + i) * 8.0) * s
		ci.draw_line(p + Vector2(cos(a), sin(a)) * r1, p + Vector2(cos(a), sin(a)) * r2, Color(1.0, 0.95, 0.7, 0.35 * alpha), 3.0 * s)
	for i in range(6, 0, -1):
		var r: float = (8.0 + i * 7.0 + sin(t * 3.0) * 2.0) * s
		ci.draw_circle(p, r, Color(1.0, 0.96, 0.75, 0.12 * alpha))
	ci.draw_circle(p, 10.0 * s, Color(1.0, 1.0, 0.95, 0.9 * alpha))


static func draw_person(ci: CanvasItem, p: Vector2, s: float, who: String, dress: String, t: float, moving: bool, facing: Vector2) -> void:
	var bob: float = sin(t * 12.0) * 1.5 * s if moving else 0.0
	var head: Vector2 = p + Vector2(0, -34.0 * s + bob)
	var is_eve: bool = who == "eve"
	var hair: Color = EVE_HAIR if is_eve else ADAM_HAIR
	var back_view: bool = facing.y < -0.5
	ellipse(ci, p + Vector2(0, 1.0 * s), 17.0 * s, 5.0 * s, Color(0, 0, 0, 0.25))
	if is_eve:
		ellipse(ci, head + Vector2(0, 9.0 * s), 12.0 * s, 13.0 * s, hair)
	ellipse(ci, head + Vector2(0, 15.0 * s), 13.0 * s, 6.0 * s, SKIN)
	ci.draw_rect(Rect2(head + Vector2(-3.5 * s, 6.0 * s), Vector2(7.0 * s, 8.0 * s)), SKIN_SHADE)
	ci.draw_circle(head, 10.0 * s, SKIN)
	if back_view:
		ci.draw_circle(head + Vector2(0, -1.0 * s), 10.0 * s, hair)
	else:
		var look: float = clampf(facing.x, -1.0, 1.0) * 3.0 * s
		ellipse(ci, head + Vector2(0, -6.0 * s), 10.5 * s, 5.5 * s, hair)
		if not is_eve:
			ellipse(ci, head + Vector2(look * 0.5, 6.5 * s), 7.0 * s, 4.0 * s, hair)
		var eye_y: float = -1.0 * s
		if dress != "fern":
			eye_y = 0.5 * s
		ci.draw_circle(head + Vector2(-3.5 * s + look, eye_y), 1.4 * s, INK)
		ci.draw_circle(head + Vector2(3.5 * s + look, eye_y), 1.4 * s, INK)
		if is_eve:
			ci.draw_circle(head + Vector2(8.0 * s, -6.0 * s), 2.6 * s, Color(1.0, 0.85, 0.9))
			ci.draw_circle(head + Vector2(8.0 * s, -6.0 * s), 1.0 * s, Color(1.0, 0.8, 0.2))
	if is_eve and not back_view:
		ellipse(ci, head + Vector2(-9.0 * s, 10.0 * s), 3.5 * s, 9.0 * s, hair)
		ellipse(ci, head + Vector2(9.0 * s, 10.0 * s), 3.5 * s, 9.0 * s, hair)
	_draw_cover(ci, p, head, s, dress, t)


static func _draw_cover(ci: CanvasItem, p: Vector2, head: Vector2, s: float, dress: String, t: float) -> void:
	var top: float = head.y + 15.0 * s
	var rect := Rect2(Vector2(p.x - 16.0 * s, top), Vector2(32.0 * s, p.y - top + 1.0 * s))
	match dress:
		"fig":
			ci.draw_rect(rect, FIG_DARK)
			ellipse(ci, Vector2(p.x, p.y - 2.0 * s), 16.0 * s, 5.0 * s, FIG_DARK)
			for i in 4:
				fig_leaf(ci, Vector2(p.x - 12.0 * s + i * 8.0 * s, top + 1.0 * s), 11.0 * s, PI * 0.5)
			for i in 3:
				fig_leaf(ci, Vector2(p.x - 8.0 * s + i * 8.0 * s, top + 9.0 * s), 10.0 * s, PI * 0.5)
			ci.draw_line(Vector2(p.x - 16.0 * s, top + 2.0 * s), Vector2(p.x + 16.0 * s, top + 2.0 * s), Color(0.35, 0.25, 0.12), 2.0 * s)
		"skins":
			ci.draw_rect(rect, HIDE)
			ellipse(ci, Vector2(p.x, p.y - 2.0 * s), 16.0 * s, 5.0 * s, HIDE)
			ci.draw_rect(Rect2(Vector2(p.x - 16.0 * s, top), Vector2(32.0 * s, 4.0 * s)), HIDE_DARK)
			for i in 5:
				ci.draw_line(Vector2(p.x - 12.0 * s + i * 6.0 * s, top + 6.0 * s), Vector2(p.x - 13.0 * s + i * 6.0 * s, p.y - 2.0 * s), HIDE_DARK, 1.0 * s)
		_:
			ci.draw_rect(rect, FERN_DARK)
			ellipse(ci, Vector2(p.x, p.y - 2.0 * s), 17.0 * s, 6.0 * s, FERN_DARK)
			for i in 7:
				var sway: float = sin(t * 2.0 + i) * 0.12
				var x: float = p.x - 15.0 * s + i * 5.0 * s
				leaf(ci, Vector2(x, p.y), 21.0 * s, 4.0 * s, -PI * 0.5 + (i - 3) * 0.12 + sway, FERN, FERN_DARK)
			for i in 5:
				var x2: float = p.x - 12.0 * s + i * 6.0 * s
				leaf(ci, Vector2(x2, top + 12.0 * s), 12.0 * s, 3.5 * s, -PI * 0.5 + (i - 2) * 0.35, FERN, FERN_DARK)


static func draw_portrait(ci: CanvasItem, r: Rect2, key: String, t: float) -> void:
	ci.draw_rect(r, Color(0.10, 0.12, 0.10))
	var c: Vector2 = r.get_center()
	var s: float = r.size.x / 148.0
	match key:
		"adam", "adam_fallen", "adam_skins":
			_portrait_head(ci, r, c, s, false, key != "adam", t)
		"eve", "eve_fallen", "eve_skins":
			_portrait_head(ci, r, c, s, true, key != "eve", t)
		"god":
			ci.draw_rect(r, Color(0.16, 0.14, 0.08))
			glory(ci, c, 1.1 * s, t)
		"serpent":
			draw_serpent(ci, c + Vector2(0, 40.0 * s), 3.0 * s, t, 1.0)
		"":
			pass
		_:
			draw_animal(ci, key, c + Vector2(-10.0 * s, 50.0 * s), 3.2 * s, 1.0, t, "calm")
	ci.draw_rect(r, Color(0.95, 0.92, 0.8), false, 2.0)


static func _portrait_head(ci: CanvasItem, r: Rect2, c: Vector2, s: float, is_eve: bool, fallen: bool, t: float) -> void:
	var hair: Color = EVE_HAIR if is_eve else ADAM_HAIR
	var head: Vector2 = c + Vector2(0, -10.0 * s)
	if is_eve:
		ellipse(ci, head + Vector2(0, 22.0 * s), 44.0 * s, 52.0 * s, hair)
	ci.draw_rect(Rect2(Vector2(c.x - 14.0 * s, head.y + 30.0 * s), Vector2(28.0 * s, r.end.y - head.y - 30.0 * s)), SKIN_SHADE)
	ellipse(ci, head, 38.0 * s, 44.0 * s, SKIN)
	ellipse(ci, head + Vector2(0, -32.0 * s), 41.0 * s, 20.0 * s, hair)
	if not is_eve:
		var beard := PackedVector2Array([
			head + Vector2(-34.0 * s, 4.0 * s), head + Vector2(-26.0 * s, 34.0 * s),
			head + Vector2(0, 48.0 * s), head + Vector2(26.0 * s, 34.0 * s),
			head + Vector2(34.0 * s, 4.0 * s), head + Vector2(18.0 * s, 24.0 * s),
			head + Vector2(0, 28.0 * s), head + Vector2(-18.0 * s, 24.0 * s),
		])
		poly(ci, beard, hair)
	else:
		ci.draw_circle(head + Vector2(30.0 * s, -26.0 * s), 9.0 * s, Color(1.0, 0.85, 0.9))
		ci.draw_circle(head + Vector2(30.0 * s, -26.0 * s), 3.5 * s, Color(1.0, 0.8, 0.2))
	var blink: bool = fmod(t, 3.7) < 0.12
	var eye_y: float = head.y + (6.0 if fallen else 0.0) * s
	for side in [-1.0, 1.0]:
		var e: Vector2 = Vector2(head.x + side * 14.0 * s, eye_y)
		if blink:
			ci.draw_line(e - Vector2(5.0 * s, 0), e + Vector2(5.0 * s, 0), INK, 2.0 * s)
		else:
			ellipse(ci, e, 5.0 * s, 4.0 * s, Color(0.97, 0.95, 0.9))
			ci.draw_circle(e + Vector2(0, (2.0 if fallen else 0.0) * s), 2.6 * s, INK)
		var lift: float = 4.0 if fallen else 0.0
		ci.draw_line(e + Vector2(side * 7.0, -9.0) * s, e + Vector2(-side * 7.0, -9.0 - lift) * s, hair, 3.0 * s)
	ci.draw_line(head + Vector2(0, 6.0 * s), head + Vector2(-3.0 * s, 16.0 * s), SKIN_SHADE, 2.0 * s)
	var mouth_y: float = head.y + 24.0 * s
	if fallen:
		ci.draw_line(Vector2(head.x - 8.0 * s, mouth_y + 2.0 * s), Vector2(head.x + 8.0 * s, mouth_y + 2.0 * s), INK, 2.0 * s)
	else:
		ci.draw_arc(Vector2(head.x, mouth_y - 4.0 * s), 9.0 * s, 0.3, PI - 0.3, 10, INK, 2.0 * s)
	if fallen:
		ellipse(ci, head + Vector2(-22.0 * s, 14.0 * s), 6.0 * s, 3.5 * s, Color(0.85, 0.35, 0.3, 0.45))
		ellipse(ci, head + Vector2(22.0 * s, 14.0 * s), 6.0 * s, 3.5 * s, Color(0.85, 0.35, 0.3, 0.45))


static func _eye(ci: CanvasItem, p: Vector2, s: float, mood: String) -> void:
	if mood == "hostile":
		ci.draw_circle(p, 1.6 * s, Color(0.85, 0.1, 0.1))
		ci.draw_line(p + Vector2(-2.5 * s, -3.0 * s), p + Vector2(2.5 * s, -1.5 * s), INK, 1.0 * s)
	elif mood == "sad":
		ci.draw_line(p + Vector2(-1.5 * s, 0.5 * s), p + Vector2(1.5 * s, 0.5 * s), INK, 1.0 * s)
	else:
		ci.draw_circle(p, 1.4 * s, INK)


static func _mouth(ci: CanvasItem, p: Vector2, s: float, mood: String, t: float) -> void:
	if mood == "laugh" or mood == "hostile":
		var open: float = 1.5 + absf(sin(t * 14.0)) * 1.8
		ellipse(ci, p, 2.2 * s, open * s, Color(0.12, 0.04, 0.04))


static func _legs(ci: CanvasItem, p: Vector2, s: float, f: float, xs: Array, top: float, w: float, col: Color, t: float, moving: bool) -> void:
	for i in xs.size():
		var swing: float = sin(t * 10.0 + i * PI * 0.5) * 2.0 if moving else 0.0
		var x: float = float(xs[i]) * f + swing * f
		ci.draw_rect(Rect2(p + Vector2(x - w * 0.5, top) * s, Vector2(w, -top) * s), col)


static func draw_animal(ci: CanvasItem, sp: String, p: Vector2, s: float, f: float, t: float, mood: String, moving: bool = false) -> void:
	var V := func(x: float, y: float) -> Vector2: return p + Vector2(x * f, y) * s
	ellipse(ci, p + Vector2(0, 1.0) * s, 16.0 * s, 4.0 * s, Color(0, 0, 0, 0.22))
	match sp:
		"horse":
			var body := Color(0.55, 0.34, 0.18)
			var dark := Color(0.25, 0.15, 0.08)
			ci.draw_line(V.call(-15, -17), V.call(-21, -5), dark, 3.0 * s)
			_legs(ci, p, s, f, [-12, -6, 8, 13], -10.0, 3.0, body.darkened(0.2), t, moving)
			ellipse(ci, V.call(0, -15), 16.0 * s, 8.0 * s, body)
			poly(ci, PackedVector2Array([V.call(8, -19), V.call(14, -31), V.call(19, -29), V.call(16, -14)]), body)
			poly(ci, PackedVector2Array([V.call(8, -20), V.call(12, -33), V.call(15, -32), V.call(11, -18)]), dark)
			ellipse(ci, V.call(21, -30), 7.0 * s, 4.5 * s, body, 0.3 * f)
			poly(ci, PackedVector2Array([V.call(15, -34), V.call(16, -39), V.call(18, -34)]), body)
			_eye(ci, V.call(20, -32), s, mood)
			_mouth(ci, V.call(26, -28), s, mood, t)
		"sheep":
			var wool := Color(0.95, 0.94, 0.88)
			var face := Color(0.22, 0.19, 0.19)
			_legs(ci, p, s, f, [-9, -4, 5, 10], -8.0, 2.0, face, t, moving)
			for o in [Vector2(-9, -14), Vector2(-3, -19), Vector2(4, -19), Vector2(9, -14), Vector2(0, -12), Vector2(-6, -10), Vector2(6, -10)]:
				ci.draw_circle(V.call(o.x, o.y), 6.0 * s, wool)
			ellipse(ci, V.call(15, -17), 5.0 * s, 4.0 * s, face)
			ellipse(ci, V.call(12, -21), 2.5 * s, 1.5 * s, face)
			ci.draw_circle(V.call(16, -18), 1.0 * s, Color(0.95, 0.9, 0.8) if mood != "hostile" else Color(0.9, 0.1, 0.1))
			_mouth(ci, V.call(19, -15), s, mood, t)
		"rabbit":
			var fur := Color(0.70, 0.67, 0.63)
			ellipse(ci, V.call(0, -7), 8.0 * s, 6.0 * s, fur)
			ci.draw_circle(V.call(-8, -8), 3.0 * s, Color(0.96, 0.96, 0.96))
			ci.draw_circle(V.call(7, -12), 5.0 * s, fur)
			ellipse(ci, V.call(5, -21), 1.8 * s, 6.5 * s, fur, -0.2 * f)
			ellipse(ci, V.call(9, -20), 1.8 * s, 6.5 * s, fur, 0.2 * f)
			ellipse(ci, V.call(9, -20), 0.8 * s, 4.5 * s, Color(0.9, 0.7, 0.7), 0.2 * f)
			_eye(ci, V.call(9, -13), s, mood)
			_mouth(ci, V.call(11, -10), s * 0.7, mood, t)
		"monkey":
			var fur := Color(0.45, 0.29, 0.16)
			var tan := Color(0.82, 0.66, 0.47)
			var tail := PackedVector2Array([V.call(-5, -5), V.call(-14, -8), V.call(-18, -17), V.call(-14, -24), V.call(-9, -22)])
			ci.draw_polyline(tail, fur, 2.5 * s)
			ellipse(ci, V.call(0, -10), 8.0 * s, 10.0 * s, fur)
			ellipse(ci, V.call(1, -9), 5.0 * s, 7.0 * s, tan)
			var arm: float = sin(t * 8.0) * 3.0 if mood == "laugh" else 0.0
			ci.draw_line(V.call(-6, -14), V.call(-10, -4 - arm), fur, 2.5 * s)
			ci.draw_line(V.call(6, -14), V.call(10, -4 - arm), fur, 2.5 * s)
			ci.draw_circle(V.call(-7, -24), 3.0 * s, tan)
			ci.draw_circle(V.call(7, -24), 3.0 * s, tan)
			ci.draw_circle(V.call(0, -24), 7.5 * s, fur)
			ellipse(ci, V.call(1, -23), 5.5 * s, 4.8 * s, tan)
			_eye(ci, V.call(-1.5, -25), s, mood)
			_eye(ci, V.call(3.0, -25), s, mood)
			_mouth(ci, V.call(1, -20.5), s, mood, t)
		"parrot":
			poly(ci, PackedVector2Array([V.call(-3, -8), V.call(-11, 3), V.call(-6, 4), V.call(1, -6)]), Color(0.15, 0.5, 0.85))
			ci.draw_line(V.call(-1, -3), V.call(-2, 0), Color(0.3, 0.3, 0.3), 1.0 * s)
			ci.draw_line(V.call(2, -3), V.call(3, 0), Color(0.3, 0.3, 0.3), 1.0 * s)
			ellipse(ci, V.call(0, -12), 6.0 * s, 9.0 * s, Color(0.86, 0.14, 0.14))
			var flap: float = sin(t * 16.0) * 2.0 if mood != "calm" else 0.0
			ellipse(ci, V.call(-2, -11 - flap), 4.0 * s, 7.0 * s, Color(0.15, 0.4, 0.85), 0.3 * f)
			ci.draw_circle(V.call(2, -22), 5.0 * s, Color(0.86, 0.14, 0.14))
			poly(ci, PackedVector2Array([V.call(6, -23), V.call(10, -21), V.call(6, -19)]), Color(0.98, 0.82, 0.2))
			ci.draw_circle(V.call(3, -23), 1.8 * s, Color(1, 1, 1))
			_eye(ci, V.call(3.3, -23), s * 0.8, mood)
			if mood != "calm":
				ellipse(ci, V.call(8, -20), 1.5 * s, 1.0 * s, Color(0.12, 0.04, 0.04))
		"lion":
			var body := Color(0.86, 0.66, 0.36)
			var mane := Color(0.60, 0.34, 0.14)
			ci.draw_line(V.call(-16, -15), V.call(-24, -21), body, 2.5 * s)
			ci.draw_circle(V.call(-24, -21), 2.5 * s, mane)
			_legs(ci, p, s, f, [-12, -7, 6, 11], -9.0, 3.5, body.darkened(0.1), t, moving)
			ellipse(ci, V.call(-2, -14), 15.0 * s, 8.0 * s, body)
			ci.draw_circle(V.call(13, -22), 10.0 * s, mane)
			ci.draw_circle(V.call(14, -22), 6.5 * s, body)
			ci.draw_circle(V.call(19, -20), 1.6 * s, INK)
			_eye(ci, V.call(16, -24), s, mood)
			_mouth(ci, V.call(18, -18), s, mood, t)
		"elephant":
			var hide := Color(0.56, 0.57, 0.61)
			_legs(ci, p, s, f, [-14, -6, 6, 13], -12.0, 6.0, hide.darkened(0.1), t, moving)
			ellipse(ci, V.call(-2, -20), 20.0 * s, 13.0 * s, hide)
			ci.draw_circle(V.call(16, -25), 9.0 * s, hide)
			ellipse(ci, V.call(10, -24), 7.0 * s, 9.5 * s, hide.darkened(0.15))
			var sway: float = sin(t * 2.0) * 2.0
			ci.draw_polyline(PackedVector2Array([V.call(23, -24), V.call(27 + sway, -14), V.call(25 + sway, -5)]), hide, 4.5 * s)
			ci.draw_line(V.call(21, -19), V.call(25, -16), Color(0.96, 0.95, 0.88), 2.0 * s)
			_eye(ci, V.call(18, -28), s, mood)
			_mouth(ci, V.call(20, -18), s, mood, t)
	if mood == "sad":
		ci.draw_string(ThemeDB.fallback_font, p + Vector2(-4, -44) * s, "...", HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * s), Color(0.8, 0.8, 0.9))


static func draw_serpent(ci: CanvasItem, p: Vector2, s: float, t: float, f: float) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var k: float = i / 15.0
		pts.append(p + Vector2(f * (-18.0 + k * 30.0), -k * 30.0 + sin(k * 9.0 + t * 2.0) * 5.0) * s)
	ci.draw_polyline(pts, Color(0.18, 0.45, 0.20), 6.0 * s)
	ci.draw_polyline(pts, Color(0.75, 0.7, 0.25), 1.5 * s)
	var head: Vector2 = pts[pts.size() - 1]
	ellipse(ci, head + Vector2(f * 3.0, 0) * s, 6.0 * s, 4.0 * s, Color(0.18, 0.45, 0.20))
	ci.draw_circle(head + Vector2(f * 4.0, -1.5) * s, 1.3 * s, Color(0.95, 0.85, 0.2))
	if fmod(t, 1.4) < 0.5:
		ci.draw_line(head + Vector2(f * 9.0, 0) * s, head + Vector2(f * 14.0, 1.0) * s, Color(0.85, 0.1, 0.1), 1.0 * s)


static func tree_trunk(ci: CanvasItem, p: Vector2, s: float, kind: String) -> void:
	var col := Color(0.42, 0.28, 0.16) if kind != "knowledge" else Color(0.30, 0.20, 0.14)
	ellipse(ci, p + Vector2(0, 2) * s, 26.0 * s, 8.0 * s, Color(0, 0, 0, 0.25))
	ci.draw_rect(Rect2(p + Vector2(-8, -46) * s, Vector2(16, 48) * s), col)
	ci.draw_line(p + Vector2(-8, -2) * s, p + Vector2(-14, 2) * s, col, 4.0 * s)
	ci.draw_line(p + Vector2(8, -2) * s, p + Vector2(14, 2) * s, col, 4.0 * s)


static func tree_canopy(ci: CanvasItem, p: Vector2, s: float, kind: String, t: float, fruit_taken: bool = false) -> void:
	var base := Color(0.16, 0.48, 0.20)
	match kind:
		"fig":
			base = Color(0.36, 0.52, 0.18)
		"life":
			base = Color(0.20, 0.58, 0.32)
		"knowledge":
			base = Color(0.10, 0.34, 0.18)
	var c: Vector2 = p + Vector2(0, -66) * s
	if kind == "life":
		ci.draw_circle(c, 64.0 * s, Color(1.0, 0.95, 0.6, 0.10 + sin(t * 2.0) * 0.04))
	for o in [Vector2(-28, 6), Vector2(28, 6), Vector2(0, -20), Vector2(-16, -10), Vector2(16, -10), Vector2(0, 10)]:
		ci.draw_circle(c + o * s, 30.0 * s, base.darkened(0.15))
	for o in [Vector2(-20, 0), Vector2(20, 0), Vector2(0, -14), Vector2(0, 4)]:
		ci.draw_circle(c + o * s, 24.0 * s, base)
	if kind == "fig":
		for o in [Vector2(-20, 4), Vector2(14, -14), Vector2(22, 12)]:
			fig_leaf(ci, c + o * s, 12.0 * s, PI * 0.5)
	if kind == "life":
		for o in [Vector2(-24, 6), Vector2(18, -16), Vector2(6, 14), Vector2(26, 8)]:
			ci.draw_circle(c + o * s, 5.0 * s, Color(1.0, 0.82, 0.25))
	if kind == "knowledge":
		var spots: Array = [Vector2(-22, 2), Vector2(16, -18), Vector2(26, 10), Vector2(-6, 16)]
		for i in spots.size():
			if fruit_taken and i == 2:
				continue
			ci.draw_circle(c + spots[i] * s, 5.5 * s, Color(0.80, 0.08, 0.10))
			ci.draw_line(c + spots[i] * s + Vector2(0, -5) * s, c + spots[i] * s + Vector2(1, -8) * s, Color(0.3, 0.2, 0.1), 1.5 * s)


static func bush(ci: CanvasItem, r: Rect2, t: float, alpha: float, tint: Color) -> void:
	var dark := Color(0.10, 0.36, 0.14, alpha) * tint
	var light := Color(0.20, 0.52, 0.22, alpha) * tint
	dark.a = alpha
	light.a = alpha
	ci.draw_rect(Rect2(r.position + Vector2(6, 10), r.size - Vector2(12, 14)), dark)
	var n: int = maxi(3, int(r.size.x / 22.0))
	for i in n:
		var x: float = r.position.x + 10.0 + (r.size.x - 20.0) * i / float(n - 1)
		var sway: float = sin(t * 1.5 + i) * 1.5
		ci.draw_circle(Vector2(x + sway, r.position.y + 14.0), 14.0, light)
		ci.draw_circle(Vector2(x - sway, r.end.y - 12.0), 13.0, dark)
	var rows: int = maxi(1, int((r.size.y - 30.0) / 22.0))
	for j in rows:
		for i in n:
			var x2: float = r.position.x + 12.0 + (r.size.x - 24.0) * i / float(maxi(1, n - 1))
			ci.draw_circle(Vector2(x2, r.position.y + 30.0 + j * 22.0), 13.0, light if (i + j) % 2 == 0 else dark)
