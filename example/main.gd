extends Control
## Game Center demo: one button per call. Replace the IDs with the ones you created in App Store Connect.

const BOARD := "com.example.highscore"
const ACHIEVEMENT := "com.example.firstwin"

@onready var status: Label = $Box/Status
var gc: Object
var access_point := false


func _ready() -> void:
	$Box/Credit.text = "Game Center plugin by Onibaku (onibaku.co.uk)"
	if not Engine.has_singleton("GodotGameCenter"):
		status.text = "Game Center runs on iOS only."
		return
	gc = Engine.get_singleton("GodotGameCenter")
	gc.authenticated.connect(func(ok: bool, alias: String, error: String):
		status.text = "Signed in as %s" % alias if ok else "Not signed in: %s" % error)
	gc.score_submitted.connect(func(id: String, error: String): status.text = "Score sent to %s %s" % [id, error])
	gc.player_score_loaded.connect(func(id: String, score: int, rank: int, error: String):
		status.text = "%s: score %d, rank %d %s" % [id, score, rank, error])
	gc.achievement_reported.connect(func(id: String, error: String): status.text = "Achievement %s %s" % [id, error])
	gc.achievements_loaded.connect(func(progress: Dictionary, error: String): status.text = "Progress: %s %s" % [progress, error])
	gc.achievements_reset.connect(func(error: String): status.text = "Achievements reset %s" % error)
	gc.identity_signature_fetched.connect(func(identity: Dictionary, error: String):
		status.text = "Identity: %s %s" % [identity.keys(), error])
	$Box/Score.pressed.connect(func(): gc.submit_score(BOARD, randi_range(1, 1000)))
	$Box/Achievement.pressed.connect(func(): gc.report_achievement(ACHIEVEMENT, 100.0))
	$Box/Dashboard.pressed.connect(func(): gc.show_dashboard())
	_button("My best score", func(): gc.load_player_score(BOARD))
	_button("Show leaderboard", func(): gc.show_leaderboard(BOARD))
	_button("Show achievements", func(): gc.show_achievements())
	_button("Load achievements", func(): gc.load_achievements())
	_button("Reset achievements", func(): gc.reset_achievements())
	_button("Toggle access point", _toggle_access_point)
	_button("Identity signature", func(): gc.fetch_identity_signature())
	gc.authenticate()


func _toggle_access_point() -> void:
	access_point = not access_point
	gc.set_access_point(access_point, "top_right")


func _button(label: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.pressed.connect(on_press)
	$Box.add_child(b)
	$Box.move_child(b, $Box/Credit.get_index())
