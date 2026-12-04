extends Node

# Drives the game through real input actions. Run with:
#   Godot --headless --path . -- --phase=garden --inputtest=garden
#   Godot --headless --path . -- --phase=fall --room=1,1 --inputtest=fall

var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _world() -> Node:
	return get_parent().current


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _hold_until(action: String, done: Callable, max_seconds: float) -> bool:
	Input.action_press(action)
	var t: float = 0.0
	while not done.call() and t < max_seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.action_release(action)
	await _frames(2)
	return done.call()


func _press_through_dialogue(max_taps: int) -> void:
	var taps: int = 0
	while (Game.frozen() or Dialogue.mode != "") and taps < max_taps:
		await _tap("interact")
		taps += 1


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures.append(label)


func _run() -> void:
	await _frames(5)
	match String(Game.debug_args["inputtest"]):
		"garden":
			await _garden()
		"fall":
			await _fall()
	print("INPUT_TEST_DONE failures=%d" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)


func _garden() -> void:
	var w: Node = _world()
	await _press_through_dialogue(40)
	_check(not Game.frozen(), "opening dialogue can be dismissed with E")
	var sheep: Node2D = null
	for a in w.animals:
		if a.species == "sheep":
			sheep = a
	var near := func() -> bool: return w.prompt_target == sheep
	await _hold_until("move_left", near, 4.0)
	_check(w.prompt_target == sheep, "walking left brings Adam next to the sheep")
	await _tap("interact")
	_check(Dialogue.mode == "say", "E starts the naming conversation")
	var taps: int = 0
	while Dialogue.mode != "choice" and taps < 10:
		await _tap("interact")
		taps += 1
	_check(Dialogue.mode == "choice", "naming choice menu appears")
	var menu_open := func() -> bool: return Dialogue.choice_panel.visible
	var waited: int = 0
	while not menu_open.call() and waited < 600:
		await _frames(1)
		waited += 1
	await _tap("move_down")
	await _tap("interact")
	await _press_through_dialogue(10)
	_check(Game.names.get("sheep", "") == "Woolly", "second menu option names the sheep Woolly (got %s)" % Game.names.get("sheep", "none"))
	await _frames(20)
	_check(Dialogue.mode == "" and not Game.frozen(), "dismissing the last line with E does not reopen the conversation")
	var up := func() -> bool: return w.player.position.y < 330
	await _hold_until("move_up", up, 4.0)
	var west := func() -> bool: return w.room == w.WEST
	var moved: bool = await _hold_until("move_left", west, 8.0)
	_check(moved, "walking off the west edge loads the Western Wood")


func _fall() -> void:
	var w: Node = _world()
	await _press_through_dialogue(10)
	var t: float = 0.0
	while not Game.in_battle and t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	_check(Game.in_battle, "standing in a sight cone leads to a battle")
	_check(Game.shame > 20.0, "being seen raises shame")
	var battle: Node = null
	for c in w.get_children():
		if c.has_signal("finished") and c.get("species") != null:
			battle = c
	var guard: int = 0
	var menus: int = 0
	while Game.in_battle and guard < 400:
		guard += 1
		if battle.state == "menu":
			var want: int = 1 if menus == 0 else 2
			menus += 1
			while battle.menu_index != want:
				await _tap("move_right")
			await _tap("interact")
		elif battle.state == "message":
			await _tap("interact")
		else:
			await _frames(5)
	_check(not Game.in_battle, "CALL NAME, then RUN, ends the battle")
	var stunned: bool = false
	for a in w.animals:
		if a.state == "stunned":
			stunned = true
	_check(stunned, "the animal Adam ran from is stunned")
