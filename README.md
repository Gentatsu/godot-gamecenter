# Game Center for Godot 4.7

**Credit line (required, paste into your credits, about or licences screen):**

```
Game Center plugin by Onibaku (onibaku.co.uk)
```

Apple Game Center for Godot 4.7 iOS games, as a GDExtension: sign-in, leaderboards, achievements and the Game Center dashboard. Made by Onibaku, https://onibaku.co.uk

Licence: **MIT with Attribution** (see [LICENSE](LICENSE)). It's MIT plus one condition: show the credit line above somewhere players can find it. No splash screen, ad or anything forced on players is needed. `GodotGameCenter.credit()` returns the line so you can drop it into a credits label.

## Install

1. Download `godot-gamecenter-<version>.zip` from [Releases](../../releases) and unzip it into your project, so you have `res://addons/godot-gamecenter/`.
2. In your iOS export preset, tick **Entitlements > Game Center** (`entitlements/game_center=true`).
3. In App Store Connect, open your app's **Game Center** section and create the leaderboards and achievements you'll use.
4. Export for iOS as usual. The plugin's framework is embedded automatically.

Needs Godot 4.7 and iOS 17 or later. On desktop the plugin loads an empty stub, so `Engine.has_singleton("GodotGameCenter")` is false and your game keeps running.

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
| `report_achievement(id, percent = 100.0)` | Shows Apple's banner on completion; emits `achievement_reported(id, error)`. |
| `show_dashboard()` | Opens the Game Center dashboard. |
| `credit() -> String` | The credit line above. |

`error` is an empty string on success.

[example/](example) is a minimal project with buttons for each call. Set your bundle ID and IDs, then export it to a device.

## Build from source

Needs Xcode and SCons (`brew install scons`).

```sh
./build.sh   # clones godot-cpp at a pinned commit, then builds iOS debug/release and the macOS stub
```

The output lands in `addons/godot-gamecenter/bin/`.
