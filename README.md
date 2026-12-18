# Football Empire

Single-player 3D football prototype built with Godot 4.7.2 and GDScript. All clubs, player data, kit designs, models, stadium geometry, menu graphics and synthesized cues are original procedural content.

## Windows download

[Download FootballEmpire-Windows.zip](https://github.com/celestinkasongo123-afk/Football-Empire/raw/refs/heads/downloads/FootballEmpire-Windows.zip) or open [the downloads branch](https://github.com/celestinkasongo123-afk/Football-Empire/tree/downloads) and select the ZIP, then **Download raw file**. Sign in with an account that can access the repository. The green Code button on main downloads the source.

## Play

On Windows x64 extract the entire release ZIP and launch FootballEmpire.exe. The executable is unsigned. From source run `godot --path .` at the repository root. Use F11 for fullscreen. Navigate with arrows or D-pad and Enter or A.

Choose **Player Career** to play as Northport FC's No. 10. Create a player with a name, complexion, hairstyle, boots and play style. Choose Playmaker for passes, Finisher for shooting or Sprinter for speed. Train once each round, then play or simulate. Press pass while a teammate has possession to request the ball. **Manager Career** allows starting XI changes and control of the blue team. **Kick Off** launches an exhibition. Blue attacks right in Broadcast and forward in Chase. Each half lasts about 90 seconds of active play. The pause screen shows live statistics and lets you change tactics until the end of the match. The Season tab tracks your target and rewards.

| Action | Keyboard | Xbox layout |
|---|---|---|
| Move and aim | WASD or arrows | Left stick / D-pad |
| Sprint | Shift | RB |
| Pass or call | J | A |
| Shoot | K | B |
| Lofted pass | L | X |
| Tackle | Space | Y |
| Switch in team modes | Q | LB |
| Camera | C | View |
| Pause | Esc | Start |

Each career autosaves separately under Godot's user data directory. On Windows this is normally `%APPDATA%\Godot\app_userdata\Football Empire`. Leaving an unfinished match discards that match.

## Validate and export

Run from this directory on Linux with Godot on PATH.

```sh
godot --headless --import
tests/run.sh
tests/package.sh
```

Install the matching official Windows x86_64 templates first for export. Bundle the Godot license and third-party notices with releases. To capture a rendered test with an active X display, use a fresh directory for the test saves.

```sh
mkdir -p build/shots
XDG_DATA_HOME=$(mktemp -d) FE_TEST=1 FE_CAPTURE="$PWD/build/shots" godot --resolution 1920x1080 --audio-driver Dummy --script tests/flow.gd
```

See [features](FEATURES.md), [architecture](ARCHITECTURE.md), [limitations](BUGS.md) and [changes](CHANGELOG.md).
