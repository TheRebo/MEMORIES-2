class_name CreditsDialog
extends Modal
## Game title, the team on a paper card, and a thank-you line (from data/story.json).

const SCENE_PATH := "res://scenes/ui/dialogs/credits_dialog.tscn"

@onready var _game_title: Label = %GameTitle
@onready var _team: VBoxContainer = %Team
@onready var _thanks: Label = %Thanks


static func make() -> CreditsDialog:
	return (load(SCENE_PATH) as PackedScene).instantiate()


func build() -> void:
	var c: Dictionary = Db.story.get("credits", {})
	_game_title.text = String(c.get("title", "MEMORIES"))
	(%Heading as Label).text = String(c.get("teamName", "Tim"))
	for n: String in c.get("team", []):
		var l := UI.label(n, "PaperDisplayLabel", 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_team.add_child(l)
	_thanks.text = String(c.get("thanks", ""))
	(%Back as Button).pressed.connect(close)
