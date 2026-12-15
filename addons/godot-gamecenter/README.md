# Game Center for Godot 4.7

Apple Game Center for Godot 4.7 iOS games, as a GDExtension: sign-in, leaderboards, achievements, Apple's Game Center screens and the access point. No Xcode project edits and no Swift.

Made by [Onibaku](https://onibaku.co.uk). MIT licensed, free to use in commercial games.

## Install

1. Download `godot-gamecenter-<version>.zip` from [Releases](../../releases) (or the Godot Asset Library) and unzip it into your project, so you have `res://addons/godot-gamecenter/`.
2. In your iOS export preset, tick **Entitlements > Game Center** (`entitlements/game_center=true`).
3. In App Store Connect, open your app's **Game Center** section and create the leaderboards and achievements you'll use.
4. Export for iOS as usual. The plugin's framework is embedded automatically.

Needs Godot 4.7 and iOS 17 or later, on a real device (Godot's iOS templates don't run in the Simulator). On desktop the plugin loads an empty stub, so `Engine.has_singleton("GodotGameCenter")` is false and your game keeps running.

## Use

```gdscript
var gc: Object

func _ready() -> void:
	if not Engine.has_singleton("GodotGameCenter"):
		return  # not iOS
	gc = Engine.get_singleton("GodotGameCenter")
	gc.authenticated.connect(func(ok, alias, error): print("Game Center: ", ok, " ", alias, " ", error))
	gc.authenticate()  # never blocks play; Game Center shows its own sign-in sheet if needed

func on_game_over(score: int) -> void:
	if gc and gc.is_authenticated():
		gc.submit_score("com.example.highscore", score)
		gc.report_achievement("com.example.firstwin", 100.0)
```

| Method | What it does |
|---|---|
| `authenticate()` | Starts sign-in; emits `authenticated(success, alias, error)`. |
| `is_authenticated() -> bool` | Whether the local player is signed in. |
| `player_alias() -> String` | The player's Game Center name, or `""`. |
| `submit_score(board_id, score)` | Emits `score_submitted(board_id, error)`. |
| `load_player_score(board_id)` | Emits `player_score_loaded(board_id, score, rank, error)`; rank 0 means no score yet. |
| `report_achievement(id, percent = 100.0)` | Shows Apple's banner on completion; emits `achievement_reported(id, error)`. |
| `load_achievements()` | Emits `achievements_loaded(progress, error)`, a `{id: percent}` dictionary. |
| `reset_achievements()` | Clears the player's progress (for testing); emits `achievements_reset(error)`. |
| `show_dashboard()` | Opens the Game Center dashboard. |
| `show_leaderboard(board_id)` | Opens one leaderboard. |
| `show_achievements()` | Opens the achievements list. |
| `set_access_point(visible, corner = "top_left")` | Shows or hides Apple's Game Center badge: `top_left`, `top_right`, `bottom_left` or `bottom_right`. |
| `fetch_identity_signature()` | Apple's identity-verification signature, so your server can prove who the player is; emits `identity_signature_fetched(identity, error)`. |
| `credit() -> String` | A credit line for your credits screen (optional). |

`error` is an empty string on success. Signals always arrive on the main thread.

### Server sign-in

`identity` holds `public_key_url`, `signature` and `salt` (both base64), `timestamp` (Apple's milliseconds, an int), `player_id` (the `teamPlayerID` Apple signed, same as `team_player_id`), `game_player_id` and `alias`. It's empty when `error` isn't. Send it to your server, which fetches the certificate at `public_key_url` (check it's on `apple.com`) and verifies the RSA-SHA256 `signature` over `player_id` + bundle ID + `timestamp` (8 bytes, big-endian) + `salt`. The signature is fresh for a few minutes, so fetch one per sign-in.

```gdscript
gc.identity_signature_fetched.connect(func(identity: Dictionary, error: String):
	if error.is_empty():
		$HTTPRequest.request(SERVER + "/session", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(identity)))
gc.fetch_identity_signature()
```

[example/](example) is a small project with a button for each call. Set your bundle ID and IDs, then export it to a device.

## Credit

Not required, but appreciated: a line in your credits such as `Game Center plugin by Onibaku (onibaku.co.uk)` (that's what `credit()` returns). To cite it in a paper or write-up, use GitHub's "Cite this repository" button (from [CITATION.cff](CITATION.cff)).

## Build from source

Needs Xcode and SCons (`brew install scons`).

```sh
./build.sh   # clones godot-cpp at a pinned commit, then builds iOS debug/release and the macOS stub
```

The output lands in `addons/godot-gamecenter/bin/`.
