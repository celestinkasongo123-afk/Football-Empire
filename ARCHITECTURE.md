# Architecture

- `main.tscn` loads `main.gd`. The root owns a persistent CanvasLayer, the current career and one optional match. Screen transitions replace the controls. Pausing disables the match subtree while keeping menus active. A finished signal advances a career once, before displaying results.
- `career/career.gd` implements a seeded roster generator, rotating league schedule, round simulation and versioned Variant data in user://. Saves write to a temporary file before rename. Object deserialization is disabled. Keep the FIELDS schema compatible or migrate it explicitly. Fixture order follows the calendar. Live result arguments always put Northport first.
- `game/match.gd` owns a fixed-step simulation in metres on the XZ plane. Indices 0–10 attack +X and 11–21 attack −X. Each side begins with a keeper. Possession identifies a dribbler or uses −1 for free flight. The controller evaluates movement, contact, ball motion and camera position in that order. Roster order supplies the starting XI. Team indices also drive the radar.
- `game/controls.gd` registers keyboard, stick and button actions at startup. `game/audio.gd` builds short mono PCM samples.
- `world/` generates the stadium, articulated footballers and panelled ball in code. Static batches use MultiMesh. The stadium owns lighting. `ui/` draws menu artwork and radar.
- `tests/run.sh` runs isolated SceneTree suites. Build products are excluded from Git. The Windows export preset embeds the game pack and excludes tests.

## Version 0.2.0

- Player creation uses an isolated transparent SubViewport in ui/player_preview.gd. The preview and match use the same athlete generator. Cosmetic and play-style indices are saved on the No. 10 roster entry.
- The matchday preview keeps the match subtree disabled until kickoff. A pause-menu tactic overrides the live strategy without changing the career default. Match statistics track fouls and saves by team.
- Save version 2 includes season objectives, title counters and season logs. The loader migrates version 1, validates rosters and restores the RNG before resuming.
- tests/package.sh creates an unsigned x64 Windows ZIP, extracts it and runs tests/packtest.gd against the embedded pack using Linux Godot. The downloads branch holds distribution files separately from the source on main.
