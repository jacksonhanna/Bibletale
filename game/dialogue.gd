extends CanvasLayer

const Art = preload("res://game/art.gd")

signal advanced
signal chosen(index: int)
signal name_entered(text: String)

const CHARS_PER_SEC := 55.0

var panel: Panel
var portrait: Control
var speaker_label: Label
var text_label: Label
var choice_panel: Panel
var choice_labels: Array[Label] = []
var name_edit: LineEdit

var mode: String = ""
var typing: bool = false
var char_progress: float = 0.0
var selected: int = 0
var open_frame: int = 0
var portrait_key: String = ""
var clock: float = 0.0
var auto_timer: float = 0.0
var default_name: String = ""


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = Panel.new()
	panel.position = Vector2(76, 452)
	panel.size = Vector2(1000, 176)
	panel.add_theme_stylebox_override("panel", _box_style())
	add_child(panel)

	portrait = Control.new()
	portrait.position = Vector2(14, 14)
	portrait.size = Vector2(148, 148)
	portrait.draw.connect(func() -> void: Art.draw_portrait(portrait, Rect2(Vector2.ZERO, portrait.size), portrait_key, clock))
	panel.add_child(portrait)

	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 20)
	speaker_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	panel.add_child(speaker_label)

	text_label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 23)
	text_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.9))
	panel.add_child(text_label)

	name_edit = LineEdit.new()
	name_edit.max_length = 14
	name_edit.add_theme_font_size_override("font_size", 24)
	name_edit.text_submitted.connect(_on_name_submitted)
	name_edit.hide()
	panel.add_child(name_edit)

	choice_panel = Panel.new()
	choice_panel.add_theme_stylebox_override("panel", _box_style())
	choice_panel.hide()
	add_child(choice_panel)
	panel.hide()


func _box_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.06, 0.96)
	sb.border_color = Color(0.95, 0.92, 0.8)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(4)
	return sb


func _layout(speaker: String, key: String) -> void:
	portrait_key = key
	portrait.visible = key != ""
	var x: float = 180.0 if key != "" else 26.0
	speaker_label.text = speaker
	speaker_label.visible = speaker != ""
	speaker_label.position = Vector2(x, 12)
	text_label.position = Vector2(x, 44 if speaker != "" else 22)
	text_label.size = Vector2(1000 - x - 26, 120)


func _open(text: String, speaker: String, key: String) -> void:
	_layout(speaker, key)
	text_label.text = Game.fill(text)
	text_label.visible_characters = 0
	char_progress = 0.0
	typing = true
	auto_timer = 0.0
	panel.show()
	Game.dialogue_open = true
	open_frame = Engine.get_process_frames()


func _close() -> void:
	panel.hide()
	choice_panel.hide()
	name_edit.hide()
	mode = ""
	Game.dialogue_open = false
	Game.dialogue_closed_frame = Engine.get_process_frames()


func cancel() -> void:
	var was: String = mode
	if was == "":
		return
	_close()
	match was:
		"say":
			advanced.emit()
		"choice":
			chosen.emit(0)
		"name":
			name_entered.emit(default_name)


func say(text: String, speaker: String = "", key: String = "") -> void:
	_open(text, speaker, key)
	mode = "say"
	await advanced


func choose(prompt: String, options: Array, speaker: String = "", key: String = "") -> int:
	_open(prompt, speaker, key)
	mode = "choice"
	selected = 0
	for l in choice_labels:
		l.queue_free()
	choice_labels.clear()
	var width: float = 360.0
	for opt in options:
		width = maxf(width, 60.0 + String(opt).length() * 12.5)
	choice_panel.size = Vector2(width, 24 + options.size() * 36)
	choice_panel.position = Vector2(1076 - width, 448 - choice_panel.size.y)
	for i in options.size():
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 22)
		l.position = Vector2(20, 12 + i * 36)
		l.set_meta("text", Game.fill(String(options[i])))
		choice_panel.add_child(l)
		choice_labels.append(l)
	_refresh_choices()
	choice_panel.hide()
	var index: int = await chosen
	return index


func ask_name(prompt: String, fallback: String) -> String:
	_open(prompt, "", "")
	mode = "name"
	default_name = fallback
	typing = false
	text_label.visible_characters = -1
	name_edit.text = ""
	name_edit.placeholder_text = fallback
	name_edit.position = Vector2(26, 100)
	name_edit.size = Vector2(420, 44)
	name_edit.show()
	name_edit.grab_focus()
	var result: String = await name_entered
	return result


func _on_name_submitted(text: String) -> void:
	if mode != "name":
		return
	var clean: String = text.strip_edges()
	if clean == "":
		clean = default_name
	clean = clean.left(1).to_upper() + clean.substr(1)
	name_edit.release_focus()
	_close()
	name_entered.emit(clean)


func _refresh_choices() -> void:
	for i in choice_labels.size():
		var l: Label = choice_labels[i]
		var marker: String = "> " if i == selected else "   "
		l.text = marker + String(l.get_meta("text"))
		l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if i == selected else Color(0.9, 0.9, 0.9))


func _process(delta: float) -> void:
	clock += delta
	if mode == "":
		return
	if portrait.visible:
		portrait.queue_redraw()
	if mode == "name":
		if Game.debug("auto"):
			_on_name_submitted("")
		return
	var fresh: bool = Engine.get_process_frames() > open_frame
	var confirm: bool = fresh and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"))
	if typing:
		char_progress += delta * CHARS_PER_SEC
		text_label.visible_characters = int(char_progress)
		if confirm or text_label.visible_characters >= text_label.get_total_character_count():
			typing = false
			text_label.visible_characters = -1
			if mode == "choice":
				choice_panel.show()
		return
	if Game.debug("auto"):
		auto_timer += delta
		confirm = auto_timer > 0.05
	match mode:
		"say":
			if confirm:
				_close()
				advanced.emit()
		"choice":
			if Input.is_action_just_pressed("move_up"):
				selected = posmod(selected - 1, choice_labels.size())
				_refresh_choices()
			elif Input.is_action_just_pressed("move_down"):
				selected = posmod(selected + 1, choice_labels.size())
				_refresh_choices()
			elif confirm:
				var pick: int = selected
				_close()
				chosen.emit(pick)
