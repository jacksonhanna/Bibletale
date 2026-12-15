extends CanvasLayer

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
var auto_timer: float = 0.0
var default_name: String = ""
var choice_options: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = $DialoguePanel
	portrait = $DialoguePanel/Portrait
	speaker_label = $DialoguePanel/Speaker
	text_label = $DialoguePanel/Text
	name_edit = $DialoguePanel/NameEdit
	choice_panel = $ChoicePanel
	choice_labels = [
		$ChoicePanel/Option0, $ChoicePanel/Option1, $ChoicePanel/Option2,
		$ChoicePanel/Option3, $ChoicePanel/Option4,
	]
	name_edit.max_length = 14
	name_edit.text_submitted.connect(_on_name_submitted)
	name_edit.hide()
	choice_panel.hide()


func _layout(speaker: String, key: String) -> void:
	portrait_key = key
	portrait.visible = key != ""
	portrait.call("set_portrait", key)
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
	choice_options.clear()
	var width: float = 360.0
	for opt in options:
		var option_text: String = Game.fill(String(opt))
		choice_options.append(option_text)
		width = maxf(width, 60.0 + option_text.length() * 12.5)
		if choice_options.size() > choice_labels.size():
			push_error("Dialogue scene supports at most %d choices." % choice_labels.size())
			return 0
	choice_panel.size = Vector2(width, 24 + options.size() * 36)
	choice_panel.position = Vector2(1076 - width, 448 - choice_panel.size.y)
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
		l.visible = i < choice_options.size()
		if not l.visible:
			continue
		var marker: String = "> " if i == selected else "   "
		l.text = marker + choice_options[i]
		l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if i == selected else Color(0.9, 0.9, 0.9))


func _process(delta: float) -> void:
	if mode == "":
		return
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
				selected = posmod(selected + 1, choice_options.size())
				_refresh_choices()
			elif confirm:
				var pick: int = selected
				_close()
				chosen.emit(pick)
