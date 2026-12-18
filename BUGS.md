# Known limitations

- This is a stylized prototype. Movement, collisions, ball control and keeper reach are simplified. Players may bunch up. Fast shots can miss a contact. Offside checks cover reception only. Restarts are automatic and teams retain ends after half-time.
- No fouls, cards, penalties, in-match substitutions, transfer market, contracts, user retirement, commentary, replays or multiple divisions. Both careers start at Northport. Manager changes are pre-match. The fixture calendar records venues, but all live fixtures use the same stadium and blue user kit.
- The archive grows with each season. Save validation checks top-level fields and sizes only. There is no repair tool or cloud synchronization.
- Windows x64 release packaging and embedded pack loading can be checked from Linux. Native Windows execution, hardware controller ergonomics, audio output and 1080p60 on the target Ryzen/GTX system remain unverified. The cloud display uses software OpenGL without VSync. A Mobile renderer trial fell back to OpenGL because VK_KHR_surface was unavailable. Forward+ performance remains unknown.
