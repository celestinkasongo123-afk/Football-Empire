# Verification for 0.5.0

Tested with Godot 4.7.2 on Linux. Run `godot --headless --import` then `tests/run.sh` from the project root. Each suite gets an isolated save directory. The runner fails on engine errors as well as nonzero exits.

## Headless results

All fifteen suites passed.

| Suite | Checks |
|---|---|
| career_test | Training, objectives, season rollover, seeded continuations, slot separation, transfers, budgets, contracts, version 1 and 2 migration, malformed roster rejection, checksum corruption, manual restore and backup restore |
| legacy_test | 388 generated league goals and 277 assists reconciled with results, individual minutes, role filters, scoring streaks, annual honours, history after reload |
| athlete_test | Detailed and match head mesh normals, reuse, appearance, height and weight, shirt, preview, eight action overlays, leg motion and ball geometry |
| match_test | Full 11v11 match, forced scoring and parry scenarios, offside flag, penalty trigger, frame rebound, team totals, stoppage time, cards, shot and pass variants, headers and volleys |
| cross_test | Eight controlled 22-player deliveries, eight isolated flights, two AI crossing decisions, speed and distance caps, receiver and bounce checks |
| practice | Both flanks, four widths, input, completion counting, camera zoom, restart, pause and exit |
| navigation | Directional focus traversal on nine screens including all 19 squad controls and 20 dashboard controls |
| cameras_test | Six modes, framing and zoom, replay ring wrap, pose interpolation, visibility and state restoration |
| inputs | Synthetic keyboard and gamepad events, camera, loft and shot |
| roles_test | Nine outfield roles, centre-back placement, eligibility for live changes, split minutes, goals and assists after reload |
| long_pass | Four moving receptions over 18 or 42 m and four missed 46 m switches on both flanks. Checked horizontal speed never increased and the ball stopped in play |
| pad | Synthetic controller events for A, B, D-pad, stick dead zone, league and club selection, player creation, kickoff, pause and back. Also passed in a rendered window with the exported pack |
| kits | All 1,296 ordered pairs, including same-club colour stress tests, all 36 shirt colours, number contrast, six patterns, outfield and keeper meshes |
| leagues | Both career modes at all 36 clubs, season rollovers and transfers in all three leagues, persistent ID 10 and legacy league defaults |
| flow | Profile, formation comparison and persisted manager swap, offer acceptance, training, lineups, live movement, pause, tactics, replay, halftime, full time, report, season awards, restoration, Manager Career and exhibition exit |

The ten-season career check processed 1,320 fixtures in 1.951 seconds including autosaves in the final run. It reported 70 transfers and 99 new players and checked fixture uniqueness, roster sizes, persistent IDs, growth limits and scoring totals. The controlled match test ended 2–4, with shots 9–6 and pass attempts 49–72. It includes injected events and an idle human slot. It is not a competitive balance test.

The cross regression placed runners and defenders at fixed locations and tested both wings at lateral offsets of 17, 23, 29 and 33 metres. All eight live deliveries were completed. Separate unobstructed flights landed within 0.237 m of the computed landing point, peaked at 20.205 m/s horizontally and lost horizontal speed through flight and bounces. The practice test scored seven times from eight deliveries with an open runner. Defender 13 intercepted the last ball in the practice setup. The tests do not predict completion rates in ordinary games.

## Rendering and distribution

The rendered career flow and practice session passed with 34 PNGs at 1920×1080. See README for the command. The recording uses tests/record.gd to apply scripted inputs to a live exhibition for 600 physics ticks. The 10-second silent video has 200 frames at 1280×720. Crossing.mp4 shows two attempts from tests/record_cross.gd over 174 frames and 8.7 seconds. Encoded frame rate is independent of hardware performance.

The Linux package test verified a Windows x64 PE executable and embedded pack, ZIP integrity, extracted executable byte equality, startup and 120 physics frames with 22 players under Linux Godot. Both career types saved by 0.4.0 (5ab64b3) at season two, week five advanced, saved and reopened at week six using this pack. Player name and playing style survived. Native Windows execution, physical controller behavior and audible playback remain unverified.

## Short performance sample

The virtual display used Mesa llvmpipe software OpenGL with the Compatibility renderer, four CPU cores of quota, no hardware GPU benchmark and no VSync. The profile script uses the same exhibition with six warmup and 24 measured frames per setting, one manual simulation step per frame. Run `godot --resolution 1920x1080 --audio-driver Dummy --script tests/profile.gd` on a display with isolated user data.

| Quality | Frames/s | Simulation ms/tick | Godot static memory MiB | Last frame draw calls |
|---|---:|---:|---:|---:|
| Low | 20.21 | 1.377 | 67.5 | 312 |
| Medium | 4.55 | 1.510 | 67.9 | 449 |
| High | 4.66 | 1.286 | 68.2 | 573 |

Peak process resident memory was about 510 MiB. These are short cloud measurements. Sustained 1080p60 on the intended GTX 1650 and Ryzen 5 2600 requires separate testing.
