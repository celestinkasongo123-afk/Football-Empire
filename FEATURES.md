# Football Empire 0.2.0

## Play

- Single-player Kick Off, Player Career and Manager Career. Keyboard, Xbox-style gamepad mappings, mouse menus, controls reference, fullscreen toggle, pause and resume.
- 11v11 on a 105 × 68 metre pitch with a 4-3-3 shape. Two approximately 90-second halves, half-time stamina recovery and a compressed 90-minute clock.
- Accelerating movement, stamina-limited sprints, dribbling, aimed receiver selection, passes, lofts, calling for the ball, shooting assistance, tackles and manual or automatic team switching outside Player Career.
- Gravity, drag, ground friction, bounce, rolling rotation, goal-frame rebounds, goals, kick-offs, throw-ins, corners, goal kicks, reception offside, dangerous rear challenges, free kicks and penalties. Restarts are simplified.
- Formation movement, attacking runs, pressure, marking, passing lane checks, late opponent adjustments, keeper interceptions, saves and parries. Change between Contain, Balanced and Attack before a fixture or at pause.
- Stadium matchday view, broadcast and chase cameras, minimap, score, clock, player and energy indicators, event messages, pause stats and full-time summaries. Original synthesized kicks, whistle and celebration.
- Procedural articulated athletes with numbered shirts, kit detailing, run and strike animation, moving feet and heads. Batched stands and crowd, goal nets, pitch markings, turf shader, shadows, roof structure, skyline, floodlights and branded screens.

## Careers

- Player Career controls Northport FC's No. 10. Name your player, choose among four complexions, hairstyles and boot colours, then rotate and zoom the 3D preview. Choose Playmaker, Finisher or Sprinter for passing, shooting or sprint benefits.
- Manager Career controls the team. Choose a starting XI from 18, change tactics, train, play or simulate. Roster ratings influence live movement and simulation.
- Season targets start at 10 goal contributions or 28 manager points. Training, performances, objectives and titles raise ratings. The Season tab shows progress, titles, targets met and recent previous finishes.
- A fictional 12-team league includes 216 players, 22 rounds per season, standings, results, aging, player replacement, historical league archive and season records. Separate local autosaves retain career and simulation state.

## Verified in this build

Godot 4.7.2 on Linux passed four headless suites through tests/run.sh.

1. Career tests covered a 132-fixture season, deterministic continuation, separate slots, customization, targets, titles, rollover, version 1 migration and rejection of malformed roster data.
2. Match checks covered 22 players, a finisher shot, keeper parry, penalty award, offside flag, frame rebound, pass, forced goal and full-time completion. The scripted match finished 1–6 with shots 1–8 and pass attempts 35–108. These scripted events and an idle human player make this unsuitable as a balance benchmark.
3. Input checks exercised a camera switch, lofted pass and shot with synthetic keyboard and gamepad events.
4. UI flow covered player creation, simulation, training, kickoff, movement, pause tactics, forced full time, reload, manager lineup persistence and exhibition exit.

The rendered UI flow also passed in Compatibility on Mesa llvmpipe software OpenGL. Nine screenshots were captured at 1920×1080. Windows package checks covered x64 PE format, ZIP integrity, extraction, byte comparison and embedded project loading through Linux Godot. The embedded match ran for 120 physics frames with 22 players. See BUGS.md for unverified behavior.
