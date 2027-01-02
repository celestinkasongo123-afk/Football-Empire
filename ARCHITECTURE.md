# Architecture

- `main.tscn` loads `main.gd`. The root owns a persistent CanvasLayer, the current career and one optional match. Screen transitions replace the controls. Pausing disables the match subtree while keeping menus active. A finished signal advances a career once, before displaying results.
- `career/career.gd` implements a seeded roster generator, rotating league schedule, round simulation and versioned Variant data in user://. Saves write to a temporary file before rename. Object deserialization is disabled. Keep the FIELDS schema compatible or migrate it explicitly. Fixture order follows the calendar. Live result arguments put the user club first, even when away.
- `game/match.gd` owns a fixed-step simulation in metres on the XZ plane. Indices 0–10 attack +X and 11–21 attack −X. Each side begins with a keeper. Possession identifies a dribbler or uses −1 for free flight. The controller evaluates movement, contact, ball motion and camera position in that order. Roster order supplies the starting XI. Team indices also drive the radar.
- `game/controls.gd` registers keyboard, stick and button actions at startup. `game/audio.gd` mixes the crowd and plays recorded and synthesised effects.
- `world/` generates the stadium, articulated footballers and panelled ball in code. Static batches use MultiMesh. The stadium owns lighting. `ui/` draws menu artwork and radar.
- `tests/run.sh` runs isolated SceneTree suites. Build products are excluded from Git. The Windows export preset embeds the game pack and excludes tests.

## Save and presentation foundations

- Player creation uses an isolated transparent SubViewport in ui/player_preview.gd. The preview and match use the same athlete generator. Cosmetic and play-style indices are saved on the No. 10 roster entry.
- The matchday preview keeps the match subtree disabled until kickoff. A pause-menu tactic overrides the live strategy without changing the career default. Match statistics track fouls and saves by team.
- Save version 2 introduced season objectives, title counters and season logs. The loader migrates version 1, validates rosters and restores the RNG before resuming.
- tests/package.sh creates an unsigned x64 Windows ZIP, extracts it and runs tests/packtest.gd against the embedded pack using Linux Godot. The downloads branch holds distribution files separately from the source on main.

## Version 0.3.0

- `career/development.gd` generates persistent player attributes, sets potential and handles age progression. Career player ID 10 occupies roster index 9. The shirt is cosmetic. Role selection swaps formation responsibilities at kickoff. Outfield roles have different attribute distributions and objectives.
- `career/market.gd` examines alternative clubs at transfer-window opening. A permanent move exchanges players, adjusts budgets and changes the user club ID. League results remain attached to the original clubs. Match arguments use the user first and calendar entries retain venue order.
- `career/legacy.gd` consumes live player lines or generates seeded statistical lines for simulated teams. Substitution lines split two appearances across a formation slot. Career totals follow player IDs. New generations receive new IDs. Annual honours and records are stored separately from current-season totals.
- `career/storage.gd` writes a format marker, SHA-256 checksum and Variant bytes. This detects corruption and is not authentication. Version 1 and 2 saves have a separate read path. Backups preserve the previous autosave. The manual checkpoint lives in a separate file.
- `game/cameras.gd` records up to 181 transform samples at 30 Hz. The match subtree is paused during playback. Returning restores the original player poses, visibility, ball and camera. A replacement invalidates the old pose buffer.
- `ui/club.gd` handles development, transfers, scheduling, saves and substitutions. `ui/legacy.gd` presents the history ledger. `ui/report.gd` presents starting teams, individual performance and incidents. `ui/settings.gd` persists rendering, zoom, volume, fullscreen and frame caps.

### Ranking rules

Season impact sums each appearance rating minus five, minutes divided by 180, five points per league title and the following role contributions. Clean sheets require 60 minutes and no goals conceded by the team.

| Role | Goal | Assist | Clean sheet |
|---|---:|---:|---:|
| Goalkeeper | 0 | 0 | 3.8 |
| Defender | 1.2 | 1.2 | 2.9 |
| Midfielder | 1.8 | 2.4 | 0.7 |
| Forward | 2.0 | 1.6 | 0 |

Lifetime impact adds 40% of peak season impact and six points per award to cumulative merit. Annual shortlists use season impact for the overall winner and Rising Star (age 21 or younger), then specialist categories for goals, assists and goalkeeper clean sheets. Ties for awards use average rating then stable ID. Titles count for the last club the player represented that season. The ledger starts on the first recorded round after migration.

## Version 0.4.0

- A common Control inside the CanvasLayer keeps spatial focus navigation on one screen. `ui/home.gd` composes the title, dashboard, team and league information. `ui/tile.gd` handles focus state and actions. `ui/art.gd` crops the four menu illustrations in one atlas. Club order indexes `ui/crest.gd`.
- `ui/formation.gd` maps career squad slots to pitch positions and routes swaps through the existing career validator. `world/head_model.gd` builds procedural head meshes shared by the preview and on-field rig. The dashboard renders a player portrait once per visit.
- `game/match.gd` predicts lofted displacement by evolving a unit vector and vertical terms at the match physics step. The same drag and curl decay apply in flight. `try_cross` filters central runners by position and offside status before passing. Reception and scoring use normal match events.
- `game/crossing_drill.gd` extends the exhibition simulation and resets each attempt with a winger, central runner and live opponents. Its results signal never enters the career save path.

## Version 0.5.0

- `ui/pad.gd` handles menu button presses, stick thresholds and repeat. Gameplay and replay bypass menu navigation. Focus uses Godot spatial neighbours and explicit links on the formation screen.
- `ui/selection.gd` combines a league index and local team index into a kit ID using league × 12 + team. Keep the order of DIVISIONS and game/kits.gd aligned. Match kits use fixture venue order, then return to user-first order. Rendering adds kit information to transient profile copies.
- The saved league_id selects the roster and table namespace. Missing league_id means zero. Career IDs are local to a save. ID 10 follows the created player. New player selection delays its first save until creation is confirmed.
- Pass targeting iterates over travel time and the runner's projected position. Rolling passes use constant deceleration and trapezoidal integration. Shots and lofted passes retain their own vertical trajectory.

## Version 0.6.0

- `career/universe.gd` reads the offline competition registry once. Club selection uses cumulative offsets for unequal division sizes. Saved registrations use ordered source keys. The first three indexes preserve older fictional career identities.
- Version 4 stores the active competition on Career and the other leagues in world. Each league snapshot includes squads, budget, table, random state, ledger and archive. Background instances advance through due rounds without recursively starting worlds or writing files. Background player IDs start in separate million-wide ranges. The active player still uses ID 10 and squad index 9. Transfers swap players and switch league snapshots, preserving the user contract context and lifetime record.
- `career/selection.gd` evaluates availability and minutes for both simulations and playable fixtures. `ui/global.gd` distinguishes simulated results, imported history, generated transfer targets and the separately loaded historical player directory.
- Slot zero retains the original filenames. Additional slots append a numeric suffix before the extension. Backup and checkpoint paths derive from the same slot. New player setup commits on confirmation. Manager creation commits after club selection. Migration generates missing leagues and advances them on subsequent rounds.

## Retirement

Version 4 accepts an optional manager_name. Retirement reloads the saved world in an independent instance, replaces the retiring player with a fresh ID and writes a new manager slot. Save validation derives the round limit from the stored competition.

## Cup simulation

career/cups.gd snapshots ratings and qualification on the first draw. Each bracket uses a separate deterministic seed per season, key and stage. The main career advances all cups. Background leagues never draw their own. Version 4 saves missing cups receive an empty ledger and the five new competition states on load. Appending league indexes preserves earlier IDs.

## International and live cup matches

The U18 ledger is optional for earlier saves. Senior records attach to each knockout edition. Selection and contribution rolls use isolated seeds. Club ties use the match engine with the qualified opponent roster and kit. Finishing resolves the bracket stage with the actual score before saving. A resolved stage no longer matches its due week, preventing duplicate league or cup progress.

## 0.6.4 identities

career/registrations.gd applies the offline overlay at new-world initialization. Source uid and birth date travel with the player through the regular roster, transfer and retirement paths. Existing-player selection exchanges the chosen outfielder with slot 9 before the first save and preserves the career ID 10 contract. Historical data is looked up by uid outside save files. Loaded squads are never repopulated. Gameplay copies resolve shirt conflicts separately from persistent formation numbers. Match duration is fixed at kickoff.

## Senior international matches

The dashboard checks the existing draw and selection rules. Live national teams copy eligible players by position and rating, reserve index 9 for the career player and synthesize missing roles. The same cup resolver handles simulated results and full-time signals. Played contributions go to the international ledger only. The existing bracket state prevents replaying completed ties.

## Knockout resolution

The match clock checks knockout at the end of regulation. Two extra periods use separate stoppage counters. The shootout controller in game/shootout.gd selects eligible players and tracks alternating attempts independently of match stats. The optional sixth field on a bracket result stores shootout scores in draw order. Older five-field results remain readable.

During a shootout the match clock stops. The root advances game/shootout.gd on the kick page. Each confirmation resolves the outcome once, animates the two eligible athletes and the ball, then records the attempt before changing screens.

Club cup history lives in optional club_results arrays inside season brackets. Resolution snapshots the club, score and personal contributions in player perspective. The history view filters by player ID across competitions and seasons. Simulated contributions use a separate seeded generator so bracket outcomes remain unchanged.

Universe.preseason advances background schedules through the day before the new opening fixture. Both rollover and week-one reload use the same date cutoff. Universe.assessment supplies one blocking reason or a deal. The contract preview and signing use the same calculation.

The first 36 club IDs are reserved for old saves. New team selection starts at ID 36. The 10 additional divisions append after the original 14 real ones. Older real-world careers gain the missing league snapshots on load. Synthetic league spacing shortens for long seasons.

Menus and kits use the same Kits.crest lookup. Local SVG files take priority. Other clubs use a 160-pixel region from art/club_marks.png indexed by stable IDs in data/club_marks.json. The fallback generator in tools/club_marks.py produces only the original monograms and will overwrite the sourced artwork if run in place.

LeagueStyle resolves palettes when the page changes. Quick matches use the first club ID. Career games use the active division. Score labels remain live references in main.gd. 

Wardrobe works on copies of the matchday kits. Only Apply updates match.kits and rebuilds the existing 22 players through Match.dress. Each start resets draft state.

National kits use country keys independent of club IDs. Matchday flags load through Kits.flag. LeagueStyle checks tournament identity before league identity for live cup games.

Youth selection and opponent lookup are read-only. Playing and skipping both use Cups.youth_fixture, with a season and week guard. Friendly scores bypass the knockout resolver and league progression.

Academy.advance resolves one youth round before Universe.advance. Played scores pass through Career.simulate so the senior fixture still runs. The controlled player stores academy records separately from senior and international totals. UI entry points live in ui/home.gd and ui/academy.gd.

Academy.games rotates the U18 league independently. The academy record stores the cutoff season for calendar migration, cup draws, results and winners. Cup matches resolve before their league week without advancing senior fixtures. Grounds.profile uses stable club IDs for venue lookup and venue names for procedural variations. Match setup supplies the host metadata before Stadium enters the tree.

The academy profile owns the current intake, programme, trials by season, award snapshots and signed terms. Prospects builds the division once per season, retains underage players and uses isolated RNG streams for simulated individual contributions. Game lineups exclude the nested academy record. Trial results bypass both league progression and cup resolution. Market gates domestic youth recruitment on performance and existing club finances.

Grounds resolves a home club key to a venue. Bowl.ground turns that entry into a layout for world/bowl.gd. Stadium adds landmarks, card displays and, for academies, the campus from world/training.gd. Preview cameras update on the menu while match processing is disabled.

Graduates.finish runs after aging senior rosters. It snapshots selected 17-year-olds, promoting a copy with the same ID and age 18. Graduates.rotate swaps formation slots after the transfer window update. Legacy records the debut on the first credited league appearance. Graduates.report joins snapshots to senior rosters and league records by ID.

FreeAgents stores unsigned players under the league legacy dictionary. Graduates release displaced reserves there. Manager scouting adds an annual intake when opened. AI clubs compare rating improvements in weeks two and thirteen. Recruitment transfers a single player dictionary, releases a reserve and deducts the signing cost.

Free-agent tracking uses an optional tracked flag on unsigned entries. Free.browse sorts filtered arrays without reordering the saved market.

career/coach.gd stores the optional coach_review on the controlled player. Career.advance records senior league minutes. Both transfer routes clear the review.

career/pathway.gd uses optional fields on the controlled player for loan terms, journal, transfer requests and weekly talks. The parent squad is protected during AI exchanges. Rollover credits the host season before recalling both players. Senior appearances are counted in cups.gd and restored from previous tournament records on load.

career/terms.gd quotes from the original domestic offer. Market reserves the full incentive at signing and settles once after three qualifying ratings or six league rounds. Loan minutes and the optional final round live on the player. Short recalls run after cup processing before the next week.

career/inbox.gd stores mail and playing-time agreements on the player. Messages deduplicate by season, round, division, club and event. Advance counts league minutes before rollover and updates selection after roster rotation. A new permanent move replaces the agreement.

career/buyout.gd tracks loan ratings through Terms.advance. A funded bid lives inside the loan. Acceptance settles fees and ownership without swapping players again. Recall discards outstanding bids.

career/challenge.gd attaches targets to the controlled match stats after substitution setup. Settlement reads the same row in Career.advance and guards against repeats. ui/challenge.gd handles presentation independently.

## Version 0.9.0

- `world/athlete.gd` keeps the public API the match uses (`setup`, `animate`, `action`, `locomotion`) and drives a 27-bone Skeleton3D. Joints stay available as plain Node3D pivots (`thighs`, `knees`, `shoulders`, `head`). Code that moves pivots directly must call `follow()` afterwards, or the visible body stays still. `game/cameras.gd` does this in replays.
- `world/athlete_look.gd` resolves tone, face, hair, whiskers and materials from the profile and caches meshes and textures. `world/shaders/` holds the kit, head, limb and hair shaders. Kits are painted per pixel from `data/prints.json` and `data/letters.json`.
- The finished meshes and textures live in `art/athlete/`. `tools/athlete/README.md` explains how to rebuild them. The game and the Windows export never need Python or Blender.
- `world/stadium.gd` places `pitch.gd`, `bowl.gd` and `crowd.gd`. Venue 6 uses `training.gd` instead of stands. Conditions index into the LOOK table.
- Optional roster keys `cut`, `boot`, `beard`, `look` and `hair_colour` extend the original `hair`, `boots`, `style` and `skin`. `career.gd` drops values outside LOOKS on load. The original fields always hold the nearest old value, so save version 4 is unchanged.
- `ui/style.gd` owns colours, text, panels, icons and button glyphs. `ui/action.gd` (buttons), `ui/tile.gd` (tiles and tabs), `ui/table.gd` (lists), `ui/paint.gd` (custom drawing), `ui/prompts.gd` (button hints) and `ui/flag.gd` build on it. `ui/faces.gd` renders and caches portraits, one at a time, and `ui/face.gd` shows them. Without a window it does nothing.
- `ui/matchday.gd` draws the match HUD, preview, pause, replay and result screens. `main.gd` still owns navigation and page names, which the tests rely on.
- UI is drawn on a 1920 × 1080 canvas. Compatibility has no 2D antialiasing, so slanted edges are feathered in `ui/style.gd`.

### How the club systems connect

- `game/kits.gd` describes a strip: colours, `pattern`, shorts `cut`, `badge_id` or `country`, and `club` for the sponsor. `world/athlete.gd::_strip` resolves it and `world/shaders/kit.gdshader` paints it. New patterns go into CUTS there, into PATTERNS in `world/athlete_look.gd` and into `weave_pattern` in the shader, in the same order.
- `Look.emboss` hands the shader one badge from the shared sheet, or a flag. `strip.mark` holds the texture for tests and menus.
- `main.gd::clear` picks the palette for each page through `ui/league_style.gd` and passes it to `Style.theme`. Screens use `Style.LIME`, `Style.HOT` and `Style.WARM` for the accent and `Style.blue()` for house blues. `Style.blue` moves a colour to the hue of the league and keeps its luminance.
- `ui/matchday.gd::_score_bug` holds the four score display layouts.
- `ui/academy.gd` and the lower half of `ui/club.gd` draw the academy, contract, agent, inbox, loan and free agent pages. Rules stay in `career/`.
- `world/arena.gd` and its box stands were replaced by `GROUNDS` in `world/bowl.gd`.

### Working on this version from another tool

1. Start from this branch. It already contains 0.8.4 and the 0.7.0 graphics.
2. `world/athlete.gd`, `world/stadium.gd`, `world/bowl.gd` and everything in `ui/` were rewritten. Older copies of these files will not work with the rest.
3. Put new rules in `career/` and draw their pages with `ui/style.gd`, `a.panel`, `a.table`, `a.button` and `a.home.tile`, so new pages match.
4. Stay on Godot 4.7.2. After adding images, run `python3 tools/set_imports.py` between two imports.
5. Run `tests/run.sh`, then `tests/screens.gd` on a display.

## Version 0.10.0

- `game/match.gd` owns possession. `receive` rates the first touch, `settle_ball` moves the ball to the foot, `wins_ball` decides tackles. `listen` remembers calls, `answer_call` picks the moment and `meeting_point` leads the runner.
- `world/shaders/fur.gdshader` draws strands on stacked copies of the scalp or face. `Look.shells` builds the copies, `head_fields.png` holds signed distances to every beard and hair line, and `whiskers.gdshaderinc` reads them for both the strands and the painted shadow.
- Longer styles are strips from `People.cards` in `tools/athlete/people.py` with the drawn sheet `hair_cards.webp`.
- `sliders_face.res` and `sliders_head.res` hold the displacement of each face slider. `Look.sculpt` adds them to a base face. The profile key is `pulls`, 25 numbers from -1 to 1.
- `ui/creator.gd` describes each option once. New keys must be added to `LOOKS` in `career/career.gd`, which removes damaged values on load, and to `key_for` in `ui/faces.gd`. The four original fields always hold values older builds accept.
- `career/registrations.gd` places real players. `plan` gives a club's players by slot, `card` the source facts and `nation` a country squad. `data/squads.json` and `data/looks.json` are written by `tools/import_squads.py`. Edit `tools/looks.txt` to change a described look, then run the importer.
- A look edited in the creator is stored on the player and wins over `data/looks.json`.

## Version 0.11.0

- `Development.PLACES` maps the first eleven squad places to pitch spots, and `Development.place` applies the created player's position. Match, squad screen and roles use it. `match.gd::at_slot` finds the player at a spot.
- `game/kits.gd` designs season kits. `season_set(id, year)` returns home, away and third. `_home` keeps the club's layout, `_change_colour` steps through past or fresh colours in a fixed order per club, and `_finish` applies the one-idea rule. Dice are seeded with the club key and season, so results repeat.
- Shirt deals are kept in a book per country (`_ledger`), filled season by season: running deals, manager signings, renewals, then new deals with the best known clubs first. `Kits.season` and `Kits.signings` are set by `main.gd::_kit_room`. Signings are stored in `legacy.sponsors`, the last launch seen in `legacy.launch`.
- `kit.gdshader` patterns 17 to 38 are season designs. `season_kit` turns off the cleared boxes, `keyline` outlines the sponsor, `raglan`, `neck` and `badge_x` place shoulders, V insert and badges. The polo collar is `polo.res` with `collar.gdshader`.
- `data/club_kits.json` is written by `tools/build_kits.py`, `data/sponsors.json` and `art/sponsors_*.png` by `tools/bake_sponsors.py`. Sheets load only when a shirt needs them.
- `game/styles.gd` holds the play styles as numbers. `match.gd` keeps one plan per side in `plans` and reads it in `destination`, `receiver`, `decide` and the pressing block of `_physics_process`. `since_loss`, `swarm` and `contain` drive counter-pressing and sitting off. `main.gd::style_of` picks the style, a manager's choice is stored in `legacy.style`. `Legacy.ready` creates the record book first, because a partly filled one would make the save unreadable.
- `keeper_play` scores every teammate with `keeper_margin` (metres to spare against each opponent at the time the ball arrives). Defenders use `safe_outlet` with the same margin.
- `listen` stores the shoot call and `told_to_shoot` answers it.
- `feature` marks a goal, save, woodwork or miss and `scene_ready` fires when the scene is complete. `main.gd::keep_chance` takes a clip from the camera recorder (`cameras.gd::clip`, references to recorded poses, no copies) and `show_chance` plays it once the ball is dead or held. `start_replay` accepts several passes as camera, first sample, last sample and speed. After a replay the match stays still for 0.4 seconds.

## Version 0.12.0

- `career/contract.gd` runs the end of a contract. All state is on the created player: `talks`, `suitors`, `agreed`, `unsigned`, `trials`, `joined`. A free agent stays at index 9 of the last club with `years` at 1, so save validation and older builds keep working. `Selection.plan` never picks him. `Market.windows` hands over to `Contract.scout` while `unattached`, and `Market.accept` and `Universe.move` clear the state through `settled`. The name `free` is not available, because every object has a method called `free`.
- `career/medical.gd` keeps `hurt`, `suspension`, `bookings` and `fragile` on players of the active league. `covers` maps absent starters to bench places and `arranged` returns a swapped copy. `_strength`, `match_squads`, `Legacy.record`, the substitution page and `Selection.plan` read that copy, the stored order never changes. `round_over` settles a round with its own random sequence after results and statistics.
- `match.gd::risk` is set from the option for career league matches. `injure` marks the statistics row with `hurt`, slows the player and adds a timeline event.
- `ui/contract.gd` and `ui/medical.gd` hold the pages. `start_game` accepts a trial fixture with `free` set to the club index.
- `Development.lesson` turns minutes, goals, assists and rating into growth and `Development.pace` scales it from the options. `career.gd::learn` applies it to matches outside the league. `_improve` stores growth beyond the potential in `beyond` on the player and raises the potential by one for each full point.

## Version 0.13.0

- `tools/import_ratings.py` writes `data/ratings.json`, keyed like `data/squads.json`. `Registrations.grade` applies overall, potential and attributes, `estimate` reads the overall and `origin` tells where it came from. Attributes far below a player's level are lifted, because the match needs some defending from every outfield player.
- `Development.AGES` holds the usual overall range per age, `roll` draws from it and `promise` sets the potential. `set_origin` takes an optional age and rating. `stage` is still stored: 0 under 18, 1 under 23, otherwise 2.

## Version 0.14.0

- `tools/import_transfers.py` ties EA teams to clubs by shared players or by name, moves players, adds missing ones as `ea-` ids and drops men no source lists at their club any more. Order of the data tools: `import_squads.py`, `import_transfers.py`, `import_numbers.py`, `import_ratings.py`.

## Version 0.15.0

- `world/motion.gd` samples `art/athlete/motion.res`: hip positions and thirteen joint rotations per frame, in the order `athlete.gd` creates its pivots. `sample` can mirror a pose. `gaits` returns the two gaits around a speed and the metres they cover in a cycle, which sets the step rate, so feet do not slide.
- `athlete.gd::animate` blends in this order: solved steps (`_solved`, for sideways, backward and jockeying movement), recorded stance and gait (`_recorded`), the ball in the arms (`_carry`), then the current action. Actions listed in `TAKES` play a clip through `_perform`, the others keep their code in `_overlay`. Everything still drives the same pivots, so replays need nothing new. Portraits keep the solved stance.
- `match.gd` has a block of functions that only change what is drawn: `foresee` starts dives and turns the hands to the ball, `show_ball` draws the ball in the hands, `rejoice` moves the scoring team after a goal. `cradled` is the goalkeeper who caught the ball. The match keeps the ball on the ground beside him. Replays also record the drawn ball.
- `spin_move` sets `skill_time` and `skill_rest`. `wins_ball` lowers the chance of a tackle during it.
- `tools/bake_motion.py` turns clips into joint tables and `tools/build_motion.gd` packs them. `tools/bake_ground.py` writes `art/ground` and `art/sky`, then run `tools/set_imports.py`.
- The lawn picture stores brightness relative to its own mean, so `turf_colour` keeps charge of the mowing pattern and the colour. The sky dome is drawn last. It used to be painted over the whole screen first.

## Version 0.16.0

- `ui/picker.gd` shows any list as a pop-up page. A screen passes a dictionary with the words, the current choice, a function that paints a tile, one that tries a choice on and one that receives the result, or -1 after Cancel. `creator.gd::press` opens it for rows with more than three choices.
- `ui/faces.gd` renders the pictures. A player entry with `shot` asks for another framing (`SHOTS`): head, face, eyes, neck, arms, boots or a celebration.
- Rows with arrows call `stepper` in `ui/action.gd`, which draws both arrows and remembers where they are, so that a click on one steps that way through `nudge`. A click elsewhere presses the row.
- `athlete.gd::_character` draws the numbers of a running style from the identity, so it never changes for a person. `_recorded` swings each joint around the middle of the gait (`mean` in `motion.gd`) by those numbers and puts the lower foot back to its height. The step rate follows the personal stride length.
- `Motion.ROUND` holds the clips for moving at 45, 90, 135 and 180 degrees to the way a player faces. The left side is mirrored half a cycle later.
- `match.gd`: `urgency` slows small changes of position, `faces_ball` decides who keeps facing the ball, `senses` passes on what players look at and how tired they are. Attacking runs and recovery runs keep full speed.
- `tools/athlete/people.py::teeth` places the upper teeth where a smile shows them.

## Version 0.16.1

- `match.gd::rigor` grows with the square root of the match length and takes the Goals setting through `strictness`. It widens the spread of shots, extends `save_reach` and makes computer teams choosier about shooting.
- `save_reach` depends on the time since the shot: the body at first, the whole dive after about half a second, plus the goalkeeper's skill. `gamble` holds the guess at a penalty.
- `keeper_position` stands on the line from the ball to the middle of the goal. A chasing defender runs to where the carrier will be.

## 0.17.0 sound, commentary and derbies

- `match.gd` emits `moment(kind, player)` for everything worth hearing. `game/audio.gd` and `game/commentary.gd` listen. Neither changes the simulation or draws from the global random generator. Both keep running while the match subtree is disabled for replays and titles.
- `game/audio.gd` keeps four crowd loops playing and moves their volumes with tension, song and size of the ground. It creates the buses Crowd, Pitch and Voice. A compressor on Crowd listens to Voice and lowers the stands while somebody speaks.
- `game/commentary.gd` holds one queue. `speak(event, data, weight, wait, keep)` asks for a line. Higher weights cut in, late lines are dropped, and a line is only chosen if all its names are recorded. `story` comes from `ui/matchday.gd::story` and says what is at stake.
- Lines are in `tools/voice/lines.txt`. `tools/voice/bake_voice.py` records every piece once into a cache and packs them into `art/voice/voice.bank`, a row of Ogg Vorbis streams with a few dozen clips each. `data/voice.json` lists stream, start and length. The bank is read with a seek per stream and about 24 streams stay in memory. `include_filter` in the export preset adds the bank.
- `Commentary.key()` and `spoken()` in `tools/voice/people.py` must cut names the same way.
- `tools/bake_sound.py` cuts the crowd loops and mixes the ball sounds from the recordings in DATA_SOURCES.md.
- `career/rivals.gd` reads `data/rivals.json`. League records are kept in `legacy.versus` under `our key|their key` as won, drawn, lost, goals for and against. `motm`, `derby_goals` and `called` sit on the created player. Older builds ignore all of them.
- `ui/walkout.gd` places and animates the players while the match is disabled. `Match.open_play()` gives the first whistle. `Stadium.tifo()` raises the cards, which are drawn in the crowd shader.
- The skies are stored as lossy WebP instead of BPTC. That saves 27 MB on disk. Only one is loaded at a time.

## 0.18.0 conversations and new voices

- `Commentary.talk(topic, data, weight, wait)` takes a conversation from `index.chat`. Its turns wait in `chat` and are spoken one by one with gaps of 0 to 0.4 seconds, some answers overlap the last syllable. `speak("chat:topic", …)` queues one like any other line. Between two turns only weights of 3 and more get in, during a turn a shot (3) or a goal (5) does. `break_off()` drops the rest and `lost_thread` remembers for 16 seconds that a story was cut.
- Three `Mouth` players: two take turns so that lines can overlap and ring out, `aside` is for `chip_in()`, shouts from the second seat over the first voice.
- A turn marked `funny` (^ in chat.txt) makes the other one laugh shortly before it ends. The slot `ha` ([laugh] in the script) puts one of the recorded laughs in front of the words, which begin while it fades.
- `heard_before` lists conversations by topic and number and is kept in `user://commentary.cfg` with 160 entries. It is not part of a career.
- `guess` holds Cormac's prediction and `verdict()` compares it with the result.
- Recording: `tools/voice/script.py` lists every clip, `record.py` makes them with two local speech servers and keeps the best of several takes, `speech.py` talks to the servers and does the checks, `booth.py` gives all takes the same microphone, room and levels by tone, and `bake_voice.py` packs them. `refs/` holds the six voice samples that excited lines are based on.

## 0.19.0 set pieces

- `game/set_pieces.gd` is created by every match as `sets`. `fits()` says whether a foul or corner becomes one (`free`, `wide`, `corner`, `penalty`), `begin()` starts it after the usual delay. While `kind` is set, `match.gd` runs only `tick()`: the clock and the ordinary play rest. Places are written as depth and side for a team attacking +X.
- `_arrange` gives everybody a place (`places`), a zone to attack (`zones`) or a man to mark (`marks`). `_legal` keeps opponents 9.15 m away. `_keys` reads the taker, `_decide` is the computer, which tries nine curves around the wall and keeps the clearest.
- `solve()` and `float_to()` find the launch velocity by running the same steps as `move_ball()` until the curve meets the target. `preview()` runs them for the dotted line, so the line is the real path before the taker's error is added.
- The run-up plays the clip `approach`, the first 23 frames of the penalty recording. The hips of the clip decide where the taker is, so that the foot meets the ball when it leaves. `instep` continues from there.
- After the kick `follow()` moves the wall (`hop`), sends runners and markers through `errand()`, and `hits_wall()` and `duel()` are asked by `move_ball()`. `brave` is decided once at the kick: the goalkeeper comes for the ball or stays.
- `view` overrides the match camera in `cameras.gd`. `linger()` hands it back a moment after the kick. `steer()` turns the stick to that camera.
- `match.gd` has `dip` (extra gravity), `veil` (seconds a goalkeeper sees a shot later) and `crowded` (headers under pressure). `mistimed()` turns lost challenges into fouls, `last_man()` a foul into a red card. The rows of a player have `pens`, `pen_goals` and `free_goals`.
- `ui/dead_ball.gd` draws marker, path, gauges and buttons over the match.
- `career/duties.gd` names the takers. The created player keeps `duties` with the club they were given at, `pens`, `pen_goals`, `pen_misses` and `free_goals`; a manager's choice is `legacy.takers`. Older builds ignore all of them. `sets.assign()` receives ids, because substitutions change who stands where.
- `game/set_piece_drill.gd` is a match that starts the next set piece by itself. The mode is `practice free`, `practice penalty` or `practice corner`.

## 0.20.0 club competitions and trophies

- `career/tournaments.gd` holds the rules in `PLANS` (access, matchdays, groups, weeks as shares of a season, knockout format) and the state in `legacy.cups` by season. The comment at its top describes the fields. `Universe.move` carries them along when a player changes the league.
- A competition moves in steps, a matchday or one leg each. `weeks()` maps the steps to rounds of the career's league, so the same plan fits seasons of 22 to 46 rounds. `advance()` runs after every league round and plays all steps that are due. The own match is already in it if it was played.
- `draw()` runs after the first round of a season. `order()` reads the last complete season of each league from its archive, or from data/world.json before the career began. `_league_phase()` takes rounds of a wheel, swaps seats until nobody meets a club of the same country and the four quarters of the field are spread, and walks closed ways through the games so that everyone hosts half of them.
- `fixture()` gives the match of the week as a dictionary for `main.start_game`: `tour`, `stage`, `leg`, `carry` (first leg), `decider`, `final`, `ground`. `book()` takes the result back. `match.gd` has `carry` and `level()`.
- `career/cups.gd` keeps the tournaments of national teams. Club cups that an older version has drawn are still in `c.cups` and end there, `waiting()` checks for them. Older builds ignore `legacy.cups`.
- `ui/cups.gd` draws all pages of a competition. `honours()` in tournaments.gd lists everything won for `ui/cabinet.gd`.
- `world/trophy.gd` turns trophies on a lathe (`lathe`, `tube`, `loft`), `world/shaders/metal.gdshader` reflects a small studio instead of the scene, so they look the same at night and in menus.
- `ui/ceremony.gd` runs like the walk-out: the match is disabled, `tick()` moves players, trophy and camera. `earned()` decides whether there is one. `athlete.gd` has `hoist` (trophy at the chest or overhead), `joy` (arms in the air) and `mirth` (the smile). Tests skip it unless FE_CEREMONY is set.

## 0.21.0 life around the pitch

- `career/life.gd` owns `life` on the created player: the relations `fans`, `mates` and `press`, counts of answers by tone, posts, sponsors and purchases. `of()` creates or repairs it, `shift()` changes relations with resistance towards the ends and keeps a log, `after()` receives the facts of a match from `career.gd::_facts` and `tournaments.gd::_result`. Nothing happens for managers, background leagues, free agents and academy players.
- Effects: `bond()` goes to `match.gd` (`receiver`, `answer_call`), `market()` to salaries, `has()` is asked by growth, fitness and injuries, `nature()` softens trust or form. `captain` on the player holds the club the armband belongs to. `Selection` keeps its own status names.
- `career/press.gd` names the `occasions()` of a match, picks questions from `data/interviews.json` in `due()` and applies `CASES` or `USUAL` in `answer()`. A test makes sure that every occasion in the script exists.
- `career/feed.gd` fills templates. `used` on the player remembers the last 90, so the least recent one comes next.
- `ui/interview.gd` and `ui/life.gd` are the pages. `main.gd::result` prepares `talk`, `depart()` leads from the result to the interview or the hub.
- The reporter's questions are read from interviews.json by `tools/voice/script.py` as the event `ask`, spoken by speaker I. `Commentary.ask()` plays one without the queue of the commentators.
- `athlete.gd` has `armband()` and `talking`, `match.gd::lead_out` chooses the captains, `stadium.gd::banner` hangs the cloth.

## 0.22.0 pictures

- `world/lens.gd` takes one photograph of any World3D: a colour pass, a second pass that turns distance into blur (`focus.gdshader` on a sheet only this camera sees, layer 20) and a canvas pass that develops both (`develop.gdshader`). Markers of the game are on layer 19 and never in a picture. It draws nothing while idle and reads the result a few frames later.
- `game/photographer.gd` listens to `match.gd::moment`, plans pictures, looks for a place with a clear view (`frame_shot`) and keeps 16 of them with a weight. `harvest()` returns the best. `main.gd::_print_pictures` stores them after a match is booked, `_trophy_picture` adds the lift.
- `career/album.gd` writes WebP files to `user://photos/<mode>_<slot>` on a worker thread and lists them in `legacy.album`. The list moves with the player, the files are optional.
- `career/newsroom.gd` files stories (`legacy.news`, 84 at most) and turns one into kind, facts, article and scenes. Sentences of older versions are recognised by `SHAPES`, new ones carry `kind` and `x`. Texts are in `data/newsroom.json`. `round_over` looks at results, tables, transfers and other leagues, `ahead` at the next match, `illustrate` hands out photographs, `big` finds the story for the newspapers. `career.sheet` holds the scorers of the round being booked and is not saved. None of this uses the random numbers of the career.
- A scene is a line such as `night half hoist`: place, view, poses. `ui/pictures.gd` turns it into people, strips, colours and badges. `ui/photo_desk.gd` makes one picture at a time with `ui/poses.gd`, `world/props.gd` and the library in `art/photos`, and keeps 44. Cameras in `VIEWS` are the ones the library was shot with.
- `tools/bake_photos.gd` and `.py` shoot and pack the library. Marker pink and cyan become club colours in `plate.gdshader`.
- `ui/news.gd` and `ui/paper.gd` are the pages. The feed in `ui/life.gd` is one long control behind a window, cards ask for their picture when they come near. `Feed.PICS` says what goes with a post.

## 0.23.0 youth football

- `career/youth.gd` owns every youth competition in `legacy.youth[season][key]`, in the shape of `career/tournaments.gd` plus `age`, `nations`, `pre` (qualifying days), `span` (days in all), `weeks` and `host`. It has the same functions (`edition`, `table`, `locate`, `stage`, `upcoming`, `alive`, `scorers`), so `ui/youth.gd` extends `ui/cups.gd` and only replaces `Tour`, badges, zones and groups. `mine(c, t)` is the club or the country of the career.
- `advance()` runs after the senior cups in `cups.gd`. `draw()` makes the season: clubs from the draw of the senior cups, nations by strength and by the `order` of the last continental championship. `role()` says whether the player takes part and why not, `fixture()` and `sides()` prepare a match, `book()` and `_play()` end in `_result()`.
- `eleven()` keeps light entries per round in a static memo. Nations use young players of all leagues by country (`_pool`) and invented ones at `nation_level`. `side()` makes complete players only for a match that is played.
- Random numbers come from `Tour._dice` with the salt of the career. The dice of the career itself are not touched, so league results do not change.
- `inbox.gd::FIRST_TEAM` lists the links that are not delivered, or shown, while `Academy.active()`. `Youth.letters()` is the academy coach. `Newsroom.ahead` and `_academy` write the academy league, `ui/news.gd::_ranked` keeps the first team off the front page.
- Fixtures carry `young` with the key of the competition. `main.gd` treats them as academy matches for clubs and as internationals for countries. `arena` names a ground outside the club directory.
- `talents()` ranks players under 22 of all leagues, `season_over()` gives the prize before everybody gets older.

## 0.23.1 academy progress

- `Academy.impress()` moves form and trust after every match in the shirt of the academy or a youth team, `credit()` is the scale. `apps()` adds youth cup matches (`cup_apps`), `stood_out()` is the shortcut through the trial, `missing()` words what is left. History rows carry `trust` and `rating`.
- `Academy.catch_up()` runs once when an older career is loaded (`record.fair` is missing). `main.gd::new_offer()` opens the contract once per season (`record.shown`).

## 0.24.0 national teams

- `career/nations.gd` draws and judges senior competitions. They are dictionaries of the same shape as those of `career/youth.gd` with `senior: true` and live in `legacy.nations[season][key]`, so older versions of the game ignore them. The engine in `youth.gd` (`_step`, `_play`, `book`, `fixture`) runs both and asks `nations.gd` for squads, roles, qualification, brackets and prizes.
- `t.weeks` counts on after the last round of the season: `length + n` is day n of the summer. `Nations.summer(c)` is the open summer, found in week 1 of the next season before its draw. `next_day()` plays a day, `finish()` runs when the first round is simulated without waiting. `Nations.clock` marks news and mail of a summer day.
- `ranking` in `legacy` holds the points by country. `rate()` moves them after every match.
- `squad()` picks 23 by kind from all players of the career, from known players abroad (`registrations.nation`) and from invented ones. Results are cached with the week in `Youth.memo`.
- `role()` returns `in`, `why` and `minutes`. With 30 minutes `Selection.enter()` starts the match in minute 60 with the starter's statistics kept in `replaced`.
- `ui/nations.gd` extends `ui/youth.gd`. `ui/summer.gd` is the page of the summer and opens once by itself (`legacy.summer_seen`).
- `career/names.gd` gives invented players of real leagues a passport and a name mixed from real first and family names. Family names the commentators can say are preferred, full names of real players are avoided.
- `career/cups.gd` keeps the old national tournaments for seasons that have drawn them (`c.cups[season]`).

## 0.24.1 long careers

- `Development.age_squads()` ages a league: `farewell()` is the chance to stop, `year_of()` the change of a year, `limit()` where the way up ends, `_follow()` brings a newcomer and `_promote()` moves better reserves into the eleven. `legacy.levels` remembers how good each club usually is. Squads always have 18 places, and a place decides about number and position.
- `Development.room()` slows growth within a season. `p.grown` is `[season, points]`.
- `Universe._trim()` keeps three seasons of scores abroad, `Universe.whole()` checks that a list is complete from its first season. `Tournaments.shrink()` reduces competitions of long ago without the career's club or player.
- `Youth.concerns()` decides whether mail and news about a youth competition reach the player.
- `ui/prompts.gd` turns the hint for the way back into a button for the mouse. `Style.brief()` knows short names of clubs and is used by `Style.text()` before anything is cut off.
- `Nations.facts()` gives `press.gd` what it needs after an international. `t.booked` counts yellow cards, `t.ban` is the step a player misses.

## 0.25.0 awards

- `career/awards.gd` holds months, race, gala and marks. `Legacy.finish()` calls `keep()`, which stores the best rows of a league in `legacy.best` before the season's figures are cleared. In 0.25.0 `dawn()` ran at the start of a round: `judge()` fixes the result at `nominee_week()`, `tonight()` is true in `gala_week()`, `close()` opens the envelopes with news, mail and effects. Results live in `legacy.gala[season]`, older ones with ten names.
- `worth()` is the value of a season, `_glory()` what cups and national teams add.
- `match.gd::strikes` collects distance, kind and solo run of the created player's goals. `Awards.goal()` keeps the most beautiful one, `photograph()` its picture.
- `legacy.tally[league]` counts goals, assists and matches of the player in each league, `data/records.json` holds the marks, `chase()` compares both.
- `world/gala.gd` builds the hall, `ui/gala.gd` runs the evening as a list of steps in a viewport of its own. The screen on the stage is a second viewport painted by `_screen()`.
- `Commentary.recite()` speaks a line outside of a match, with a recorded name in it.

## 0.26.0 awards and suits

- `data/awards.json` lists all awards: `where` (league key, `world`, `Europe`, `Champions League`, `nations` or `*` for leagues without a list), `rule`, options such as `age`, `once`, `nation`, `confederation`, `votes`, the `show` that hands it over, the shape of the trophy and real winners in `past`. `tools/import_awards.py` writes it.
- `career/prizes.gd` judges them. `season_over()` is called from `Legacy.finish()` in every league and stores `legacy.prizes[season]`, for the player's league also the evening `legacy.nights[season].league`. `judge()` runs in round 2 of the next season for everything beyond a league: `legacy.crowns` and the evenings `uefa`, `ballon` and `best`. `dawn()` announces, invites and closes, `close()` opens the envelopes, `announce()` tells of awards without an evening. `legacy.won` is what the player owns. `pick()` holds the rules of all kinds. `adopt()` turns `legacy.gala` of 0.25.0 into the new form.
- `Legacy._update()` counts `kept` matches and `conceded` goals of goalkeepers.
- `ui/gala.gd` builds the programme of an evening from its awards. People are `finalists` (front row), `guests`, `winners` (one for each small prize) and `host`. `_walk()` leads from the chair to the stage. `picture()` opens only the photo wall. `world/gala.gd` has four looks, seats, guests in two MultiMeshes and the wall.
- `Athlete.sit()` and `Poses.prize()` run after `animate()`. `Poses.HOLDS` gives the places of both hands for each way of showing a trophy.
- `world/suit.gd` knows cuts, cloths and colours, `taste()` gives everybody a suit, `own()` the one from the tailor (`p.suit`). A kit with `suit` makes `Athlete.setup()` leave out the kit mesh and skin the meshes `art/athlete/suit*.res` instead. `world/shaders/suit.gdshader` draws weave, stripes, studs and ties from UV in metres. `limbs.gdshader` only shows the hands.
- `tools/athlete/suit.py` tailors the meshes from CC0 garments: the front is smoothed, `table()` marches from the roll line over the jacket, and `cut()` lays flat patterns such as `CUTS` on it.
- `Style.person()` writes a name with an initial before it is cut off.
- `world/managers.gd` puts two people on the touchline. They listen to `match.gd::moment` and never touch the match.

## 0.27.0 the manager's office

- `career/office.gd` keeps everything in `legacy.office`, which `Universe._carry()` takes along to another league. `of()` creates it when it is first needed, so older careers get one. `after()` runs with every league match, `cup()` from `Tournaments._result()`, `season_over()` at the start of `_rollover()` while the table still stands, `dawn()` in every new round.
- `idle()` is a manager between two jobs. `Tournaments.own()` is empty then, the last club goes on as one of many, and `main.gd` opens only the page for jobs. `take()` changes `club_id` or swaps the league with `Universe.exchange()`.
- `club_in()` tells which club somebody managed when a season ended, for trophies.
- `_practice()` gives players parts of a point (`p.work`), at most three points a season (`p.worked`) and never more than `potential`. `Medical` asks `risk()`.
- `career/scouts.gd`: `value()` is the price of a player everywhere, `price()` what a club wants for the whole window, `wish()` why somebody would not come, `_trade()` exchanges two players between any two leagues. `Universe.fee()` uses `value()` too.
- Mail of a manager lies in the office (`Inbox._box()`).
- `ui/office.gd` has one page per tab. `_do()` runs an action and returns to the button that was pressed.

## 0.28.0 the story of a player

- `career/skills.gd`: `skills` and `xp` on the player. `learn()` is called with every match line (`career.gd::learn()`, `advance()`, `academy.gd::reward()`), `perks()` gives the match engine each level as a third. `match.gd::perk(i,id)` is 0 for everybody except slot 9 with `perks` set. `set_pieces.gd` asks it too.
- `career/story.gd` keeps `story` on the player, so it goes with every transfer. `dawn()` runs each round: people (`gather()`), bonds, value every fourth round, ambitions, rumours and a scene (`_due()`). `signs()` lists what is true at the moment, and scenes in `data/moments.json` name the signs they need. `waiting()` fills in names, `decide()` applies the result. Luck is drawn from the career's dice, so a reload does not change it.
- `game.friend` is the slot of the friend, if the bond is 70 or more.
- `season_over()` books the duel and sets `goodbye` after an announced last season. `main.gd::hub()` then opens the farewell.
- `career/hall.gd` adds up awards with `points()`. The real part is counted once, the ranking once per round.
- `p.routine` is the training that `career.gd::_routine()` does at the start of a round.
- With `FE_TEST` moments do not open by themselves unless `FE_MOMENTS` is set.

## 0.29.0 the week

- `career/week.gd`: `plan` on the player holds one activity for each number of days before a match, `week` what has been lived in this round (`state()`), `boost` what helps in the next match (`Skills.perks()` adds it). `club()` says what the club does on a day, `why()` why something is not possible, `live()` runs one day with the dice of the career, `finish()` the rest of the week, for a cup night only the days before it.
- `finish()` is called by `career.gd::simulate()` and `main.gd::start_game()`. It does nothing without a plan, and `tire()` neither, so careers without plans give the same results as before.
- `CLUB` and `OWN` hold every change of fitness. `forecast()` and `live()` both use them.
- `match.gd::fresh` limits the energy of the created player for the whole match.
- `story.fluent` and `story.licence` are kept for good. `retire_to_management()` hands the licence to the office.
- `data/week.json` has the sentences, `ui/week.gd` the page.

## 0.30.0 drills

- `game/drills/session.gd` extends the match. It marks everybody who is not in `crew` as sent off, so nothing in the match asks for them, and adds a countdown, tries, a mark, a clock and the end. Running, passing, shooting, tackling and the ball are those of a match. A drill overrides `_build`, `_turn`, `_step`, `_act` (what team mates do with the ball), `_station` (where they stand), `_taken` and `_gone`.
- `world/drill_kit.gd` builds cones, lamps, tape, plastic defenders and the lit part of the goal from simple shapes.
- `career/drills.gd` has names, marks for medals, `record()`, the list of the squad, `coach()` and the people on the pitch. Marks are in `marks` on the player.
- `ui/drills.gd` draws overview, introduction, display and result. `session` says which session of the week is being played. Outside a career marks are in `options.marks`.
- `week.gd::sessions()` lists what can be played on the next day, `note()` keeps the best of three tries in `week.played`, and `live()` reads it. Days that are not played are lived as in 0.29.0.

## 0.31.0 the farewell

- `career/farewell.gd`: `due()` is true between the end of an announced last season and the match. `plan()` keeps the choices in `testimonial` of the story, `fixture()` turns them into a fixture with `farewell`, `sides()` builds both elevens, `book()` writes `farewell`. `merit()` and `gift()` decide what the club gives. `house` in the legacy holds numbers and stands of clubs and moves with a career.
- `ui/farewell.gd` has the page and the scenes. A scene is a list of shots, each with a function `_name_shot` that places players and camera for one moment. The match is stopped meanwhile. `depart()` is called by `main.gd` in minute 85, `result()` afterwards as for every match.
- `athlete.gd`: `applaud`, `greet` and `aloft` are layers over the standing pose, like `joy`.
- `stadium.gd`: `name_stand()` puts letters on the roof of the far stand, `dim()` turns the lamps down. Settings bring everything back.
- `match.gd::friendly` switches cards off and makes goalkeepers a little more generous.
- `registrations.gd::shirts()` takes numbers that nobody may wear.

## 0.37.0 the block, the line and changes

- `game/block.gd` (`match.block`) is asked by `match.destination()`. `place()` answers for the side without the ball: `lines[team]` is the common height of the back four, moved by `_line()`, midfielders stay between it and the ball, wingers come back, marked men are followed the closer they are to the goal. Depths are metres in the direction a side attacks. `soon()` is where the ball will be in a moment. `fill()` gives places in the box when the ball is out wide. `hurries()` names those who run at a pace between a jog and a sprint, at less than half the cost of a sprint.
- `game/craft.gd`: `_channel()` starts a run into a gap of the last line (`runs[team]` with `z`), `_through()` plays it. `run.eager` is how far somebody goes beyond the line, `match.ahead_of_line()` how much of that a passer notices.
- `game/footwork.gd`: `swing.off` calls a kick off (`_fake()`), `swing.timed` is the second press, `takes_along()` the directed first touch, asked by `match.receive()`.
- `game/netting.gd` (`match.netting`) holds the push of the cloth and what the ball does at it, inside (`caught()`) and from outside (`outside()`). The stadium has three nodes, `strings`, with the place, the push and the seconds since then. They are recorded by the camera rig like bones, so replays move the net. The bending is done in `world/shaders/net.gdshader`, vertex colour red says how loose the cloth is.
- `match.turned` is the second half. Nothing in the simulation knows about it. `turn_ends()` calls `turn()` on every child that has it (stadium, managers), `from_stick()` turns the stick, `cameras.gd` works out the television cameras and replays in a turned copy (`half`), `radar.gd` turns the map. Clips remember how they were recorded. Scenes with fixed places (farewell, trophy, shoot-out) call `turn_ends(false)` first. Use `from_stick()` for new input and `half` for a new television camera.
- `game/changes.gd` (`match.changes`) decides on substitutions, waits for a dead ball (`restarts.gd` calls `start()` and `play()`) and shows them. `main._benches()` hands over the players. `match.come_on()` is shared with `replace()` of Manager Career: `stats[slot].replaced` keeps the figures and the `profile` of the one who left, `on` the minute, `reserve` the place in the squad. `legs()` is the tiredness of a long match.

## 0.36.0 the goalkeeper

- The created player always stands at `squad()[9]`. Everything in the career relies on it, so a goalkeeper stays there too and trades places: `squad()[0]` holds the number ten of the club, `squad()[11]` its former number one, who is the rival. `career/keeper.gd` (`career.Keeper`) does this. `flip()` puts a squad into the normal order around transfers, `arrive()` and `depart()` move the player between clubs, `seat()` repairs a side, `role(c, slot)` tells which position a place stands for.
- `Keeper.board(match)` swaps places 0 and 9 of the line-up before a match, so on the pitch the player is index 0 like every goalkeeper. `match.STAR` is the index of the created player (9 or 0) and must be used instead of 9. `Keeper.ledger(match)` returns the statistics in career order. Use it wherever `stats` leaves the match.
- The six stored attributes keep their keys, so saves and pages stay as they are. `Keeper.LABELS` gives them other names: pace is speed, finishing diving, passing kicking, control handling, defending reflexes, stamina positioning. `match.prepare_player()` turns them into `diving`, `handling` and so on and gives neutral values for the outfield ones. `Keeper.shown()` estimates them for other goalkeepers.
- `game/gloves.gd` (`match.gloves`) is the user's goalkeeper. `tick()` runs in every step, also during a penalty. `_watch()` follows the path of a shot into `shot` (`at`, `eta`, `goal`, and the `guess` that the ring shows). `_throw()` puts a dive into `ready` until the arms would meet the ball, `_launch()` starts it and never flies further than the arms need. `gap()` measures the way of the ball against body and arms, `first()` is asked by `move_ball()` before anybody else, `challenge()` by the dribble. `stretch()` gives the length of a step (slow motion, skipping) and `steps()` how many of them make a picture.
- Buttons are read once per picture, but skipping runs three steps in it. Anything that switches a state with a button has to survive the second step, see `quiet` in `_keys()`.
- `p.keeping` counts matches, saves, clean sheets, goals conceded and saved penalties for the season, the league and the whole career. `Keeper.guess()` makes the figures of a simulated match from the result.
- The own crossbar is a mesh of its own (`stadium.bars`), so that `cameras._thin()` can fade it with the net.
- Drills: `game/drills/between.gd` is the common part, `Drills.HANDS` the five kinds. A child has to call `super()` in `_init()`.
- Interviews and moments have an optional `for`: `gk` or `field`.

## 0.35.0 control and rhythm

- `game/ricochet.gd` (`match.ricochet`) has every ball that hits somebody: `shot()` lets defenders near stretch a leg, `meets()` runs in `move_ball()` after each step of a shot, `cross()` right after a cross leaves, `toe()` before a pass is intercepted, `by_the_line()` turns the way of a tackle, `to_touch()` is a clearance. `loose()` makes it nobody's ball. A shot faster than 12 m/s is no longer received by outfield players.
- `game/craft.gd` got the rhythm: `calm()` is true for a side with the ball in its own half and nothing pressing, and `match.urgency()` lets it jog. `dares()` decides once per opponent whether a dribbler ignores the pressure. `_offer()` sends one player short (`offers`) and sometimes one behind (`runs`). `goes()` marks the next pass as the first half of a one-two, `send()` picks a runner for the user. A run with `off` is not answered on its own, one with `sure` always is.
- `footwork.weighing` holds `key`, `age`, `lead` and `low` of a pass button. `finds()` says who would get the ball now, `show_target()` puts the ring there. `match.cross_target()` was split from `try_cross()`.
- `match.cutting` is emitted 0.2 seconds before the picture jumps. `ui/wipe.gd` is a layer above all pages, `matchday.sweep()` starts it. It does nothing in drills and with FE_TEST.

## 0.34.0 commentary

- `game/desk.gd` decides what is said and when, `game/commentary.gd` owns the voices. The desk listens to `match.moment` and is called every frame. `heat` runs from 0 (play is stopped) to 3 (danger). `_name()` calls players on the ball, `_carrying()` says what can be seen about them, `_lull()` fills quiet spells with a fact, a view or a story.
- `box.speak(event, data, weight, wait, keep, when)` asks for a line. `when` is a word that `desk.fits()` checks at the moment of speaking: `ball` the player still has it, `side` the team still has it, `rest` no attack is on, `dead`, `set`, `lull`, `air`, `away`. `data.room` is the silence wanted before it, `data.limit` the longest line allowed, `data.energy` lifts a name.
- Only weights 3 to 5 may stop somebody, see `_goes_first()`. `_wind_up()` looks for the end of the clip or a pause in it. The pauses are the fourth entry of a clip in `data/voice.json`, found by `tools/voice/booth.py::breaths()` when the bank is packed. `settle()` holds a conversation while an attack is on, `hurry()` ends small talk, `replay()` and `replay_over()` frame a replay, `interval()` is the talk at half-time.
- New moments: `advantage`, `advantage.back`, `card` when it is shown, `block`, `aerial`, `flick`, `onetwo`, `cutback`.

## 0.33.0 officials, high balls, restarts and craft

- `game/officials.gd` (`match.officials`) owns three athletes that are not in `players`, so every loop over 22 stays as it is. `tick()` runs at the start of each step, also while play is stopped. It moves them with `pace.gd`, holds their arms through `athlete.arm_pose` and `arm_weight`, shows cards (`show`, `view` for the camera) and walks players off (`walkers`). `showing()` makes the aftermath of a foul wait, but never without a visible referee and never longer than nine seconds. `stand()` places one of them in scenes. Drills answer `staffed()` with false and have none.
- `game/restarts.gd` (`match.breaks`) is the time between two bits of play. `match.out()` calls `begin()` with a kind, a side and a place, the taker is moved by `_fetch()`, everybody else by `move_player()`, and `restart_ball()` puts it into play. `boundary()` still judges goals and sets the ball at once, which drills and some tests use. `match.idle()` is true during a goal celebration or a break. `late` holds cautions until play stops.
- Advantage lives in `tackles.gd`: `_promising()` decides, `pending` waits, `recall()` takes play back, also from `match.out()`.
- `game/air.gd` (`match.air`) looks where a lofted ball comes down to head height (`at`, `eta`), picks one player of each side (`who`), sends them there through `match.destination()` and lets them jump `HIT` seconds before. `duel()` runs in `move_ball()` before the normal reception. Without an opponent near nothing happens and the ball is taken down. Corners keep `set_pieces.duel()` and use only the jump. `_dive()` is the header along the ground for a low ball, started 0.33 seconds before the ball is there.
- `world/heading.gd` holds the poses of a jump as key frames, for `header`, `flickon` and `jump` (without the ball).
- `game/craft.gd` (`match.craft`) is asked by `decide()` before the older rules: first time within the first 0.09 seconds, then return pass, cutback, switch and tricks. `runs` are players who keep going after a pass. It also has `alone()` and `sweep()` for goalkeepers and `next_man()` for the switch button. `match.spread()` adds to the reach of a keeper who has come out.
- `footwork.weighing` is the held pass button. `receiver()` takes `stretch` from 0 to 1 for the wanted distance, or -1 for the old choice.
- Camera replays record the officials after the players. The visibility mask uses bits 24 to 26 for them.

## 0.32.0 movement, tackles and hair

- `game/pace.gd` is the momentum of a player: `step()` changes a velocity for one step (starting, braking, turning, bends), `distance()` says how far somebody gets in a time. `match.gd` moves everybody with it and uses it to meet the ball. `steer_to()` in the match leads a runner to a moving goal.
- `world/stride.gd` searches `art/athlete/stride.bin` (motion matching). A row is a moment of a recording, mirrored or not, at one of four speeds, with twelve numbers for the way in the next 0.6 seconds and for legs and hips. `athlete.gd::_matched` looks about seven times a second for the row that fits `wish` (where the match wants the player to go) and otherwise plays on. A wish counts for one call of `animate()`, so scenes around a match do not have to clear anything. `tools/bake_matching.py` writes the file.
- `_settle()` takes over the pose and speed of all joints when the movement changes and lets the difference fade like a damped spring. `jolt` asks for it. `_ground()` leans the body, holds feet that carry weight in place (`planted`, `pins`, a small step after standing for a moment) and leads a foot to the ball (`touch_at`).
- `HITS` holds the second at which a recorded kick meets the ball. `prepare()` starts it so that this happens in time. `game/footwork.gd` keeps the swing: a decision to pass or shoot is stored as a function and called when the foot is there. It also has power, first-time play, tricks, shoulders and vibration.
- `game/tackles.gd` has everything about challenges. `going` are feet on their way to the ball, decided in `_meets()` when they arrive, `slide` is the one on the grass, `floored` everybody who cannot play right now, `scene` the moment after a foul. `match.gd::foul()` is a foul in play with that scene, `award_foul()` books and places at once. Drills judge a foul on their own.
- `world/turf.gd` lets grass fly and draws the marks of slides.
- Physics interpolation is on for ball, players, camera and cursor of a match only. After placing somebody call `reset_physics_interpolation()`.
- `world/groom.gd` builds the strips of hair for a head from `art/athlete/groom.bin`, how many depends on the detail setting. `tools/athlete/groom.py` grows the strands on the skull, `tools/athlete/seams.py` closes the seams of the head pictures. `tools/athlete/hairline.py` stores the distance to the hairline in the green channel of `head_masks.png`, for the painted scalp and for the strands. Match models use `groom.gdshader`, close-ups `groom_close.gdshader`, beards the two beard shaders.

## 0.38.0 player appearance

- The squad UID links the saved player to `data/looks.json`. `Look.likeness` leaves players with explicit skin choices alone. `Look.resolve` applies missing tone and cut from the profile before consulting generated pools. The player editor can load just the appearance fields from the current UID. It copies face sliders into the draft, and Cancel leaves the career unchanged.
- Existing hair IDs keep their meanings. Both the editor and registrations use `Look.LEGACY_HAIR` for the four legacy cuts. The two new cuts use a shared shader function to shape the hairline on skin and strands. The face atlas clips positions above 74 mm, so these meshes also carry unposed skull coordinates in UV2. The sculpt cache separates variants with and without these coordinates.
- `Look.BUILDS` controls width, depth, arm definition and shirt ease. Explicit weight takes precedence. A registration without weight uses the same height estimate as a takeover. Unassigned builds vary by persistent ID. The match collision rules and ratings are unchanged.
- Match players start with the lighter head. On Medium and High detail, the visible camera span at the head selects a detailed mesh below 3.7 metres and switches back beyond 5 metres. The high detail hair and beard are made on demand and cached on the player. The skeleton and face material stay in place and the four expression weights carry over. Rebuilding for a replacement player discards both versions. The headless tests drive the same selection explicitly.
- Graphics settings store player detail separately from stadium detail. A settings file without the new field inherits its previous stadium value. The camera reads the player level live and the initial strand count is chosen when the model is built.

## 0.39.0 face geometry and eye tracking

`world/facial_planes.gd` stores landmark offsets in head-local millimetres. A registration-specific recipe applies only on the corresponding original base head. A compact cubic field displaces vertices and its inverse transpose transforms normals. The field cache is shared by mesh resolution, base and recipe. The separate sculpt cache includes slider offsets and taper state. Vertex order stays stable for beard anchors, skeleton weights and expression targets.

Close models upload a two-dimensional glance to the iris shader. The pupil follows the difference between desired and current head yaw, plus target elevation. Returning to the light mesh clears the uniform. Kit decals use bounded atlas coordinates and explicit texture gradients.

## 0.40.0 shared model surfaces

`world/body_contours.gd` reshapes the existing bind-space kit and limbs. The torso and legs have independent smooth deformation regions, with normal correction and clearance for cuffs and hems. The opening of each shorts leg transfers hip influence to its own upper leg. The ten surface pairs for five builds at two resolutions are shared across the squad.

`world/surface_detail.gd` creates an adaptive edge split plan per reference topology. Each selected edge gets one shared curved midpoint. Bone weights, colour masks, UVs, normals and tangent frames follow the split. The original vertices retain their indices for facial hair. All head shapes and expressions share the reference topology. The camera switches the whole playing model using the existing head-detail thresholds. Suits retain their original tailoring.

`Look.proportions` uses a private random stream based on the registration or player ID for missing sliders. Saved and authored arrays take priority. The new player editor starts from its own defaults.

## 0.41.0 hands, secondary motion and replays

`world/hand_rig.gd` appends four three-joint chains to each bare hand at the first close view. The original 27 names, order and bindings stay intact. Each chain starts in the palm frame. A shared 51-bind skin and a cached copy of each detailed limb mesh redirect only the finger and tip influences. Thumb opposition uses the existing thumb joint. A distant view restores the original skin and mesh, leaving the added joints idle for reuse. Gloves use their original rig at both distances.

`Athlete.follow` derives fabric tension from thigh, upper arm and chest transforms. The shader uses the player's breathing phase for rib movement and flutter. `Look.grain` creates a shared mipmapped, periodic relief texture from a private random stream. The anatomical face atlas is sampled at its original coordinates.

`game/cameras.gd` stores three packed four-component vectors per actor beside each transform sample. They hold grip, pointing and toe rolls, the four facial blend weights, then gaze, wind strength and cloth phase. Playback interpolates these with the same cut and blend as the ball and calls `follow` to recompute derived joints and kit deformation. It restores the live detail sample on exit. Clips remain in memory and expire with the rig.

## Version 0.42.0

- `career/roles.gd` is everything about more than one position. `position` on a player stays the main one, and nothing else in the career had to learn a second meaning of it. The created player may also carry `roles` (position to 0–100), `learning`, `wish`, `places` (figures per position), `tried`, `moved_role` and `aim`. None of them has to exist, so older saves open unchanged and older versions ignore them.
- `know()` is the larger of what was learned and `base()`: neighbours from `KIN`, or `data/positions.json` for real players. `rating()` compares how the six abilities fit two positions (`WEIGHTS`, `USUAL`) and takes off a little for what is not known yet. `adopt()` moves `skill`, `rating` and `potential` together, and `aim` keeps the target of the season for the old position.
- `selection.gd::plan()` returns `position` as well. `_judge()` is the old decision for one position. `plan()` asks it for the main one, for the wish, and for known positions if a starter is missing or the main one leads to the bench. Everybody who needs the position of the day asks `Roles.today()`.
- `medical.gd::covers()` treats the squad place that the created player borrows like a gap that needs somebody for the middle. With `plain` it leaves that out, otherwise selection and covers would ask each other for ever. `Roles.eleven()` is the line-up for the match: a copy in which only the created player has another `position`.
- `Skills.learn()` is the one door for every match that was played or simulated. `Roles.played()` hangs on it and reads `line.places`, minutes per position, which `game/places.gd::book()` writes into the figures of the match.
- `game/places.gd` belongs to a match and changes `role_slot`. `match.gd::station()` was cut out of `destination()`: where a position belongs at the moment, without pressing, passes or runs. The map uses it for the ring and `game/drills/shape.gd` for all players, so the drill teaches exactly what the match does.
- `ui/positions.gd` draws the page, a tab of `club.gd::pathway()`.

## Version 0.43.0

- `data/sagas.json` holds every word of the storylines: `arcs` with `start`, `steps` and `ends`, and `feats` for great moments. A chapter has a title, a text (or several, chosen by season), a `size` (0 book only, 1 news or a letter, 2 a scene, 3 a great one), what it moves (`by`), a `stake`, a news story and the shots of its scene (`show`).
- `career/saga.gd` is the engine. `signs()` turns the career into numbers and yes or no, and `holds()` reads conditions such as `senior forward dry>=5 !hurt` against them. New storylines need no code unless they need a new sign. State lives on the player as `saga` (`arcs`, `book`, `done`, `queue`, `rest` and a few counters), so older versions ignore it and older saves get it on first use, with the past marked as done.
- Doors into the engine: `Life.after` for every match, `Career.advance` at dawn, `Market.accept` for a move, `Awards` for a broken record, `season_over` before the table is cleared, `trophies()` and `prizes()` whenever the hub or the gala asks. Nothing else in the career knows about storylines.
- `due()` hands out one smaller scene per round and great ones at once. `scene()` fills in the words, `answer()` applies an answer through `Story.apply` and remembers it on the storyline as `pick`, which endings may ask for.
- `ui/cinema.gd` plays shots on the page `cinema`, `world/scenery.gd` builds the places. The stage is a `SubViewport` with its own world and without physics interpolation, because the first frame of a new camera would otherwise come from the origin. Screens, front pages, the painted wall, the shirt and the bus board are small 2D viewports that are drawn again every half second until portraits and photos are ready.
- People in the scenes are `world/athlete.gd` with `sit()`, `talking`, `gaze`, `hoist` and `joy`. Crowds are the supporters of the stadium (`world/crowd.gd`), people seen from behind are the guests of the gala.
- `game/commentary.gd::recite()` can hand back the words it has chosen, for subtitles.
- `career/newsroom.gd` adds the stories of the chapters to its own as the kinds `saga <key>`.
- `ui/chapters.gd` draws the tab Storyline of `ui/story.gd`.
- With `FE_TEST` set the hub does not open scenes by itself. `FE_SAGA` switches that on again for tests.

## Version 0.47.0

- The scripts are written in `tools/story/*.txt`, a small language explained at the top of `tools/story/build.py`, which checks and compiles them into `data/story.json`. Every line of dialogue is a shot of `show`, as before, with `who`, `line`, `do` (mood and camera), `cast` and `at`. Old and new storylines share the engine `career/saga.gd`.
- `career/scenes.gd` holds what is not a storyline: scenes of ordinary weeks, of match days and of managers, the signs only these scripts ask for (`signs`, `since`, `office`), the choice between scenes that fit (`_pick`, more exact conditions weigh more) and the film of a season (`remember`, `recap`). A manager keeps the store in the office, a player on the player.
- Answers can leave a flag (`+milo_coach`). `is_milo_coach` is then a sign. `_go_on` leaves out chapters that hang on another answer. Flags of a storyline are cleared when it begins again.
- Storylines have three rows: great (2), about people (`slow`, 2) and small (1). `Scenes.waiting` holds everything back while scenes have not been seen.
- `ui/cinema.gd` is the player. `before()` and `half()` are the doors from `main.gd` around a match: the match is hidden and stands still. The film is a `SubViewport` with its own world, a second one of half the size measures distances (`focus.gdshader`), and `develop.gdshader` puts both together. `MODERN` maps the shots of 0.43.0 to the new places, `world/scenery.gd` still draws those with a crowd.
- `world/stage.gd` is one place with its people: seats, moods, pairs, who looks at whom. `world/director.gd` plans a shot from eye positions and tests with `TriangleMesh.intersect_segment` whether furniture or a head is in the way. `world/actor.gd` extends the footballer with recorded acting, seats, props, gaze and lips. `world/cast.gd` says who exists, what they look like, wear and sound like.
- `world/film_set.gd` reads rooms from `art/sets/*.bin` (written by `tools/sets`, format in `tools/sets/pack.py`) with one light map each, stored as the square root of the light divided by six. `OUTDOORS` are panoramas: the lower half is projected on the ground from the height of the original camera, so that it stays in place when ours moves.
- `tools/sets/builder.py` places boxes, tubes and Poly Haven models, unwraps them with xatlas, lights them with Cycles through `bpy` and cleans the result with Intel Open Image Denoise. `tools/bake_acting.py` turns motion capture into `art/athlete/acting.bin`. `tools/voice/story.py` records and packs voices into `art/voice/story.bank`, found by the MD5 of voice and line. `tools/compose.py` writes the music.
- Head shapes are packed in `art/athlete/faces.bin` and unpacked on a background thread when the game starts. The game waits for it when it closes.
- `FE_TEST` keeps scenes from opening by themselves, `FE_SAGA` switches them on, also around matches.

### ChatGPT's 0.42 to 0.46

Their source was not in the repository, only the Windows builds on the branches `downloads-v0.42.0` to `downloads-v0.46.0`. The changes were read back from the build of 0.46.0: scripts from the compiled tokens, shaders as they are, compared with the build of 0.41.0 and put on top of the source of 0.41.0. The result was merged three ways with this branch. Comments of the new files were lost on the way.

- New: `world/neck.gd`, `eye_hair.gd`, `footwear.gd`, `boot_contact.gd`, `contact_shadows.gd`, `tailoring.gd`, `player_response.gd`, `running_form.gd` and `ui/studio_ball.gd`, with `shaders/eye_hair.gdshader` and `reaction.gdshaderinc`.
- `world/athlete.gd` carries them for everybody, so also for `world/actor.gd`. An actor has its own head movement (`nod`) next to `head_pitch` of the footballer. Clothes marked `civil` have no tailoring.
- A recorded frame of a replay has six rows per player: sway of the hair, reaction and wear came to hands, expression and gaze.
- The creator has a tab for boots, the biography moved from the sixth to the seventh.

## Version 0.48.0

- `ui/open_match.gd` runs matches without a career. It gets one Dictionary with names, badges, line-ups, shirts, ground, clock and score, keeps it as `main.cup_fixture` with the key `open`, and calls `over` with the result and `back` to leave. The rest of the game asks for `cup_fixture.has("open")` where a career would be needed. `game.mode` is "quick" for a whole team and "player" for one player, who is always number 9 of the line-up. Their position says where they stand.
- `career/contest.gd` holds the rules of Tournament Mode. A tournament is a Dictionary in `user://tournaments/NN.save`, written with `career/storage.gd` and a copy of the state before. Teams are keys, "n:Brazil" for countries. Squads come from `here()`, a career that is started for this purpose and never saved, and from the opening squads of `ui/selection.gd`. Matchdays use the same rows as `career/tournaments.gd`, so `Tour.table`, `Tour._league_phase` and `Tour._goals` are shared.
- `career/classics.gd` reads `data/classics.json`, builds the players and judges the goals. `state()` gives 1, 0 or -1 for reached, open and lost, during the match and after it. Results are kept in `user://great_matches.save`. The data is written by `tools/classics/build.py` from `matches.txt` and `people.txt`. With `--worldcup` and `--reports` the tool compares every line-up with who was on the pitch in that minute.
- `game/controls.gd` has one list of actions with standard keys, buttons and the letters used by prompts. `shown()` and `renamed()` turn a standard letter into the one that is in use. Only differences are stored, in the section `controls` of `user://options.cfg`.
- Difficulty is `match.hardness`. It shifts the abilities of slots 11 to 21 when a match is prepared, their pace, and `rigor(i)` for shots. Drills and simulated results do not use it.

## Version 0.49.0

- `career/marks.gd` is the one place for match ratings. `parts(row, position, against, minute)` returns [name, how often, points] for everything that counted, `rating()` adds them to the starting value of the position. `game/match.gd` uses it in `performance()`, which now looks at one player per step instead of 22. `ui/report.gd` and `ui/live_mark.gd` show the same parts.
- New counters in a row of `match.stats` are in `Marks.FRESH`. `pass_to()` notes the pass on its way in `shipped`, and `give()` hands it to `Marks.delivered()` when a team mate gets it. `builder` is who found the player that gives the last pass.
- `Marks.guess()` and `simulated()` work out the same figures for matches nobody plays, from a seed, so that `career.advance()` and `Legacy.record()` get the same rating. `Marks.book()` adds them to `squad()[9].work`, which belongs to one season and is optional in a save.
- `career.aims()` lists every way to the season target. `Development.lesson()` takes the result of `Marks.craft()`.
- `game/instinct.gd` decides about shots of the computer. `takes()` runs before `craft.play()`, `careful()` before an ordinary pass. Returning true without an action means: keep the ball. `surprise()` sets `match.unset`, which shortens the reach of the goalkeeper for that shot.
- `world/actor.gd`: `_steady()` runs after the recording, the arms and the head. It smooths every joint twice, limits its speed, keeps the hips near one place and puts the feet on the floor last. Families in `SWING` run to the end of a recording and back. `REST` names the part of a recording in which the legs are still.
- `career/bin.gd` moves the files of a deleted career to `user://deleted/<kind>_<slot>_<time>/` and back. It only removes files the game has written itself.
- `ui/onward.gd` simulates one round per step with `career.simulate()` and compares a few values before and after to know when to stop.

## Version 0.50.0

- `career/agenda.gd` is the one place that knows what a week consists of. `matches(c)` collects youth friendlies (`cups.gd`), youth and senior internationals and youth cups (`youth.gd`, `nations.gd`) and club cups (`tournaments.gd`), played or not, in a fixed order, and gives each a number of days before the end of the week. Because the order does not depend on what has been played, the days stay when one of them is over. The result is kept until something it depends on changes (`_stamp`).
- `last(c)` is the match that ends the week, `next(c)` the first one still to be played, `day_of(c, fixture)` the day of a fixture. `ui/home.gd` offers `next(c)` on its large tile.
- `events(c)` returns everything else as {before, icon, title, text, go, tone}. `go` is a word that `ui/agenda.gd` turns into a page. `without(c)`, `television(c)` and `elsewhere(c)` belong to it. `round_of(c, week)` and `played(c)` look forwards and backwards. None of them changes a career.
- `career/week.gd` asks the agenda for match days. Kinds of days that belong to a match are in `GAMES`, `camp` is a day with the national team. `finish(c, fixture)` lives the days before that fixture, `over()` is also true for days that were passed without a plan.
- `ui/agenda.gd` draws the page, the cards of matches in `ui/week.gd`, and starts matches with `play()`, which remembers the page. `main.hub()` asks `returns()` before it opens the hub.
- `data/players_origin.json` holds the ids and line numbers of the rows of `data/players.json` in the same order. It is excluded from the export.

## Version 0.51.0

- `world/moves.gd` holds the choreography of every skill move as plain tables: stations of the ball, stations of the left and right foot, turn, lean and pace over time, written for a player who leaves to the right and mirrored for the left. It knows nothing about a match. `ball()`, `yaw()`, `pace()`, `body()` and `foot()` read them.
- `world/trickery.gd` puts an athlete into a move: `begin()`, `pose()` for trunk and arms (called by `_overlay`), `foot()` for the place, weight and direction of a sole (called by `_ground` for each foot). A station `down` becomes a fixed place in the world when the foot lands. Stations that play the ball take their place from the table of the ball.
- `game/tricks.gd` is the match side: `enrol()` reads stars and favourites from the profile, `know()` those of the created player, `choose()` and `start()` begin a move, `steer()` replaces the movement of that player, `carry()` the place of the ball, `_sell()` decides about the defenders, `finish()` and `drop()` end it. `boost()` slows those who were beaten. `yields()` handles buttons during a move.
- Actions `move1` to `move4` are in `Controls.LIST`. The right stick is read in `tricks.asked()`.
- `career/flair.gd` answers `stars(p)`, `weak(p)` and `loadout(p)` for every player. Published values come from `data/flair.json` (groups of ids by code). The created player has `flair` = {stars, weak, xp, foot, slots, book} on the player, made on first use, so older careers need no conversion. `after()` is called from `Skills.learn()` for played and simulated matches, `practise()` from the skill school.
- `ui/moves.gd` is the tab, `ui/move_stage.gd` the 3D view, which plays the same tables. `game/drills/flair.gd` is the drill. `tricks.school` turns off luck there.
- Moments `beat`, `nutmeg`, `ankles`, `flick` and `slip` tell sound, commentary and the photographer what came of a move.

## Version 0.52.0

- `game/whistle.gd` is the watch of the referee. It listens to `moment` (`note()`) and to restarts (`restart()`) and writes seconds of the match into `lost`. `minutes()` makes the board from it and the score, `tick()` shows it just before the time, `due()` is when the half may end. `added_time` of the match is what stands on the board.
- `blows()` is asked in every step of open play, `stops_here()` while the ball is dead, `after_goal()` before a kick-off. When the time is up, `_alive(side)` decides whether an attack goes on, and `last` holds it. `why` and `late` say how the half ended. `match.end_half()` does what comes next: half-time, extra time or the end.
- `pace()` is how fast the clock runs. In a last attack it runs in real seconds.
- After the final whistle `closing` counts down, `farewell()` moves everybody, then `match._finish()` sends the result. With FE_TEST set this takes no time. Tests end a half with `whistle.at_once()`.
- Incidents have a `label` such as 90+4 beside the plain number `minute`, which careers go on using.
- `ui/added_time.gd` draws the plate, the sign and the board.

## Version 0.53.0

- `game/mind.gd` decides for whoever has the ball and is not controlled. `match.decide()` asks `instinct.takes()`, `craft.play()`, the shot rules and `try_cross()` first, then `mind.choose(i)`, eight times a second.
- `place(depth, wide)` is how near a goal a place is, `stand()` adds the room and the grass in front, `loss()` is what it costs to lose the ball there. `_run()` compares nine directions, `_met()` is when the first opponent could be there, `duel()` the chance to get past. `pass_for()` returns the best pass with `sure`, `spare` (metres to spare over every opponent) and `ev`. `_taste()` holds the style of play and how much they look for you.
- `last` keeps the last decision with everything it was compared with. `way` is where the player runs, `match.dribble_line()` reads it through `course()`.
- `instinct.rather()` turns a pass near the goal that would hardly arrive into a shot. It replaces `careful()`. `craft._first_time()` takes its pass from `mind.pass_for()`.
- `game/support.gd` (`match.helpers`) moves up to five team mates by at most five metres from their station so that a pass can reach them. `match.destination()` adds `shift(i)`. `station()` stays as it was for the guide of your position.
- `block.steps_out()` picks who goes to a runner: the one with the shortest time to a point on their way.

## Version 0.69.0

- `career/eleven.gd`: `legacy.record()` passes everybody with a mark to `note()`, which fills `career.weekly` (not saved). `close()` picks the eleven with the places of `awards.gd`, keeps it in `legacy.eleven` and counts for the created player in `elevens`.
- `career/place.gd` keeps `place` on the player while a battle is on. `dawn()` begins one, `after()` compares the marks of a round while `weekly` is still filled, `pull()` goes into `selection._judge()`. `place_rest`, `place_tried` and `place_won` keep the peace.
- `ui/eleven.gd` and `ui/place.gd` are the pages. The milestones page has room for ten roads now.

## Version 0.68.0

- `game/cameras.gd`: `_follow()` tracks the controlled player through a point that slides to the next one. When the place of the camera is still more than nine metres away, `_take_off()` and `_travel()` bring it there. Real cuts are left for `fresh_start()` (kick-off, behind the wipe), a change of camera and the change of ends, when only the numbers jump.
- `match.melting` is sent before players are put in place (`restarts._go_on()`, `tackles.aftermath()`). `rig.melted` keeps the rig from announcing it twice.
- `match.quickness()` and `nimbleness()` favour the controlled player. `restarts.rushed` shortens a wait on request.

## Version 0.67.0

- `career/legend.gd` keeps `houses` on the player, a small book for each club by name. `count()` is called from `chronicle.note()`, `rise()` also after a title in `_rollover()`. `_seed()` builds the books of older careers once. `career.advance()` opens them before a match is in any figure, so that nothing counts twice.
- `ui/matchday.honour()` brings the standing into the ground with what `world/stadium.gd` already had for the farewell: `tifo()`, `name_stand()`, and `banner()` from `main.gd`. `ui/legend.gd` is the tab.
- `career/interest.gd` works with `about(key)`, which describes a club at home or abroad in the same way. `opened()` writes to the player for clubs abroad, `universe.assessment()` lets a club that is ready ask for four points less.

## Version 0.66.0

- `game/cameras.gd`: a dead ball view begins with `match.melting`, which `ui/matchday.melt()` answers with the last picture as a fading layer. `_take_off()` and `_travel()` fly back: direction, height and distance to the point looked at are blended separately, so the camera goes round the play and not through it. `set_pieces.gd` ends its view with the kick of a delivery. `cutting` and the wipe are left for replays, kick-offs and changes.
- `career/interest.gd` keeps `watch` on the player: heat for each club by its key. `after()` runs after every league match, `market.recruit()` reads it, `closed()` cools down those that offered in vain.
- `career/arrival.gd` keeps `arrival` until the first day is over, and `pledge` for a promise, which `chronicle.note()` counts. It begins in `market.accept()`, `contract.join()`, `pathway.loan()` and `universe.move()`. `main.hub()` opens `ui/arrival.gd`; tests need `FE_ARRIVE` for that.
- `elsewhere` on the player keeps the league matches of a season that were played in another league, for `tally.gd`.

## Version 0.65.0

- `career/chronicle.gd` keeps `book` on the created player: `rows` (one small line for a match), `start`, `review` and `past`. `note()` is called where a result is settled: `career.gd` for the league, `tournaments.gd`, `youth.gd` (youth and national teams) and `academy.gd`. `close()` runs in `_rollover()` before the target and the table are reset, and opens the page of the next season at once, so that matches of the summer count there. `finish()` gives the points and the plan. A review nobody has read is filed by the next `close()`.
- `career/tally.gd` adds up the player in every competition from what is stored anyway: the league figures of the career, and the lines of cups, national teams, youth teams and the academy. Every page takes its goals and assists from `Tally.total(c, season, club)`, never from `season_goals` alone. `progress()` uses the sum for the club.
- `ui/season.gd` draws it. `totals()` is the page with every competition. `main.hub()` opens it once after the last round, before the summer and the new kits. Tests need `FE_BOOK` for that.

## Version 0.64.0

- `game/guard.gd` is about how well somebody defends. `wits(i)` turns `defending` into 0 to 1 (48 to 90). `jockeys()` and `hold_up()` in `match.destination()` cover the whole pitch and hand over to `wings.gd` out wide. `cover` is the second man of each side, looked for four times a second. `stands()` takes the place from `block.gd` and adds the slip, the step into the pass, or the place behind the duel.
- `tackles._meets()` makes the time after a lost duel depend on `wits()`. The slope in `match.wins_ball()` went from .011 to .013 for each point.

## Version 0.63.0

- `game/ahead.gd`: with `moments` on `run()` stops when `calls()` has something to say. `start()` opens a moment, `past()` says when it is over, `since` keeps them apart. `end()` sets up aiming when it comes back in the middle of a set piece of the created player.
- `ui/ahead.gd`: `highlights()` starts it, `_hand_over()` gives the match back with a short pause (`main.breather`), `watch()` runs from `main._process()` on the page of the match.

## Version 0.62.0

- `career/talks.gd` keeps `talks` on the player: when they talked, `start` and `rest` for one match, `hint` for one session, `promise` until it is settled. `selection._judge()` asks `pull()` and `rests()`, `career.train()` asks `taught()`, `career.advance()` calls `after()`. `ui/talks.gd` is the page.
- `career/milestones.gd` works everything out from what is counted already. Only `marks_taken` and `marks_told` are kept on the player. `notice()` runs at the end of a round. The page is a tab of `ui/story.gd`.

## Version 0.61.0

- `game/ahead.gd` runs the same match on without drawing. `begin()` sets the mode to "ai", mutes sound and commentary, puts every athlete to sleep (`athlete.asleep`) and shortens the match to `LENGTH`. `run()` calls `match.play_step()` for some milliseconds of each picture, `end()` restores everything. `match._finish()` calls `end()` before `finished` is emitted, so results are booked with the real mode.
- What belongs to the created player asks `ahead.mode` as well: no substitution by the computer, minutes by position, goals for the awards.
- `ui/ahead.gd` is the page. It switches off 3D in the viewport while it is open.
- `career/sharpness.gd` works out the boost from `form` and `fitness`. Nothing is saved. `main.start_game()` puts it on the line-up of this match only, `career.simulate()` and `career._improve()` ask for it.

## Version 0.60.0

- `game/wings.gd` has the wing. `delivery(i)` gives the best ball into the box with `kind` (early, high, low, back), `sure`, `chance` and `ev` in the measure of `mind.gd`. `mind.choose()` compares it with running and passing, `deliver()` plays it. `goes_on()` holds it back while there is `road()` ahead. The computer does not use `match.try_cross()` any more, which is left for the cross button and for drills.
- `sure` was set by what really came of the balls: with a marker close about one in five high ones arrives, low ones less often than a pass of the same length.
- `way(i)` is "outside" or "inside", made up once for each spell by `_size_up()` and kept for a moment. `mind._aim()`, `attack.pace()` and `attack._company()` go by it. For the one you control it is read from the run.
- Full-backs: `jockeys()` and `hold_up()` in `match.destination()`, `helps()` adds the second man where `pressure` is chosen.
- `air._skims()` lets a cross that stays below the height of a jump be fought for. `air.strength()` favours a defender close to the own goal. `match.pass_to()` keeps crosses out of the five-metre area. `instinct.surprise()` is larger after a ball across from the wing.
- `career/wing_play.gd` has the choices, kept in `legacy.wings`. `blend()` works them into a copy of the plan of a style, `match.set_style(team, key, wishes)` uses it, `match.wishes` keeps them when the style changes during a match. `ui/wings.gd` is the page.
- New fields of a style: `wingers` (1 line, -1 inside) and `delivery`. Only in a blended plan: `backs`, `side`, `focus`.
- `wings.tally` counts balls and chances for the report. `chance()` looks at `match.shipped`, the last pass.

## Version 0.59.0

- `world/drape.gd` holds five springs for each player (`HANG`: stiffness, damping, share of the push, pull of the air, furthest way). `step()` gets the places the cloth hangs from, `shown` is the result in the space of the body, sent to `kit.gdshader` as `hang_by[5]` with `live`. `swung()` keeps cloth on the body on the side it is blown against. `animate()` calls it every frame for somebody close to the lens and every other frame for the rest, with the time that has passed. `Drape.wind` is set by `elements.set_sky()`; people in portraits and films do not feel it.
- `athlete.record_detail()` writes `FRAME` (10) vectors for each person, four of them from `Drape.pack()`. `cameras._show_detail()` reads them with the same constant.
- `athlete._trail_hair()` is the spring for hair of every style with `loose` in `STYLES`. The longer the hair, the softer. `groom.gdshaderinc` gives each strand its own share of `sway` and `gust`, never into the head, and keeps its length.
- `tools/athlete/groom.py` has `locks()`: guides grown with the rules of a style, and everybody else follows the nearest one. `off_eyes()` limits the length over the forehead, `GRAIN` the precision of stored points. Styles in `Groom.SPIRAL` get more rows in matches.
- Hair takes only part of the shadow map, because it is too coarse for hair on hair. Varyings are clamped in the fragment shader: at the rim of thin strips they run past their ends.

## Version 0.58.0

- `stadium._grade()` makes the curve of the picture as a `GradientTexture1D` for `adjustment_color_correction`, from `LOOK.curve`, `dark` and `light`. `adjustment_contrast` stays at 1, because it takes the same off every channel. Things that are not lit (`crowd`, `led`, `sky_gain`) have to rise when `exposure` falls. `vivid` comes from the settings (`colours`).
- `LOOK.grass` is a factor on the colour of the turf against the colour of the light, sent by `pitch.tint()` as `hue` to the ground and the blades.
- `sun.shadow_opacity` is set after `_awning()`, and lowered there when the stands throw a shadow.
- `limbs.gdshader` has `relief()`: a height in millimetres on the skin sheet, from which the fragment shader takes the slope with two more samples. Only where one pixel covers less than 0.006 of the sheet. `definition` scales it.
- `kit.gdshader` shades the same long folds that `vertex()` moves. All skin and cloth shaders darken `AO` by the height of the normal in the world.
- `glint.gdshader` draws a cloud when `INSTANCE_CUSTOM.w` is 1. `crowd.gdshader` has `flashes`; a person flashes in a fifth of a second drawn from their place and the clock.
- `game/manners.gd` (`match.manners`) gives idle gestures through `gesture()` while `quiet()`. It has dice of its own, so a seed gives the same match as before. `athlete.let_go()` ends a gesture from where the arms are in under half a second.

## Version 0.57.0

- `bowl.shade(tall)` builds a simple mesh of the stands and the roof, both sides, fewer than 4,000 triangles. `stadium._awning()` hangs it into the ground as `awning`, which only throws a shadow and is never seen. It exists for `Climate.SUN` and `Climate.DUSK` without fog, with `stand_shade` from the settings (`shade`) and at least the first shadow level.
- With it the shadow reaches 125 metres, `directional_shadow_split_1` keeps the sharp part for the players in front, and `directional_shadow_pancake_size` lets a roof count that is behind the camera of the light. `_bearing()` turns the sun by the hash of the club. The height comes from `sky.sun`, kept between 30 and 64 degrees; in the evening the sun is low already, so the mesh is lower instead.
- `attack._company()` gives out `line past` and `line short` around a winger, `_reached()` looks for a place on the line that a pass can reach. Names that begin with `line` do not count in `arrived()`.
- In `mind.gd`, `WING` is the taste for a free man out wide when the middle is full and `CROSS` the worth of a place beside the box in `_byline()`, more when `arrived()` says that team mates are in there.
- `match.lanes` counts the seconds with the ball in the last third for each side: left, middle, right, as those who attack see it. `matchday.directions(g, side)` makes per cent of it, `arrows()` draws them, `figures()` has them as the twelfth row and `scorebug.FACTS` as `wide`.

## Version 0.56.0

- `ui/emblem.gd` draws the emblems: a frame and a sign from `MARKS`, or from `KIN` for names that contain another. `paint(canvas, palette, at, size)`.
- `ui/scorebug.gd` (`main.board`) is the scoreboard. `_ribbon()` to `_wide()` are the builds. Each sets `who` (the area of each team, for the goal effect), `corner` and `high` (where `added_time.gd` goes on) and `strip` (competition and facts). `tell()` gets the figures and only a change is drawn again. The labels `clock_label`, `score` and `tally` in main.gd hold the same as text and are invisible.
- `league_style.gd` has `SHOWS`: build, version, form, goal effect and facts. `show(key)` makes one from the name for everything that is not listed. A national cup is resolved with `mark` and another board in the colours of its league.
- `Style.form` is set by `Style.theme()`. `slab()` with a lean draws `formed()` in that shape. Without a competition it is `LEAN`, as before.
- `boards.gdshader` paints the first advert with `ground` and `letters`, set in `matchday.hoardings()`.
- `match.on_target(i)` is the only place that counts a shot on target.

- `cameras.gd` Broadcast: 9.3 metres high, 29.5 behind the play, lens 31.5 degrees. `close` raises and widens it on the near side.
- `turf.gdshaderinc` has `cut` (0 stripes, 1 wide, 2 squares, 3 diagonals) beside `rings`, so ground and blades agree. `stadium.apply_visuals()` picks it from the hash of the club.
- `elements.map` exists on a dry pitch as well, without the uneven channel. `turf.gdshader` shows its red channel through `used`, and `pools` brightens the grass under the floodlights.

## Version 0.55.0

- `career/climate.gd` turns `data/climate.json` into weather. `on(place, unix_day, hour)` returns a dictionary, always the same for the same arguments: `rain`, `snow`, `cover`, `wet`, `fog` from 0 to 1, `wind` in m/s, `way` in radians, `temp`, `sun` (its height), `clear`, `look`, `name`, `icon`. Nothing of it is saved. The dice of a day are mixed with those of the two days before.
- `of_match(career, fixture)` finds the ground with `host_of()`, the day with `Agenda.day_of()` and the hour with `kick_off()`. Menus and `main.sky_for()` both use it, so they agree. `choice(i)` is one of `CHOICES`, `training()` a milder day for drills, `real` is off when the settings decide.
- `main.start_game()` puts the dictionary into the meta value `weather` of the match before it enters the tree. `stadium.apply_visuals()` takes it or a number, and hands it to `match.elements.set_sky()`. `stadium.weather` stays the column of `LOOK`, 0 to 4.
- `game/elements.gd` (`match.elements`) holds the factors `roll`, `spring`, `skid`, `grip`, `legs`, `drain`, `slick` and `wind`. All are 1 or 0 on a dry day, so such a match is the same as before. `match.ROLL_DECEL` is a variable now. `push()` and `drift()` are the wind on a ball in flight and over a time, `trouble()` what a pass loses in `mind.arrives()`, `allows(i)` how much of the wind somebody aims against.
- `elements.map` is a picture of the ground with four pixels a metre: red for what has been trodden, green for the depth of the snow or for low places. It only exists with snow or a wet pitch. `world/weather.gd` sends it to the shaders at most six times a second.
- `world/weather.gd` (`stadium.air`) draws what falls (`fall.gdshader`, a box of air in front of the lens in which everything wraps around), splashes, breath and banks. `turf.gdshaderinc` has `lying()` and `standing_water()` for the ground and the blades of grass. `stadium._overcast()` mixes fog and snow light into the look of the hour.
- `audio.weather()` makes two loops, rain and wind, in memory. Nothing was added to the download for them.
- `profile.chill` is the temperature a player dresses for, set by `match._chill()` and read by `Tailoring`.

## Version 0.54.0

- `game/attack.gd` (`match.assault`) belongs to the side with the ball. Three times a second `look()` decides between a break and patience (`_weigh_up()`, read with `quick(side)`), counts who has come up (`ready(side)`) and hands out places (`spots`, `names`): `near`, `far`, `spot`, `left`, `right` and `line 1`, `line -1` for the wings. `match.station()` uses `place(i)`. It replaces `block.fill()`.
- `pace(i)` is how fast somebody runs with the ball, read by `match.urgency()` and by `mind`. `early(i, to, worth)` keeps `mind.pass_for()` from passes into an empty last third.
- `mind.keeping()` is the worth of having the ball in their half, `crowd()` counts opponents around a place, `_glance()` draws the time to look up, `_aim()` sends runs from out wide down the line. `spare()` takes the speed of the ball and leaves in `more` how many besides the nearest can reach it.
- `instinct.fair(i)` guards the older shot rules in `match.decide()`.
- `game/habits.gd` (`match.habits`) counts your attacks by lane with a memory that fades. `doubles()` sends a second man through `pressure`, `lean(i)` moves their midfield in `block.place()`.
