# Architecture

- `main.tscn` loads `main.gd`. The root owns a persistent CanvasLayer, the current career and one optional match. Screen transitions replace the controls. Pausing disables the match subtree while keeping menus active. A finished signal advances a career once, before displaying results.
- `career/career.gd` implements a seeded roster generator, rotating league schedule, round simulation and versioned Variant data in user://. Saves write to a temporary file before rename. Object deserialization is disabled. Keep the FIELDS schema compatible or migrate it explicitly. Fixture order follows the calendar. Live result arguments always put Northport first.
- `game/match.gd` owns a fixed-step simulation in metres on the XZ plane. Indices 0–10 attack +X and 11–21 attack −X. Each side begins with a keeper. Possession identifies a dribbler or uses −1 for free flight. The controller evaluates movement, contact, ball motion and camera position in that order. Roster order supplies the starting XI. Team indices also drive the radar.
- `game/controls.gd` registers keyboard, stick and button actions at startup. `game/audio.gd` builds short mono PCM samples.
- `world/` generates the stadium, articulated footballers and panelled ball in code. Static batches use MultiMesh. The stadium owns lighting. `ui/` draws menu artwork and radar.
- `tests/run.sh` runs isolated SceneTree suites. Build products are excluded from Git. The Windows export preset embeds the game pack and excludes tests.
