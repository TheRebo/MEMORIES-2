# Store-page screenshots at full 1280x720, saved as PNG files next to project.godot
# (itch_*.png). Needs a display: run under xvfb with the opengl3 driver.
extends SceneTree

var main: Node


func _initialize() -> void:
	_run()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _press(action: String) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		Input.parse_input_event(e)
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://") + "itch_%s.png" % name
	img.save_png(path)
	# Also printed as base64 between markers, for when the artifact cannot be fetched.
	var b64 := Marshalls.raw_to_base64(img.save_png_to_buffer())
	print("ITCH-BEGIN ", name)
	var i := 0
	while i < b64.length():
		print("ITCH ", b64.substr(i, 3000))
		i += 3000
	print("ITCH-END ", name)


func _close(room: Node) -> void:
	for i in 6:
		if not room.call("modal_open"):
			await _wait(0.8)
			if not room.call("modal_open"):
				return
		await _press("ui_cancel")
		await _wait(0.4)


func _screen() -> Node:
	return main.get("current")


func _enter(id: String, notes: bool) -> Node:
	root.get_node("Settings").set("notes_open", notes)
	main.call("go", "Room", {"room": id}, 0.2)
	await _wait(2.6)
	var room := _screen()
	await _close(room)
	return room


func _run() -> void:
	root.get_node("GameState").call("new_game")
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	main = packed.instantiate()
	root.add_child(main)
	await _wait(2.0)

	main.call("go", "Story", {"which": "intro"}, 0.2)
	await _wait(6.0)
	await _shot("story_bus")
	for i in 3:
		await _press("ui_accept")
		await _wait(0.5)
		await _press("ui_accept")
		await _wait(3.5)
		await _shot("story_%d" % i)

	# Living room, about half clean, with the notes open.
	var room := await _enter("living_room", true)
	room.call("debug_finish", 40)
	await _wait(2.5)
	await _shot("living_half")
	room.call("debug_start_event", "cat")
	await _wait(3.0)
	await _close(room)
	await _wait(2.0)
	await _shot("living_cat")
	room.call("debug_end_events")
	for attempt in 4:
		room.call("debug_end_events")
		room.call("debug_finish")
		await _wait(3.0)
		if room.get("finished"):
			break
	await _wait(1.0)
	await _press("ui_accept")
	for i in 12:
		await _wait(1.6)
		await _shot("flashback_%02d" % i)
		await _press("ui_accept")

	# Kitchen in a power cut, lit by candles.
	room = await _enter("kitchen", false)
	room.call("debug_finish", 45)
	await _wait(1.5)
	room.call("debug_start_event", "blackout")
	await _wait(2.5)
	await _close(room)
	room.call("debug_place_candle", Vector2(330, 250))
	room.call("debug_place_candle", Vector2(720, 300))
	await _wait(2.5)
	await _shot("kitchen_candles")
	room.call("debug_end_events")
	await _wait(1.0)
	room.call("debug_start_event", "rain")
	await _wait(2.5)
	await _close(room)
	await _wait(3.0)
	await _shot("kitchen_rain")
	room.call("debug_end_events")

	# Grandma's room in the gale.
	room = await _enter("bedroom", false)
	room.call("debug_finish", 50)
	await _wait(1.5)
	room.call("debug_start_event", "wind")
	await _wait(2.5)
	await _close(room)
	await _wait(7.0)
	await _shot("bedroom_wind")
	quit(0)
