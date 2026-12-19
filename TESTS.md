# Verification for 0.3.0

Tested with Godot 4.7.2 on Linux. Run `godot --headless --import` then `tests/run.sh` from the project root. Each suite gets an isolated save directory. The runner fails on engine errors as well as nonzero exits.

## Headless results

All eight suites passed.

| Suite | Checks |
|---|---|
| career_test | Training, objectives, season rollover, seeded continuations, slot separation, transfers, budgets, contracts, version 1 and 2 migration, malformed roster rejection, checksum corruption, manual restore and backup restore |
| legacy_test | 388 generated league goals and 277 assists reconciled with results, individual minutes, role filters, scoring streaks, annual honours, history after reload |
| athlete_test | Appearance, height and weight, shirt, preview, eight action overlays, leg motion and ball geometry |
| match_test | Full 11v11 match, forced scoring and parry scenarios, offside flag, penalty trigger, frame rebound, team totals, stoppage time, cards, shot and pass variants, headers and volleys |
| cameras_test | Six modes, framing and zoom, replay ring wrap, pose interpolation, visibility and state restoration |
| inputs | Synthetic keyboard and gamepad events, camera, loft and shot |
| roles_test | Nine outfield roles, centre-back placement, eligibility for live changes, split minutes, goals and assists after reload |
| flow | Profile, offer acceptance, training, lineups, live movement, pause, tactics, replay, halftime, full time, report, season awards, restoration, Manager Career and exhibition exit |

The ten-season career check processed 1,320 fixtures in 1.735 seconds including autosaves in the final run. It reported 70 transfers and 99 new players and checked fixture uniqueness, roster sizes, persistent IDs, growth limits and scoring totals. The controlled match test ended 2–2, with shots 5–4 and pass attempts 61–82. It includes injected events and an idle human slot. It is not a competitive balance test.

## Rendering and distribution

The rendered flow passed with 26 PNGs at 1920×1080. See README for the command. The recording uses tests/record.gd to apply scripted inputs to a live exhibition for 600 physics ticks. The 10-second silent video has 200 frames at 1280×720. Its encoded frame rate is independent of hardware performance.

The Linux package test verified a Windows x64 PE executable and embedded pack, ZIP integrity, extracted executable byte equality, startup and 120 physics frames with 22 players under Linux Godot. Both careers from the previous source revision 5935cd3 migrated at season two, week five and were advanced, saved and reopened at week six through the exported pack. The test player's name, style, nine goals and four assists survived migration. Native Windows execution, physical controller behavior and audible playback remain unverified.

## Short performance sample

The virtual display used Mesa llvmpipe software OpenGL with the Compatibility renderer, four CPU cores of quota, no hardware GPU benchmark and no VSync. The profile script uses the same exhibition with six warmup and 24 measured frames per setting, one manual simulation step per frame. Run `godot --resolution 1920x1080 --audio-driver Dummy --script tests/profile.gd` on a display with isolated user data.

| Quality | Frames/s | Simulation ms/tick | Godot static memory MiB | Last frame draw calls |
|---|---:|---:|---:|---:|
| Low | 19.63 | 1.194 | 60.9 | 261 |
| Medium | 5.30 | 1.160 | 61.3 | 399 |
| High | 4.54 | 1.216 | 61.7 | 523 |

Peak process resident memory was about 554 MiB. These are short cloud measurements. Sustained 1080p60 on the intended GTX 1650 and Ryzen 5 2600 requires separate testing.
