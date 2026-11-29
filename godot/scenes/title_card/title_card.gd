extends Control
## The end: the logo settles in on a warm page with drifting motes, then the thank-you,
## the team's name and a hint. Returns to the menu by itself or on a click.

const HOLD := 9.0

var args: Dictionary = {}
var main: Node
var _leaving := false


func _ready() -> void:
	var c: Dictionary = Db.story.get("credits", {})
	(%Thanks as Label).text = String(c.get("thanks", ""))
	var team := String(c.get("teamName", ""))
	(%Byline as Label).text = ("oleh " + team) if team != "" else ""
	var motion := Settings.screen_shake
	(%Motes as CPUParticles2D).emitting = motion
	(%Motes as CPUParticles2D).visible = motion

	var logo := %Logo as Control
	logo.pivot_offset = logo.custom_minimum_size / 2.0
	for n: CanvasItem in [logo, %Divider, %Thanks, %Byline, %Hint]:
		n.modulate.a = 0.0
	logo.scale = Vector2(0.94, 0.94)

	var t := create_tween().set_parallel()
	t.tween_property(logo, "modulate:a", 1.0, 1.4).set_delay(0.3)
	t.tween_property(logo, "scale", Vector2.ONE, 1.8).set_delay(0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(%Divider, "modulate:a", 1.0, 0.8).set_delay(1.5)
	t.tween_property(%Thanks, "modulate:a", 1.0, 1.0).set_delay(2.0)
	t.tween_property(%Byline, "modulate:a", 1.0, 1.0).set_delay(2.8)
	t.tween_property(%Hint, "modulate:a", 0.75, 1.0).set_delay(4.0)
	if motion:
		t.chain().tween_callback(_breathe.bind(logo))

	await get_tree().create_timer(HOLD).timeout
	_leave()


## A slow, small swell so the logo does not sit dead still while the page holds.
func _breathe(logo: Control) -> void:
	if not is_inside_tree():
		return
	var b := create_tween().set_loops()
	b.tween_property(logo, "scale", Vector2(1.015, 1.015), 2.2).set_trans(Tween.TRANS_SINE)
	b.tween_property(logo, "scale", Vector2.ONE, 2.2).set_trans(Tween.TRANS_SINE)


func _leave() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	main.go("Menu", {}, 1.2)


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if (mb != null and mb.pressed) or event.is_action_pressed("ui_accept"):
		_leave()
