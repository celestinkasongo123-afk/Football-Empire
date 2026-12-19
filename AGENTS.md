# Football Empire

Work in the existing isolated checkout unless explicitly asked to create a worktree. Use Godot 4 and modular GDScript with Compatibility as the baseline. Preserve playable single-player career and 11v11 flows, keyboard and controller access, and existing saves. Use original or appropriately licensed content and record attribution. Optimize for 1080p60 on Ryzen 5 2600, GTX 1650 and 16 GB. Identify test hardware before reporting performance.

Develop independent systems in parallel when practical. Prefer complete playable increments without artificial schedules. Run headless tests with an isolated user data directory, inspect logs for script errors, verify visual changes in a renderer when available, and rebuild Windows exports when supported. Keep generated builds and caches out of Git. Update FEATURES.md, CHANGELOG.md, BUGS.md and ARCHITECTURE.md with tested behavior and limitations. Commit tested changes when requested.

For release changes also update TESTS.md and DATA_SOURCES.md. Preserve the controlled player's persistent ID and keep played and simulated statistics compatible. Use tests/run.sh with isolated saves. Inspect 1080p captures and check a packaged game with tests/package.sh. Keep source on main and distribute tested binaries, recordings, checksums and actual screenshots separately on downloads. Preserve download history when updating that branch.

Read docs/MASTER_DIRECTIVE.md for the persistent creative and technical vision. Check implemented behavior against current source and tests before expanding systems. Preserve historical data provenance and distinguish imported facts from simulation.
