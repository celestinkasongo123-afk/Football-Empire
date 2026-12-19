# Football Empire 0.5.0

Single-player 3D football prototype built with Godot 4.7.2 and GDScript. The leagues and players are fictional. The game uses original procedural models, match animation, stadium geometry, synthesized cues, generated menu artwork and OFL fonts.

## Windows download

[Download FootballEmpire-Windows.zip](https://github.com/celestinkasongo123-afk/Football-Empire/raw/refs/heads/downloads/FootballEmpire-Windows.zip) or open [the downloads branch](https://github.com/celestinkasongo123-afk/Football-Empire/tree/downloads) and select the ZIP, then **Download raw file**. Sign in with an account that can access the repository. The green Code button on main downloads the source.

## Play

On Windows x64 extract the entire release ZIP and launch FootballEmpire.exe. The executable is unsigned. From source run `godot --path .` at the repository root. Use F11 for fullscreen. Navigate with arrows, D-pad or left stick. Enter or A selects. Esc or B goes back. Start pauses the match. Text entry requires a keyboard.

**Crossing Practice** opens eight plays from alternating wings. Use L or X on the starting spot to cross immediately, or move first to pick your angle. Follow the attack for up to seven seconds. Your teammate can attempt a header or volley. The drill counts completed crosses and goals separately and does not change your career.

**New careers** let you select a league and club. Activate either row to cycle its choices. The Crown, Solano and Alpine leagues each contain 12 fictional clubs. Continuing an older save keeps your club in the Crown League. Each career simulates its selected league.

**Player Career** follows your created footballer. Appearance and Biography let you customize a prospect, young professional or established player. Choose your outfield role, preferred foot and playing style. Train in Development, review offers in Transfers, then play or simulate fixtures. Legacy opens league rankings, awards and news. Saves lets you keep a manual checkpoint alongside the autosave.

**Manager Career** lets you pick a starting XI. In Squad select a starter and a compatible reserve to swap them. In either career select a card and move to another to compare attributes. During a match, open Pause → Substitutions. Select an available player and a reserve to make one of five changes. **Kick Off** lets you select two clubs across all three leagues. A change strip appears automatically when shirts clash.

Your team attacks right in Broadcast, Tele, Dynamic and Tactical, and forward in Chase and Pro. Each half lasts about 90 seconds of active play plus stoppages. Pause for tactical changes, the individual match report, an instant replay or settings. Use C or View to cycle replay angles.

| Action | Keyboard | Xbox layout |
|---|---|---|
| Move and aim | WASD or arrows | Left stick / D-pad |
| Sprint | Shift | RB |
| Pass or call | J | A |
| Shoot | K | B |
| Cross from wide attacking positions or lofted pass | L | X |
| Through ball or tackle | Space | Y |
| Lofted through ball | Q + L | LB + X |
| Driven pass | Shift + J | RB + A |
| Power shot | Shift + K | RB + B |
| Shield or jockey | Ctrl | LT |
| Finesse shot | Ctrl + K | LT + B |
| Chip shot | Q + K | LB + B |
| Header or volley on a high incoming pass | Hold K | Hold B |
| Sliding tackle | L | X |
| Switch in team modes | Q | LB |
| Camera | C | View |
| Pause | Esc | Start |

Before upgrading, copy your existing save folder if you want to keep playing on an older build. Saving in 0.5.0 writes version 3 files. Each career autosaves separately under Godot's user data directory. On Windows this is normally `%APPDATA%\Godot\app_userdata\Football Empire`. Leaving an unfinished match discards that match.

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

For the crossing drill screenshots, repeat the capture command with `tests/practice.gd`. Use the same clean user data setup with `FE_FRAMES` pointing to an empty folder for `tests/record.gd` or `tests/record_cross.gd`. Encode the resulting numbered JPEGs at 20 frames per second.

See [test results](TESTS.md), [data sources](DATA_SOURCES.md), [features](FEATURES.md), [architecture](ARCHITECTURE.md), [limitations](BUGS.md) and [changes](CHANGELOG.md).
