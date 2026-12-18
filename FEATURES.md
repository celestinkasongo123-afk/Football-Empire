# Implemented features

- Player Career locks control to a customizable No. 10. Training and goals or assists develop the rating, which affects movement.
- Manager Career supports selecting starters from 18 players, three tactical approaches, training and team control. Outfield reserve selection is unrestricted by preferred position.
- Kick Off starts an exhibition. All modes use 22 players, a compressed match clock, half-time recovery, pause and full-time stats.
- Off-ball runs, defensive tracking, passing lane evaluation, shot choice, goalkeeping, interception and offside awareness are heuristic.
- Dribbling, directional passes, lofts, assisted shots, acceleration, tackles, stamina, ball drag, bounce, gravity, goal-frame deflections and simplified restarts.
- Procedural 3D athletes and run/kick animation, batched stadium geometry, pitch shader, shadows, two cameras, minimap and synthesized kick, whistle and celebration sounds.
- A fictional 12-club league includes 216 players, 22 rounds, simulation, standings, aging, replacement players, season records and a browsable archive. Two separate career saves retain simulation RNG state.

## Verification

Godot 4.7.2 Linux headless suites cover a 132-fixture season, deterministic save continuation, separate career slots, a full 11v11 match with a forced goal, pass, offside flag and frame rebound checks, synthetic keyboard and joypad inputs, navigation, a lineup change, player naming, pause and full-time persistence. A rendered flow exercised both camera views with Mesa llvmpipe OpenGL at 1920×1080. See BUGS.md for test gaps.
