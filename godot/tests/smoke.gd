# Plays the game headless: menu, new game, prologue, every room (finished by a debug helper,
# with events forced on), the flashback and the ending. Godot exits 0 even after script
# errors, so CI greps the log for "SCRIPT ERROR" / "ERROR:" as well as this exit code.
extends SceneTree

var main: Node
var failures := 0


func _initialize() -> void:
	_run()


## Waits in game time (headless runs uncapped, so frame counts mean nothing).
func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)
	await process_frame


func _close_dialogs() -> void:
	for i in 6:
		# Runs before autoloads exist at compile time, so game classes are reached through nodes.
		if not _screen().call("modal_open"):
			return
		await _press("ui_cancel")
		await _wait(0.3)


func _check(cond: bool, what: String) -> void:
	if cond:
		print("ok   ", what)
	else:
		failures += 1
		printerr("FAIL ", what)


func _screen() -> Node:
	return main.get("current")


## Every character the game can show must exist in the font that draws it (or its
## fallback). A web export has no system fonts, so a missing glyph shows as a box there.
func _check_fonts() -> void:
	var text := "()%/:+-!?.,'\"0123456789"
	for f: String in ["rooms", "story", "game"]:
		text += JSON.stringify(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f)))
	var scripts: Array[String] = [
		"res://scenes/room/room.gd", "res://scenes/room/hud/hud.gd",
		"res://scenes/room/tool_system.gd", "res://scenes/ui/dialogs/pause_dialog.gd",
	]
	for path in scripts:
		text += FileAccess.get_file_as_string(path)
	var theme: Theme = load("res://resources/theme/main_theme.tres")
	var fonts: Array[Font] = [theme.default_font, theme.get_font("font", "DisplayLabel")]
	for font in fonts:
		var chain: Array[Font] = [font]
		chain.append_array(font.fallbacks)
		if font is FontVariation:
			chain.append((font as FontVariation).base_font)
		var missing := ""
		for i in text.length():
			var c := text.unicode_at(i)
			if c < 32 or c == 127 or missing.contains(char(c)):
				continue
			var ok := false
			for f in chain:
				ok = ok or (f != null and f.has_char(c))
			if not ok:
				missing += char(c)
		var note := "" if missing == "" else " (missing: %s)" % missing
		_check(missing == "", "font %s draws every character%s" % [font.resource_path.get_file(), note])


func _run() -> void:
	_check_fonts()
	var gs: Node = root.get_node("GameState")
	gs.call("new_game")
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	main = packed.instantiate()
	root.add_child(main)
	await _wait(1.00)
	_check(_screen() != null and String(_screen().name).begins_with("Menu"), "menu shows")

	# Prologue: skip through.
	main.call("go", "Story", {"which": "intro"}, 0.2)
	await _wait(1.00)
	_check(String(_screen().name).begins_with("Story"), "prologue shows")
	await _press("ui_cancel")
	await _wait(1.50)

	var db: Node = root.get_node("Db")
	for id: String in db.get("room_order"):
		main.call("go", "Room", {"room": id}, 0.2)
		await _wait(1.5)
		var room := _screen()
		_check(String(room.name).begins_with("Room"), "room %s loads" % id)
		for z: Node in room.get("zones"):
			var grimy := false
			for c in z.get_children():
				grimy = grimy or c.get("remaining") != null
			_check(z.call("is_dirty") == grimy, "%s/%s refuses items only while dirty" % [id, z.name])
		for t: Node in room.find_children("Tanaman*", "", true, false):
			for c in t.get_children():
				_check(c.get("remaining") == null, "%s/%s has no dirt on the plant" % [id, t.name])
		# The first-time tutorial opens after 1.7 s.
		await _wait(2.5)
		await _close_dialogs()
		room.call("debug_events")
		await _wait(4.0)
		await _close_dialogs()
		room.call("debug_end_events")
		await _wait(1.0)
		await _close_dialogs()
		# Finishing can wake an event (the cat comes at 85%), which undoes some work: repeat.
		for attempt in 4:
			room.call("debug_end_events")
			room.call("debug_finish")
			await _wait(3.0)
			await _close_dialogs()
			if room.get("finished"):
				break
		# Celebration, then the result card (closes by itself after 6 s).
		await _wait(2.0)
		await _press("ui_accept")
		await _wait(2.0)
		# Flashback: Esc skips it.
		for i in 10:
			if not room.get("ctx").get("cinematic"):
				break
			await _press("ui_cancel")
			await _wait(1.0)
		await _wait(2.0)
		_check(gs.call("is_completed", id), "room %s completes" % id)
		_check(not room.get("ctx").get("cinematic"), "room %s flashback ends" % id)

	main.call("go", "Story", {"which": "ending"}, 0.2)
	await _wait(1.00)
	await _press("ui_cancel")
	await _wait(2.00)
	_check(String(_screen().name).begins_with("TitleCard"), "title card after the ending")
	print("smoke failures: %d" % failures)
	quit(1 if failures > 0 else 0)
