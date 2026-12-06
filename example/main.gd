extends Control
## Minimal Game Center demo: sign in, submit a score, unlock an achievement, open the dashboard.
## Replace the IDs with the ones you created in App Store Connect.

const BOARD := "com.example.highscore"
const ACHIEVEMENT := "com.example.firstwin"

@onready var status: Label = $Box/Status
var gc: Object


func _ready() -> void:
	$Box/Credit.text = "Game Center plugin by Onibaku (onibaku.co.uk)"
	if not Engine.has_singleton("GodotGameCenter"):
		status.text = "Game Center runs on iOS only."
		return
	gc = Engine.get_singleton("GodotGameCenter")
	gc.authenticated.connect(func(ok: bool, alias: String, error: String):
		status.text = "Signed in as %s" % alias if ok else "Not signed in: %s" % error)
	gc.score_submitted.connect(func(id: String, error: String): status.text = "Score sent to %s %s" % [id, error])
	gc.achievement_reported.connect(func(id: String, error: String): status.text = "Achievement %s %s" % [id, error])
	$Box/Score.pressed.connect(func(): gc.submit_score(BOARD, randi_range(1, 1000)))
	$Box/Achievement.pressed.connect(func(): gc.report_achievement(ACHIEVEMENT, 100.0))
	$Box/Dashboard.pressed.connect(func(): gc.show_dashboard())
	gc.authenticate()
