# Changelog

## 1.2.0 (2026-12-15)

- New: `fetch_identity_signature`, Apple's identity-verification signature (base64 signature and salt, key URL, timestamp, team and game player IDs) for server sign-in.

## 1.1.0 (2026-12-14)

- New: `load_player_score`, `load_achievements`, `reset_achievements`, `show_leaderboard`, `show_achievements` and `set_access_point`.
- `show_dashboard` now opens Apple's Game Center sheet directly.
- Licence is now plain MIT; credit is appreciated, not required.

## 1.0.0 (2026-12-06)

- First release for Godot 4.7 on iOS 17+: sign-in, leaderboard scores, achievements, the Game Center dashboard and a `credit()` helper.
- Empty macOS stub so desktop and editor runs load without errors.
