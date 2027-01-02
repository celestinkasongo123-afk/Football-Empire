# Verification for 0.69.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 135 suites passed: 133 headless ones in one run, `kit_render` and `close_replay` with a display.

New suite:

- `eleven`: the best of each position, everybody in it has played in the round, the same after saving, a manager career, counts, runs and milestones; rivals who are good or young enough, marks that move the bar, the weight in the selection, each deed, both ends, friends, and the pages.

Measured in about one and a half to two seasons each of six simulated careers (ST, LW, CM, CB, RW, GK):

- Between 8 and 16 places in the team of the week per career, about one round in five.
- One battle a season in most cases. They lasted between 6 and 28 rounds and all ended in favour of the created player, whose marks were good in all six. That a battle can be lost is covered by the suite.

Other checks:

- Pictures of both pages, the milestones, the results and the career hub were looked at.
- Robots pressed random buttons in player, academy and manager careers. No errors.
- A player career of 0.68.0 was opened and played on in this version, and one of this version in 0.68.0.
- The finished package (104.6 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.68.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 134 suites passed: 132 headless ones in one run, `kit_render` and `close_replay` with a display.

New suite:

- `smooth`: a change to a player forty metres away in six cameras, 55 seconds of play with changes of player (fastest step of the camera 0.64 m), a turn from a jog in less than 0.6 seconds, a goal kick and a corner that go on sooner after a button.

Steps of the camera of more than 2.5 m in one picture, in eight matches of three minutes each, without kick-offs and the change of ends:

| | 0.67.0 | 0.68.0 |
|---|---|---|
| In open play | 11 | 2 |
| At a goal kick | 2 | 0 |

The two matches with the jumps that were left were run again after the last corrections, with none in open play.

An earlier full run found that the faster player had heavier first touches (`control`). The risk was adjusted: 14 heavy touches in 240 passes, 19 with 0.67.0. `control` now counts a pass that leads to a heavy touch as arrived. `moments` expected a key moment for a goalkeeper in a half without shots; it no longer does.

Other checks:

- 32 matches with ordinary back lines: 0.59 goals and 2.9 shots against a side, the same as in 0.64.0.
- Robots pressed random buttons in a player and a manager career. No errors.
- A player career of 0.67.0 was opened and played on in this version, and one of this version in 0.67.0.
- The finished package (104.6 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.67.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 133 suites passed: 131 headless ones in one run, `kit_render` and `close_replay` with a display.

New suite:

- `legend`: the book of a club agrees with the book of the season, which counts on its own; every step and its gift once; goalkeepers; older careers; saving; the songs; cards, stand and song at home and nothing of it away; clubs abroad, how many of them, their letters and the page with their offer; the tab.

Other checks:

- Pictures of the tab, the list of clubs and a home match of a club legend were looked at.
- Robots pressed random buttons in player, academy and manager careers. No errors.
- A player career of 0.66.0 was opened and played on in this version, and one of this version in 0.66.0. A career of a season and a half from 0.66.0 found all its 52 matches, 30 goals and 15 assists in the book of its club. At first ten matches were missing. The way they are shared out was corrected after the full run, and the suites next to it (`legend`, `arrival`, `chronicle`, `life`) passed again.
- The finished package (104.6 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.66.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 132 suites passed: 130 headless ones in one run, `kit_render` and `close_replay` with a display.

New suites:

- `camera_flow`: six cameras, corners on both sides, wide and direct free kicks, both halves. One change of picture into the dead ball, announced so that it can melt, and no jump after the kick. The match camera is back within 1.5 seconds of a delivery and the ball is never behind it on the way.
- `arrival`: interest from good and poor matches, scouts, letters, offers of clubs that are ready, the agent, loyalty, numbers and team mates who keep theirs, first words, promises, loans, saving and the pages.

Time from the kick until the match camera is back, in seconds, one case each:

| | Broadcast before | now | Chase before | now |
|---|---|---|---|---|
| Corner, far side | 2.2 | 0.8 | 2.2 | 1.1 |
| Corner, near side | 3.8 | 0.8 | 3.8 | 1.1 |
| Wide free kick | 4.0 | 0.8 | 4.0 | 0.9 |
| Direct free kick | 0.9, with a jump | 1.5 | 0.9, with a jump | 1.2 |

Pictures of a corner and a free kick were looked at step by step.

Other checks:

- Robots pressed random buttons in two player careers and a manager career. No errors.
- A player career of 0.65.0 was opened and played on in this version, and one of this version in 0.65.0.
- The finished package (104.6 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.65.0

Godot 4.7.2 on Linux, every suite with its own user data directory. 130 suites: 128 headless, `kit_render` and `close_replay` with a display.

In the last full run 126 of 128 headless suites passed. `play_styles` ran into its time limit while pictures were rendered at the same time, and `mind` failed in one of its random cases (a pass to the covered one of two team mates). Alone, `play_styles` passed and `mind` passed four times out of four. Season figures were added to the player card after a match during that run, so all suites that show this card were run once more: no errors.

An earlier full run found that the additional milestone letters pushed others out of the inbox. Now a new letter takes the place of the old one.

New suites:

- `tally`: the sums agree with the book of the season, which counts on its own; a cup goal counts for the sum, the target, the career and the milestones; matches for the country do not count for the target; past seasons, saving, goalkeepers, the academy and the pages.
- `chronicle`: verdicts for different positions, a whole season, each plan for the summer, seasons nobody looked at, saving, the academy, and the page that opens by itself after an award night.

Grades of simulated seasons, overall 80 at three clubs each in eight positions: 5 A, 8 B and 11 C.

Other checks:

- Robots pressed random buttons in player, academy and manager careers and around the season page over six seasons. No errors.
- A player career of 0.64.0 was opened and played on in this version, and one of this version in 0.64.0.
- The finished package (104.8 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.64.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 128 suites passed: 126 headless ones in one run, `kit_render` and `close_replay` with a display.

New suite:

- `guard`: what somebody sees by their ability; patience of a good and a weak defender, alone and covered, after a long touch and when passed; the distance where a shot is on; the second man and who does not see it; slips of place; the step into the pass; whole attacks. It does not touch the one at the controls.

A back line and the man in front of it with a given ability to defend against the same attack, matches of three minutes, 24 with 0.63.0 and 32 with this version for each row:

| Ability | Shots against before | now | Expected goals before | now | Fouls now |
|---|---|---|---|---|---|
| 58 | 3.5 | 3.4 | 0.58 | 0.60 | 2.0 |
| 73 | 2.9 | 2.8 | 0.49 | 0.55 | 1.5 |
| 88 | 3.0 | 2.3 | 0.52 | 0.40 | 0.8 |

Goals against were 0.9, 0.6 and 0.6, which is too few matches to tell 73 from 88.

Other checks:

- A step of the match takes as long as in 0.63.0, 5.7 thousandths of a second in the middle of all cases.
- A robot pressed 1,080 random buttons in a player and a manager career. No errors.
- A player career of 0.63.0 was opened and played on in this version, and one of this version in 0.63.0.
- The finished package (104.8 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.63.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 127 suites passed: 125 headless ones in one run, `kit_render` and `close_replay` with a display.

New suite:

- `moments`: a free kick of their own that is aimed by hand after the match has run by itself, when a moment is over and when not, the way in and out through the pause menu, and matches of a striker, a goalkeeper and a defender in which every moment gives control back and the result is booked once.

In test matches, with nobody touching the controls, a striker had 8 to 11 moments in a whole match and 75 to 88 seconds on the pitch, a goalkeeper 6 to 8 and a defender 6.

Other checks:

- The page before the match, the page between two moments, a moment and the pause menu were looked at.
- A robot pressed 2,203 random buttons in two player careers and a manager career. No errors.
- A player career of 0.62.0 was opened and played on in this version, and one of this version in 0.62.0.
- The finished package (104.8 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650). How the moments feel to somebody who plays has not been tried either.

## Verification for 0.62.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 124 headless suites were run, 121 passed in the full run. The other three passed afterwards:

- `youthcups` did not know letters about milestones, which now belong to the mail of an academy player.
- `youth` had not waited long enough for the final whistle, which lets an attack finish. It waits longer now.
- `mind` saw a chip once where it expects a pass along the ground. Nothing in that part was changed, and it passed in three further runs. It depends on chance and can happen again.

`kit_render` and `close_replay` need a display and passed with one.

New suite:

- `talks`: a start that is granted with good form and refused with bad, for one match only; a rest without a match and with fitness; advice that counts twice once; promises kept and broken for a striker and a goalkeeper, nothing from the bench, none carried to another club; milestones, their points, the letter, several marks at once, and what somebody brings along; both pages and the save.

Other checks:

- The coach, the milestones and the hub were looked at.
- A robot pressed 2,230 random buttons in two player careers and an academy career. No errors.
- A player career of 0.61.0 was opened and played on in this version, and one of this version in 0.61.0.
- The finished package (104.8 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.61.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 125 suites were run. 122 of the 123 headless ones passed in the full run. `pad` failed because the new item had pushed Controls to another place in the pause menu, and passed after the item was moved. `kit_render` and `close_replay` need a display and passed with one.

New suite:

- `ahead`: the steps of the boost; the boost on the line-up of a match and not in the career; matches that run to the end by themselves for a striker, a goalkeeper, a manager and an exhibition, with every goal in the events, the round booked once, and mode, length and 3D restored; 14 times out of a match and back in, every other time in the middle of a set piece or a stoppage; no simulation of the farewell.

Other checks:

- The hub, Development, the pause menu and a match being simulated were looked at.
- A whole simulated match took about 15 to 25 seconds here without drawing.
- A robot pressed 1,309 random buttons in careers of a player and a manager. No errors.
- A player career of 0.60.0 was opened and played on in this version, and a manager career of this version in 0.60.0.
- The finished package (104.8 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.60.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 124 suites were run. 121 of the 122 headless ones passed in the full run. `cross_test` failed there because its new scene had the receiver offside, and passed after that scene was corrected. `kit_render` and `close_replay` need a display and passed with one.

New suite:

- `wings`: the ball that is chosen for a free man behind the line, a tall one at the far post and from further out, a leg in the way, nobody to play to, what a side likes, crosses that stay out of the five-metre area; going on with grass ahead and stopping when somebody is there, twelve whole attacks; strong foot and wishes in the choice between outside and inside; an overlap that gets the ball in the run, and full-backs who stay when told; a full-back who waits for help; crosses that stay low and are fought for; eight styles and every wish worked into them; the page in both careers, the save and the next match.

Changed suites:

- `attack` expects one more man at the edge of the box when the ball is deep on the wing, and 14 rows in the report.
- `cross_test` asks for the best ball into the box where it used to ask for a cross by reflex.
- `mind` found a mistake on the way: with the wings worth more somebody with grass ahead played it back to a winger. That was corrected, not the test.

Measured in matches of three minutes between computer sides, 52 with 0.59.0 and 64 with this version:

| | 0.59.0 | 0.60.0 |
|---|---|---|
| Actions in the last third out wide | 34 % | 43 % |
| Time there out wide | 38 % | 46 % |
| One spell on the wing | 0.93 s, 0.29 passes | 1.15 s, 0.41 passes |
| Crosses in a match | 4.5 | 2.1 |
| High balls that end in a shot | 57 % | 38 % |
| High balls that end in a goal | 25 % | 8 % |
| Low balls | 42 | 105 |
| Shots in a match | 7.2 | 6.0 |
| Goals in a match | 1.85 | 1.31 |

Another 32 matches with this version had 2.0 goals, so about 1.5 over all 96. A run of 32 matches is only good to about 0.2 goals.

What the choices do, 16 matches each: down the left 50 percent of the time up there is on the left and 19 on the right, through the middle 51 percent in the middle instead of 38. Told to cut inside, wingers go outside in 23 percent of the time, told to stay on the line in 77. These were measured before the last corrections.

Other checks:

- The pages were looked at in both careers.
- A step of the match takes as long as in 0.59.0, 5.9 thousandths of a second against 5.8 in the middle of all cases, measured twice side by side.
- A robot pressed 2,314 random buttons in careers of a player, an academy player and a manager. No errors.
- A player career of 0.59.0 was opened and played on in this version, and a manager career of this version in 0.59.0.
- The finished package (104.7 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.59.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 123 suites were run. The 121 headless ones passed in the full run, `kit_render` and `close_replay` need a display and passed with one. After that cloth and hair far from the camera were set to move every other frame, and `drape`, `footwork`, `cameras_test`, `hand_motion`, `athlete_test`, `motion`, `presentation` and `close_replay` passed again.

New suite:

- `drape`: cloth that hangs straight at rest, stays behind when a player sets off (more than 1.8 cm) and runs on when they stop (more than 1.5 cm), legs and sleeves of their own, limits, wind, no jump when somebody is put elsewhere; long hair that swings further than short hair, comes to rest and hangs down with the head on the side; a replay that gives back the same cloth and hair; and every hairstyle read from its file, with no more than four strands in a thousand in front of the eyes.

Measured in the test scene, for somebody who reaches 8.2 m/s and stops within a fifth of a second: the tail of the shirt is 4.7 cm behind while setting off, 3.1 cm in the sprint and 5.9 cm ahead after the stop.

Other checks:

- All 31 hairstyles with strands were looked at close and as in matches, next to 0.58.0, some from the side and from behind, and in blond, red and blue.
- Two players from setting off to standing still in six pictures, players in full stride in a match, and three film shots.
- All shaders were compiled with a renderer.
- A step of the match takes 5.9 thousandths of a second in the middle of all cases and 5.6 in 0.58.0, measured twice side by side.
- Drawing a frame at 1280 × 720 took 1 to 4 per cent longer than in 0.58.0, measured with a software renderer. A graphics card may behave differently.
- The file with all hairstyles is 9 KB smaller than before, although there are more points in it.
- A robot pressed 2,291 random buttons in careers of a player, an academy player and a manager. No errors.
- A player career of 0.58.0 was opened and played on in this version, and a manager career of this version in 0.58.0.
- The finished package (104.7 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.58.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 122 suites were run. The 120 headless ones passed in the full run, `kit_render` and `close_replay` need a display and passed with one. After that the small bars next to headings were corrected and the curve of the picture was made deeper. `broadcast`, `presentation`, `navigation`, `picker`, `settings6`, `shade`, `weather`, `world6` and `grounds` passed again.

New suite:

- `manners`: seven gestures, a way out of each that goes on from where the arms are and is over in three quarters of a second, tired players who lean on their knees, goalkeepers and leaders who point, and 150 seconds of a match in which nobody starts a gesture while the ball is in play.

Changed:

- `broadcast` draws the shapes of the leagues in small sizes at different places. It fails with the code of 0.57.0.
- `shade` checks the curve of the picture in all ten kinds of weather (always rising, dark tones keep all three colours), grass in a low sun, camera flashes only after dark, how dark the shade is, and both choices of colours.

The same moment in both versions, the middle of all grass in the picture, as red, green and blue from 0 to 255:

| | 0.57.0 | 0.58.0 |
|---|---|---|
| Sun | 50, 98, 5 | 50, 91, 23 |
| Evening | 48, 70, 5 | 45, 73, 25 |
| Night | 50, 103, 10 | 53, 94, 27 |

Other checks:

- Matches in sun, clouds, rain, heavy rain, snow, evening and at night, a small ground, the low graphics level, the creator, the hub, skill moves, a drill and two film scenes were looked at next to 0.57.0 or alone.
- Drawing a frame at 1280 × 720 took 2 to 7 per cent longer than in 0.57.0, measured with a software renderer. A graphics card may behave differently.
- A robot pressed 1,614 random buttons in careers of a player, an academy player and a manager. It found the missing bars, which are corrected, and no script errors.
- A player career of 0.57.0 was opened and played on in this version, and a manager career of this version in 0.57.0.
- The finished package (104.7 MB) was started with Godot on Linux and played 45 seconds of two matches.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650), and how it looks on other screens.

## Verification for 0.57.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 121 suites were run. In the full run 118 of the 119 headless ones passed. `match_test` failed because a player had more completed passes than passes, a mistake that is older than this version. It is corrected, and the 78 suites that play or build a match were run again after it: all passed. `kit_render` and `close_replay` need a display and passed with one.

New suite:

- `shade`: how much of the pitch lies in the shade in four big grounds at three heights of the sun and in the evening, always more in winter than in summer, never everything; less in a small ground; the sun in different places, never behind the far stand; no shade under clouds, in fog, at night, without shadows or when it is switched off.

Changed:

- `attack` checks who keeps a winger company, that the free man out wide is chosen when the middle is full, that whoever waits on the line leaves the shadow of an opponent, and left, middle and right for both sides.
- `broadcast` checks that a pass counts for whoever played it.
- `mind` failed once because the player on the ball was tackled before the pass. That happens about once in 30 tries, in 0.56.0 as well. Two checks have up to three tries now.

Shade on the pitch, in per cent, by the height of the sun:

| | 32 degrees | 42 degrees | 60 degrees | Evening |
|---|---|---|---|---|
| Santiago Bernabéu | 61 | 32 | 6 | 34 |
| Anfield | 40 | 14 | 0 | 12 |
| Johan Cruijff ArenA | 39 | 16 | 0 | 20 |
| San Siro | 43 | 20 | 0 | 19 |

24 matches of three minutes of the computer against itself in each version. The last eight of them were only looked at after the tuning:

| | 0.56.0 | 0.57.0 |
|---|---|---|
| Play in the last third that is out wide | 29 % | 40 % |
| Attacks that enter it out wide | 26 % | 40 % |
| Crosses a match | 2.2 | 4.3 |
| Shots a match | 6.9 | 6.8 |
| Goals a match | 1.5 | 1.5 |

Other checks:

- Five of the cameras, three graphics levels, the second half with changed ends and the switch in the settings were looked at in pictures.
- Drawing a frame at 1280 × 720 took 5 per cent longer in the sun and 11 per cent longer in the evening than in 0.56.0, measured one after the other with a software renderer. A graphics card may behave differently.
- A step of the match takes 5.6 thousandths of a second in the middle of all cases, as before.
- A robot pressed 2,418 random buttons in careers of two players, an academy player and a manager. No script errors.
- Careers of 0.56.0, a player and a manager, were opened and played on in this version, and one of this version in 0.56.0.
- The finished package (104.7 MB) was started with Godot on Linux and played 45 seconds of two sunny matches with shadows of the stands and counted attacks.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650), and how it feels to people.

## Verification for 0.56.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 120 suites were run on the final state. 116 of the 118 headless ones passed in the full run. `play_styles` ran out of time, because the machine had restarted and was two to three times slower than before, and passed alone with more of it. `tackles` failed there and in one of seven repeats because a defender of the computer did not go in within a second. They do in 421 of 439 cases, and did in 427 of 442 in 0.55.0, so the test gives them three tries now. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suite:

- `broadcast`: an emblem and a scoreboard for each of the 24 leagues with no two alike, one for every tournament, the six shapes of plates, both teams, the line of facts and the plate for added time inside the picture and not on top of each other in every league, facts, the goal effect, going on after a replay, the national cup, and shots on target.

Changed: `presentation` checks the new board, `weather` knows that a dry pitch has a memory too.

Found on the way: `match_test` failed once because a player had more shots on target than shots. That was a real mistake and is corrected.

The normal camera in two matches of 40 seconds of the computer against itself:

| | 0.55.0 | 0.56.0 |
|---|---|---|
| Height of the player on the ball, of 1080 | 109 | 112 |
| The same in the widest tenth of the pictures | 79 | 90 |
| Looking down | 24 degrees | 16 degrees |
| Players in the picture, of 22 | 8.8 | 12.4 |

Tele shows a player 94 instead of 74 pixels tall.

Other checks:

- Scoreboards of all 24 leagues and 12 tournaments, and whole pictures of matches by day, in the evening, at night, in snow and in rain were looked at.
- A step of the match took 5.6 thousandths of a second in the middle of all cases and 5.5 in 0.55.0, measured side by side.
- A robot pressed 1,314 random buttons in careers of a player and a manager. No script errors.
- A career of 0.55.0 was opened and played on in this version and the other way round.
- The finished package (104.7 MB) was started with Godot on Linux and showed the scoreboards of the Bundesliga and La Liga in two matches of 45 seconds.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650), and how it feels to people.

## Verification for 0.55.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 119 suites were run. In the last full run 115 of the 117 headless ones passed. `play_styles` and `mind` failed, were looked into and corrected as told below, and pass now. After that only the strength of the breath was changed. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suite:

- `weather`: a town for every club, possible numbers for all 368 places, known differences between them, the same day always the same, light and height of the sun, kick-off times, ten conditions, rolling and jumping in each, legs and slipping, puddles, wind and who allows for it, wet gloves, snow with tracks that half-time covers, winter clothes, an orange ball, a career round by round in which the menus promise what the match has, training, and the settings.

Changed: `picker` and `settings6` know ten conditions instead of five. `commentary` accepts a goal with the last kick as the end of a match.

Found by the older suites on the way:

- `cross_test` and `keeper` failed because the sunny condition had a light breeze. It is calm again.
- `calls` failed now and then, in 0.54.0 as well: a one-two you ask for came back in 45 of 80 cases, now in 56 of 64.
- `play_styles` counted 5 of 48 passes of the goalkeeper straight to an opponent, one more than it allows. Other draws gave 3 of 168 for this version and 6 of 192 for 0.54.0, so it was the draw. The test uses another one now, with 2 of 48.
- `mind` failed over a pass back with an opponent already there. That happens in 6 of 144 cases in both versions and is what they should do. The test only judges players who are free now.

How far a ball goes, kicked the same way:

| | 12 m/s along the ground | 20 m/s along the ground | high ball of 24 m, to the side |
|---|---|---|---|
| Dry | 19 m | 48 m | 0 m |
| Rain | 22 m | 55 m | 0.3 m |
| Heavy rain, without a puddle | 20 m | 51 m | 0.6 m |
| Snow | 13 m | 33 m | 0.2 m |
| Snowstorm | 12 m | 31 m | 0.9 m |
| Strong wind | 19 m | 48 m | 1.2 m |

Matches of three minutes, 21 of the computer against itself in each kind of weather:

| | Goals | Shots | Passes | Slips |
|---|---|---|---|---|
| Sunny | 1.8 | 7.0 | 78 | 0 |
| Heavy rain | 2.0 | 7.0 | 76 | 3.0 |
| Snow | 2.1 | 7.0 | 76 | 1.9 |
| Strong wind | 2.1 | 7.1 | 77 | 0 |

- With a robot in place of the player on the easiest level, 12 matches each: 2.8 goals in the sun, 2.9 in heavy rain and 3.2 in snow.
- These matches were measured before the breeze and the one-two were corrected.
- A step of the match took 4.8 thousandths of a second on a dry pitch, 4.7 in 0.54.0, 4.8 in heavy rain and 5.1 in a snowstorm, on the machine used for the tests.
- Drawing a frame took 414 to 434 thousandths of a second in snow, rain and fog and 398 and 442 in two measurements in the sun. That is a processor doing the work of a graphics card, so it only says that weather costs little, not how fast the game runs.

Other checks:

- Pictures of every condition, of the training ground, the hub, the week, the agenda and the match preview were looked at.
- A robot pressed 1,949 random buttons in careers of two players and a manager. No script errors.
- Careers of a player and a manager from 0.54.0 were opened and played on in this version, and a career of this version in 0.54.0.
- The finished package (104.7 MB) was started with Godot on Linux and played two and a half minutes in a snowstorm: 57 passes, 6 shots, 2 goals and one slip. It knows the towns of all 478 clubs and has the new voice lines.
- Not tested: Windows itself, a real controller, rain, wind and the new voice lines by ear, the target computer (Ryzen 5 2600, GTX 1650), and how it feels to people. The numbers are from robots.

## Verification for 0.54.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 118 suites were run. The 116 headless ones passed on the final state. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suite:

- `attack`: a break when nobody is back, patience when all are in place, nobody waits for ever, places in the box for a ball out wide and in the middle, nobody offside or with two places, players who really get there, styles of play and the score, the time to look up, firm passes, two opponents who reach more than one, midfielders on their way back, sides in front near the end, opponents who learn your side and forget it again, and whole attacks.

Changed: `block` finds the places in the box in their new home. `mind` allows a little less ground in the first second and a half.

Measured in matches of three minutes of the computer against itself with the same line-ups, 32 for 0.53.0 and 28 for this version. The real matches are those named in DATA_SOURCES.md.

| | 0.53.0 | 0.54.0 | real |
|---|---|---|---|
| Attackers in the box with the ball in the last third | 0.21 | 0.43 | 1.7 |
| Seconds of an attack in the last third | 2.1 | 2.7 | 10 |
| Attacks there that last longer than eight seconds | 0 % | 5 % | 35 % |
| Passes in it | 0.6 | 0.9 | 2.1 |
| Attacks that end with a shot | 55 % | 43 % | 22 % |
| Balls that come into the last third out wide | 27 % | 28 % | 70 % |
| Shots and goals a match | 9.1 and 1.8 | 6.4 and 1.5 | |

- It is closer to real football in most of this and still far from it. Play down the wings did not become more.
- Shots come from better places: 16.9 instead of 18.4 metres in 16 matches, 0.32 instead of 0.22 goals from each.
- With a robot in place of the player, 24 matches each: 1.9 goals a match and 1.5 before, five at most. The robot scored 0.46 and 0.25 a match.
- A step of the match took as long as before, 4.7 and 4.8 thousandths of a second on the machine used for the tests.

Other checks:

- A robot pressed 2,065 random buttons in careers of two players and a manager. No script errors.
- A career of 0.53.0 was opened and played on in this version and the other way round.
- The finished package (104.6 MB) was started with Godot on Linux and played two and a half minutes of a match: 39 passes, patience in 48 percent of the time, three places in the box, and opponents who had learnt the side of the player.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650), and how it feels to people. The numbers are from robots.

## Verification for 0.53.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 117 suites were run. The 115 headless ones passed on the final state. In a run before that `footwork` and `calls` failed and `play_styles` ran out of time: the first was a mistake in the test, the second a real one (a one-two you ask for came back in only half of the cases), the third had other measurements running beside it. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suite:

- `mind`: what places are worth, eight styles of play with a free player and grass ahead who must not play it back, a player alone in front of the goal, a free man further up or beside, the way out of trouble in front of the own box, the difference between Route One and Tiki-taka, how they look for you, team mates who step out of a shadow, the defender who steps out, runs that end, and whole matches.

Changed: `instinct` checks shots instead of passes that would hardly arrive. `footwork` pressed a button for a whole move and started a second one by chance, now it counts once. `play_styles` plays a little less before each of its 48 goalkeeper passes.

Measured in 32 matches of three minutes of the computer against itself for each version, with the same line-ups:

| | 0.52.0 | 0.53.0 |
|---|---|---|
| Passes back by somebody free with grass ahead | 15 % | 1 % |
| Passes back although a safe one forward was on, a minute | 0.44 | 0.01 |
| Long balls and clearances, a minute | 2.5 | 1.1 |
| Of them from the own half and lost, a minute | 0.97 | 0.26 |
| Seconds on the ball before a pass | 0.84 | 1.03 |
| Passes that arrive | 82 % | 85 % |
| Goals and shots a match | 1.9 and 8.7 | 2.1 and 10.1 |
| Runs of more than 25 metres a match (16 matches for 0.52.0) | 0.8 | 0.5 |

- Long balls although a short safe pass was on did not become fewer (0.34 and 0.41 a minute). Most of them are now changes to the free side on purpose, and 51 instead of 42 percent of them arrive.
- Matches of six minutes, nine for each version: 2.0 goals and 14.9 shots, 1.9 and 14.2 before. None of the new ones had more than three goals.
- 2,031 passes along the ground: 87 percent were expected to arrive, 88 percent did.
- The first version of the new logic let players run through the whole team. The cause was in the defence: a tired striker followed the runner while eight others watched. The one who can meet the runner now steps out.
- A step of the match took 4.7 instead of 4.6 thousandths of a second on the machine used for the tests (four cores, no graphics card). The slowest ones stayed about the same.

Other checks:

- A robot pressed 1,926 random buttons in careers of two players and a manager. No script errors.
- A career of 0.52.0 was opened and played on in this version and the other way round.
- The finished package (104.6 MB) was started with Godot on Linux and played two and a half minutes of a match: 56 passes, none of them back by a free player.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650), and how it feels to people. The numbers are from robots.

## Verification for 0.52.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 116 suites were run. 113 of the 114 headless ones passed at once. `set_pieces` expected half-time to cut off a waiting free kick, which the referee now allows once. It checks both cases now and passes. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suite:

- `whistle`: what every cause costs, the board by the score, no whistle while a side attacks in the last third, the end after a goal, a save, a clearance or a ball out of play, one last corner or free kick, penalties always, extra time, the moment after the final whistle, whole matches, the plate and the board on screen, and the recorded lines.

Changed: `changes`, `match_test`, `prospects`, `tournaments`, `screens`, `shootout` and `tackles` end a half on the second where they need it.

Measured in matches of the computer against itself, 16 for the old version and 12 for this one:

- 0.51.0: a lead of three got five minutes, level matches 3.1 on average. 10 of 32 halves ended while a side was attacking in the last third.
- Now 1 to 3 minutes in the first half. In the second 3 minutes with a lead of two, 3 to 7 with one goal between the sides, 3 to 4 when level. None of 24 halves ended while a side was attacking in the last third. Leads of three and more did not come up, the suite checks that they get 0 to 2 minutes.

Other checks:

- A robot pressed random buttons in careers of a player and a manager. No script errors.
- A career of 0.51.0 was opened and played on in this version and the other way round.
- The finished package (104.5 MB) was started with Godot on Linux: boards by the lead, and a first half that waited for an attack and ended when the ball was cleared.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.51.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 115 suites were run. The 113 headless ones passed. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suite:

- `tricks`: all 17 skill moves to both sides in a match. At every contact the foot is less than nine centimetres from the ball, the ball never sinks into the grass or jumps, and the player has it afterwards on the side the move was meant for. Good dribblers fool a defender more often than poor ones, nobody is fooled from far away, repeating a move helps less, nutmegs succeed or hit the legs. The four favourites on their keys, a pass in the middle of a move, one move after the other. Stars of real and invented players, learning, the page with the preview of every move, the way to the skill school, and what a played match brings to the career.

Changed: `drills` plays the skill school to the end, `footwork`, `motion`, `craft` and `controls` know the new moves and keys, `national` and `youthcups` the new field and message.

Measured:

- Feet during the moves at three speeds and to both sides: up to five centimetres from the ball at contact. A foot that stands on the grass moves less than 1.7 metres per second for single frames at landing, before the last correction up to 11.
- Matches of the computer against itself, 16 each with the same seeds: 1.6 goals and 13.8 shots a match, 2.0 and 13.5 in 0.50.0. That difference is within chance. About seven skill moves a match, two opponents fooled.
- A robot in place of the player, 16 matches in this version and 12 in 0.50.0: 0.8 goals of its own a match and 0.7 before, 2.8 goals altogether and 3.1 before.
- A robot plays the skill school with 84 to 96 points of 96 at one, three and five stars.

Other checks:

- A robot pressed random buttons in nine runs. It found a crash when a move was picked up and the page left through another tab. Fixed, with a test. After that no script errors.
- Another robot lived around the skill moves page, the skill school and matches. It found that skill moves of league matches did not reach the career. Fixed, with a test.
- Careers of 0.50.0 were opened and played on in this version and the other way round, for a player and a manager.
- The finished package (104.4 MB) was started with Godot on Linux: the skill moves page with its preview, an elastico in a match, the skill school, the stars of a whole league (352 of 360 published) and the new commentary.
- Not tested: Windows itself, a real controller with its right stick, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.50.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 114 suites were run. The 112 headless ones passed. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suite:

- `agenda`: every match that can be played in the weeks of three careers (academy at 16, a professional of 17, an international) is in the list on a day of its own, with the training of the national team before it. Events have a title and a page, and nothing about the first team reaches the academy. What is announced for the next round takes place. A manager. The pages with every line, two matches of the same week started from their cards, the result on the day, the way back to the week, and days that do not move.

Changed: `week` knows several matches in a week and days with the national team.

Measured before and after, matches that were due and matches the week showed:

- Academy player of 16, two seasons: 18 of 95 before (the academy league and the trial included). Now all, 51 of 51 besides the match at the end of the week.
- Now also all for a professional of 17 (32 of 32), an international of 20 (12 of 12), one of 25 (29 of 29) and one of 24 from a small country (14 of 14).

Other checks:

- A robot lived only in This week and the Agenda, in four careers over one to two seasons, and started 201 matches from there. Whenever a match was due there was a button for it. No script errors.
- Another robot pressed 4,534 random buttons in seven careers. No script errors.
- Careers of 0.49.0 were opened and played on in this version and the other way round, for a player and a manager.
- The finished package (104.3 MB) was started with Godot on Linux: a week with two youth matches and the academy league, the first one played from its card with the way back to the week, the agenda, and the player archive with all 31,326 names.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.49.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 113 suites were run. 108 of the 111 headless ones passed at once. `career_test` expected that a match without a goal teaches next to nothing and `national` that a player has no new fields; both were changed. `block` had looked at one random attack only and now takes the middle one of five; the old version marks exactly as closely. All three passed afterwards. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

New suites:

- `marks`: ratings of nine positions, parts that add up, passes in both directions, simulated matches of 400 seeds per position, the season target by another way, saving, the live rating with its notes, real passes on the pitch, and the report.
- `bin`: the question before deleting, keeping, deleting, bringing back with checkpoint and photographs, a place that is taken in the meantime, the career that is open, the limit of five, names that do not exist, several rounds at once with a stop at an injury, and the button for the positions.
- `instinct`: when somebody shoots, carries on, passes across or waits, what a pass of the player changes, and 14 attacks from the edge of the box.

Changed: `film` also checks that feet stay in place, that nobody turns away while talking, that hands are not too fast and that knees stay under a table.

Measured before and after:

- Scenes, every ninth of the game with about 7,000 seconds of people: feet slid 3.4 to 4.8 m per person and minute, now 0. Legs of people who sit swung for 2 to 3 s a minute, now not at all. The fastest one in a thousand hip movements went from 1.8 to 0.1 m/s, jolts of the head from 26 to 2 m/s².
- About 280 passes to a team mate in the opponents' half: 30% ended in a shot, now 48%. 3.7% ended in a goal, now 9%. 39% were lost, now 22%.
- 24 whole matches with a robot as a playmaker: 0.21 assists a match, now 0.54, and 1.6 chances created, now 2.5. Goals per match 2.5 before and 3.2 now, those of the playmaker's own team from 0.9 to 1.2.
- Its rating rose from 6.6 to 7.3 on average.

Other checks:

- A robot pressed 3,291 random buttons in five careers, with deleting and bringing back. No script errors.
- Careers of 0.48.0 were opened and played on in this version and the other way round, for a player and a manager.
- The finished package (104.7 MB) was started with Godot on Linux: three rounds in one go, a match with the live rating, the report, a scene in which the feet of the coach did not move, and a career deleted and brought back.
- Not tested: Windows itself, a real controller, sound by ear, the target computer (Ryzen 5 2600, GTX 1650).

## Verification for 0.48.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 110 suites were run. 105 of the 108 headless ones passed at once. `pad` and `flow` expected the old arrangement of the title screen and were changed, `play_styles` ran out of time while something else was using the computer and passed the next time. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility). After that a few words in the scenarios and the drawing of stars were changed, and `classics`, `contest` and `flow` passed again.

New suites:

- `contest`: all eleven real formats with the strongest and the weakest team that can take part, every size and form of own tournaments, who meets whom in the groups, no early second meeting, goals against scorers, two legs seen from both sides with penalties, damaged and full files, the way back from every page. Then a cup of four that is won on the pitch from the first page to the roll of honour, a guest from a career who plays alone, and a match that is left in the middle.
- `classics`: the facts of all 52 matches from both sides, shirts that can be told apart, every kind of goal reached, open and missed, starts in extra time, with ten men, in a second leg and at the first whistle, Istanbul to the last penalty, stars that stay, the file, and matches of one's own making.
- `controls`: standard buttons, changing places, keys that cannot be taken, triggers, nonsense in the file, hints, the dead zone, and five levels that get harder one after the other while drills stay the same.

Changed: `pad` knows the new title screen.

Compared: 86 of 104 line-ups with the sources by `tools/classics/build.py`, by name, number, score and dismissals. That found nothing after the corrections except two minutes that are wrong in the source. The other 18 were read by eye.

Measured with a robot that plays like a keen person, six matches per level, own goals against others: Beginner 3.3–0.7, Professional 1.0–1.5, Legend 0.7–1.8. In the scenarios the same robot turned 0–3 in Istanbul into 5–4 once in three tries.

Other checks:

- A robot pressed about 2,900 random buttons in the new modes and 1,300 in the settings, with and without a career. No script errors.
- Careers of 0.47.0 were opened and played on in this version and the other way round, for a player and a manager.
- Two matches with commentary and the ceremony after a final, without the shortcuts of the tests. That showed the error that kept the commentators from calling the lift of a trophy.
- The finished package was started with Godot on Linux: six starts of great matches, a Champions League with a match played in it, both menu pictures and the page for the buttons are in it.
- Rendered and looked at: all pages of both modes with several competitions, nine historic pairs of teams on the pitch, the title screen, settings, buttons and the page with the controls.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer (Ryzen 5 2600, GTX 1650).

# Verification for 0.47.0

Godot 4.7.2 on Linux, every suite with its own user data directory. The version with the new scenes was tested on its own first: 104 suites passed headless. Then ChatGPT's changes were merged and all 107 suites were run again. 104 of the 105 headless ones passed at once. `air` counted one header on goal in twenty tries where it wants more than two. Measured over some 180 tries on both sides it was 21 percent before and 18 percent after the merge, so twenty tries were too few. It now makes sixty and passes. `kit_render` and `close_replay` need a display and passed with one on the merged version (Mesa llvmpipe, Compatibility). After that the camera for wide shots, the bus, the museum and the packing of some pictures were changed, and `film`, `film_days`, `picker` and `air` passed again.

New suites:

- `scenes`: every sign, flag, person, mood, place and answer in `data/story.json` exists, every spoken line has a recording inside the bank, another answer leads to another chapter and another ending, the four promises to the coach, pauses between scenes of ordinary weeks, scenes for finals, hat-tricks, red cards and heavy defeats, the four settings, Manager Career with its store in the save, the film of a season with and without pictures, and a real match with scenes before it and at half-time.
- `film`: all 36 places with their seats, 26 characters in every mood, lips that follow the voice, pairs, and the camera: 288 shots in 24 rooms, 13 of them with a hidden face when it was first measured. Then all scenes of the 37 storylines from the first shot to the last, with answers.
- `film_days`: the same for all 183 single scenes.
- `fittings`: what came from ChatGPT's versions. 54 combinations of fit, hem, sleeves and socks in two levels of detail, boots and tape, five running styles that differ, feet above the ground, sweat, rain and drying, faces, the armband, everyday clothes without tailoring, saved choices, damaged values and the seven tabs of the creator.

Changed: `air` makes more tries, `saga` checks the storylines of 0.43.0 and the three rows, `creator` knows the new tab.

Measured:

- Simulated careers with random answers over two and three seasons: 33 to 38 scenes per season in a league with 38 rounds, about 25 chapters, 10 scenes of ordinary weeks and up to 2 great moments, without those around matches. In the first academy season 20. Most are shown in the round they belong to, none waited longer than three.
- Building a place takes 70 to 250 ms here, the first one of a session 0.8 s.
- 808 recordings, 2,786 seconds. Speech recognition got back at least 88 percent of the words in all but 11 of them, and those differ in how numbers are written.
- Eleven whole matches with a computer that plays like a keen person: 3.0 goals and 13 shots a match, against 2.2 and 11 in 0.43.0. The highest score was 2–4.
- A step of the match takes about 3.2 ms here instead of 2.7 ms because of the new feet, gaze and reactions of ChatGPT's versions.
- The commentary was encoded with a little less data. The distance between the spectra of original and stored sound rose from 4.1 to 5.0 dB.

Other checks:

- Careers of 0.43.0 and of ChatGPT's 0.46.0 (started from its published build) were opened and played on in this version, for players at 16 and 22 and for a manager, and careers of this version in both of them.
- ChatGPT's scripts were read back from the build. The method was checked on 0.41.0, where build and source both exist: all 177 scripts could be read, and line numbers, names and values match.
- A robot pressed about 7,900 random buttons in five careers (players, a boy in the academy, managers, four countries) with scenes switched on, more than 1,000 of them inside scenes. No script errors.
- The finished package was started with Godot on Linux: all 36 places, voices, music, five whole scenes and the boots tab are in it.
- Rendered and looked at: about 150 shots in all 24 rooms and all 12 places outside, with four clubs, by day and at night, questions and answers, the page with five storylines, the settings, the film of a season, the creator with kit, boots, face and body, and the match from the normal camera and from close up.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer (Ryzen 5 2600, GTX 1650).

# Verification for 0.43.0

Godot 4.7.2 on Linux, every suite with its own user data directory. All 103 suites were run on this version. 101 passed headless, `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility). After that the scenes, the storylines, the portraits and the pose of goalkeepers were corrected, and `saga`, `likeness`, `model_detail`, `hand_motion`, `motion`, `presentation`, `suits`, `creator`, `athlete_test`, `wardrobe`, `settings6`, `navigation`, `national`, `news`, `keeper_drills`, `keeper`, `keeper_career`, `youthcups`, `story` and `life` passed again.

New suite `saga`: every sign, voice, place and token in `data/sagas.json` exists and more than 600 texts are complete, every storyline starts with its signs and not without them, a silence from its beginning to the goal that ends it, limits and pauses, letters and scenes for the three settings, answers that decide an ending, the Ballon d'Or at 17, hat-tricks, firsts, a title without a defeat, an older career without a book, the lines on the goal card, every scene of every chapter from the first shot to the last, skipping, the hub, the pages with none to three storylines and the collection.

Measured with simulated careers:

- 5 to 13 scenes per season with a club, 4 in the first academy season, after pauses between the small storylines were added. Before that it was up to 19.
- A 17-year-old striker won the award with 64 goals, the gala ran, and the scene `ballon_teen` with its ten shots and the last card followed at once.
- Building a scene takes 2 to 50 ms here without a graphics card. The open bus is the slowest.

Other checks:

- Careers from 0.37.0 and 0.42.0 were opened and played on, for players, the academy and managers. A career of this version opens in 0.42.0.
- A robot pressed about 4,300 random buttons in three careers with scenes switched on, more than 400 of them inside scenes. No script errors.
- Rendered and looked at: all fifteen kinds of shots with several clubs, a goalkeeper and a national team, the page with none, one and three storylines, the collection, the settings, the hub, the preview of a match with the banner in the stand, the goal card, and portraits of a striker and a goalkeeper.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer.

# Verification for 0.42.0

Godot 4.7.2 on Linux, every suite with its own user data directory. This version starts from 0.41.0, whose 99 headless suites all passed here before anything was changed. `kit_render` and `close_replay` need a display and passed with one (Mesa llvmpipe, Compatibility).

All 102 suites were run on this version. 98 passed, the two that need a display passed with one, and two needed a new expectation: `national` compares a player before and after a match and did not know the figures per position, `youthcups` allows only letters that belong to the academy, and the hint about positions is one of them. Both pass. After that the plan New position, one letter and the first picture were corrected, and `week`, `drills`, `positions`, `national`, `youthcups` and `keeper_career` were repeated.

New suite `positions`: ratings of every position against every other, neighbours, the outside foot, real second positions, learning by training, sessions, drills and matches, limits, the coach with and without a wish, a missing starter, two centre-backs, the line-up as a copy, a season, saving, the change of the main position and back, offers, call-ups, the academy, the page with all its focus ways, a match with a change of places and the figures from it, and shadow play from start to end.

Measured with simulated seasons of a player of 22 to 28 years:

- Attacking midfielder who learns the right wing: 50 % after 24 rounds with team training alone. With three sessions a week and matches there after 4, natural after 17.
- Striker who learns centre-back: 35 % after 17 rounds with two sessions a week, 50 % after 27, still the starting striker in all 30 matches.
- The first version of the plan New position had three sessions of 7 fitness. It left the striker on the bench in 12 of 20 rounds. It now has two of 5.

Shadow play with a robot: 102 to 120 points if it knows the place, 77 to 100 if it is 4 metres wrong until the ring appears, 66 to 81 with 7 metres, nothing if it stands still. Medals at 45, 68 and 92.

Other checks:

- Careers from 0.37.0 and 0.41.0 were opened and played on, for players, the academy and managers. A career of this version with a second position opens in 0.41.0.
- A robot pressed random buttons on all pages in four careers, about 6,000 steps, and 2,700 more around the page Positions. Another one played parts of 8 matches with random keys and 13 changes of position. No script errors, and overall and rating of the player always agreed.
- Rendered and looked at: the page, the week and its diary, the training ground, the drill, the hub, the squad page, an offer, a moment, the news, the pause menu, the map in a match and the first picture after starting.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer. Second positions add no work to a frame except the ring on the map.

# Verification for 0.41.0

Godot 4.7.2 on Linux passed 25 isolated headless suites with no script errors. The tested suites were `model_detail`, `hand_motion`, `athlete_test`, `likeness`, `motion`, `creator`, `cameras_test`, `replays`, `keeper`, `keeper_drills`, `keeper_career`, `footwork`, `presentation`, `wardrobe`, `suits`, `settings6`, `match_test`, `season_kits`, `club_kits`, `kits`, `air`, `scoring`, `calls`, `changes`, `tackles`. The full suite was not rerun.

`hand_motion` checks every added joint has a valid bind and vertex weights across five builds, changes in grip during a call, pose-dependent kit uniforms, skin reuse and the separate keeper path. `cameras_test` checks the interpolated finger, toe, expression, gaze and cloth channels after a buffer wrap and checks restoration when skipping playback.

Mesa llvmpipe Compatibility rendered a 1920×1080 generated line-up for visual checks of a sprint, shot, raised hand and close face. The white sock cuff check in `kit_render` measured 1,694 bright pixels and no dark pixels. The chest print remained visible at both angles. No images were saved to the project.

`tests/package.sh` verified the Windows x64 archive, extracted executable, embedded pack, audio and 22-player match. Both `tests/kit_render.gd` and `tests/close_replay.gd` passed with Godot loading the extracted executable as the main pack on Linux. The latter uses a real display and FE_TEST=1 to check a 51-bone player calling for the ball in a saved replay. Native Windows launch and target GPU performance remain unverified.

# Verification for 0.40.0

The new `model_detail` suite in `tests/run.sh` exercises 100 generated identities and all five body builds. It checks both camera distances, index bounds, normalized skin weights, thigh attachment at the shorts hems, expression channels and skeleton transforms during running, kicking, sliding, heading and catching.

On Godot 4.7.2 Linux with Mesa llvmpipe Compatibility, `tests/kit_render.gd` passed at both angles. A synthetic 22-player match at 1920×1080 showed thigh clipping in two running poses and a shooting pose. The same three views cleared after adjusting the garment weights and clearance. No images are stored in the repository.

Sixteen targeted headless suites passed on the final model code. They were `model_detail`, `athlete_test`, `likeness`, `motion`, `creator`, `suits`, `kits`, `replays`, `wardrobe`, `presentation`, `cameras_test`, `settings6`, `match_test`, `footwork`, `keeper_drills` and `club_kits`. The full suite was not rerun.

The Windows x64 ZIP passed integrity and extracted binary comparisons. On Linux, Godot loaded the embedded data and ran a 22-player match. Both `model_detail` and `kit_render` also passed from the package. Close models used 9,505 head vertices, 4,767 limb vertices and 9,962 kit vertices. Native Windows performance is unverified.

# Verification for 0.39.0

Godot 4.7.2 on Linux. The likeness suite now checks both mesh resolutions for 12 bases and six player-specific shapes, cache reuse, expression count, finite normals, head changes, eye direction and reset on zooming out.

Run `FE_TEST=1 godot --audio-driver Dummy --script tests/kit_render.gd` with a display. On Mesa llvmpipe, the previous shader yielded zero red and zero white pixels in the test region. With the fix the front view yielded 8,040 red pixels and 725 white pixels. The rotated view yielded 7,050 and 652. The check reads the frame in memory. Native Windows and GTX 1650 performance remain untested.

Thirteen headless suites passed with isolated data directories: `likeness`, `athlete_test`, `creator`, `motion`, `kits`, `club_kits`, `wardrobe`, `presentation`, `match_test`, `scoring`, `replays`, `cameras_test`, `settings6`. The first gaze assertion assumed world axes for both teams. It passed after the fixture placed the target in front of each player in local space and reset the head turn and scan clock.

The Windows ZIP passed the archive test and binary comparison. Godot on Linux ran an embedded match with 22 players. The rendered kit check passed against the exported pack with the same pixel counts. The full suite was not rerun.

# Verification for 0.38.0

Godot 4.7.2 stable, Linux x86-64. Each suite in `tests/run.sh` ran headlessly in a separate data directory, with three suites running concurrently. The full run passed 96 of 97 suites. All 97 have passing results after targeted reruns. No visual captures were written.

- `likeness` checks all 497 listed Premier League players, unique face shapes across the Bournemouth list, and Junior Kroupi in a 22-player match. It checks the registered UID, two mesh resolutions, zoom and distance changes, the Low setting, expression continuity and beard switching. It covers taking control, loading a save, editing a build and previewing, cancelling and saving Squad look.
- `creator` exercised 469 changes, the saved build and the match model. `settings6` tested independent player detail, the graphics panel and migration from the combined setting. `squads` checked the ranges of the supplied faces and opened, saved, reloaded and played 23 careers. The model, editor, settings, replay and squad checks were repeated after refinements.
- `python3 -I tools/import_squads.py --check-looks` reproduced 920 profiles from the shipped tables. No roster or ratings file changed.
- The first set piece run had no keeper claims or punches in its sample of corners. The test seeded the global and flair generators but left the set piece and air generators random. With those generators also seeded, the original assertions passed.
- The drills tests initially reported objects left at shutdown. The roster checks instantiate drills without entering the scene, leaving three commentary voices per drill unparented. Freeing these alongside the other test nodes removed the warning on rerun.
- Checked the creator and match at 1920×1080 in the Compatibility renderer on Mesa llvmpipe. The close and distant Kroupi heads had 5,323 and 1,461 vertices. Also inspected frontal and side portraits in memory.
- `tests/package.sh` exported a Windows x86-64 executable. ZIP integrity, file comparison, the embedded game boot, 22-player smoke test and sound checks passed. A separate `--main-pack` run of `tests/likeness.gd` passed against the unpacked executable. These checks used Linux Godot. Native Windows execution and target GPU performance remain unverified.

# Verification for 0.37.0

Same machine and method as 0.26.0. All 96 suites were run headlessly with isolated saves on the finished rules. 95 passed, `changes` had a line in the wrong order and passes since. After that shots under pressure, goalkeepers and the matches of a goalkeeper were tuned once more, and the 27 suites that play matches or drills were repeated. `drills` then showed that four drills had become easier or harder. Their medals were adjusted, and it passes.

New suites: `block` with the back line, players between ball and goal, marking in the box, runs into the box and into gaps, and offside. `strikes` with fake shots, clean contact, low shots, first touches and nets. `changes` with the change of ends (stick, cameras, map, old replays, a goal in the second half), the choice of players, the scene, both sets of figures and what a career makes of them.

Changed expectations: `play_styles` gives the back line time to get into place. `restarts` allows players to be put in place for a corner, which has a camera of its own. `keeper` also looks from behind the goal after half-time.

Measured before and after, matches of three minutes between two computer teams, in brackets 0.36.0:

- With the ball in front of the goal 5.2 to 6.2 of the ten defenders are behind it (4.7). The back four is 2 to 3 metres out of line (6 to 7.5). Of the attackers in the box 30 to 37 of 100 have nobody within 3.5 metres (50).
- Through balls 6.9 to 7.4 per match (2.0), goals 1.7 (1.4), shots 7.4 (8.9), crosses 3.1 (3.8), corners 0.5 (1.1). 24 matches, 12 of 0.36.0.
- With a robot at the buttons 2.8 goals per match in 24 matches (2.8 in 12). It has the ball for 37 seconds (38), shoots 3.5 times (5.0) and scores 1.0 goals (1.9). It only runs and shoots and uses none of the new moves.
- For a user in goal 3.8 shots per match come in (4.5), in 11 matches.
- Unhindered shots of a player of 75, goals of 100 from 10, 16 and 23 metres, measured before the last tuning: standard 90, 46 and 15, with perfect contact 99, 55 and 28, low 83, 55 and 23, curled 93, 50 and 9.
- Goalkeepers of the computer lost 3 of 151 passes to an opponent. Before their estimate was corrected it had been 11 of 155, and 4 of 168 in 0.36.0.

Checks beyond the suites:

- A robot pressed random buttons for about 650 minutes of matches in Player Career, as goalkeeper, in Kick Off and in Manager Career. No impossible places, speeds or poses and no play that stands still.
- Careers from 0.36.0 were opened and played on, and one of this version with 0.36.0.
- One step of a match takes 3.3 to 3.7 ms in this version and 3.6 to 3.7 in 0.36.0, measured one after the other.
- Nets at a goal, a low shot and the side netting, a fake, a first touch, all cameras and replays after half-time, corners, free kicks and the goalkeeper's view after half-time, both kinds of substitution scenes, the panel, the report, the controls and the settings were rendered and inspected.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer.

# Verification for 0.36.0

Same machine and method as 0.26.0. All 93 suites were run headlessly with isolated saves. 90 passed. The other three failed on their own expectations and pass after these changes:

- `life` counted 50 interview questions, there are 59.
- `drills` expected every drill in one list. Goalkeepers have a list of their own now.
- `ricochet` waited for an opponent who took 18.3 seconds, with 18 allowed. The same scene played 24 times gives the same waiting times in 0.35.1 and in this version, and one of them is 20 seconds. The test uses six fixed scenes now.

After the full run a goalkeeper who is second choice was given more matches. `keeper_career` and `keeper_drills` were repeated after that. The pictures from the finished package showed that the crossbar and the radar could hide the ball, so both fade now, and the 21 suites that use the goal, the camera or the match display were repeated.

New suites: `keeper` with saves without and with a dive, a dive to the wrong side, reach by skill, crosses caught and punched, a striker who comes alone, passes out of the hands, skipping ahead, the camera and penalties. `keeper_drills` with the five drills and all texts. `keeper_career` with squads in every league, two seasons, moves, loans, the academy, a taken over real goalkeeper and the figures. `farewell_match` got the evening of a goalkeeper, `prospects` stayed as it was and the academy programmes for goalkeepers are in `keeper_career`. `tests/run.sh` had missed nine suites since 0.32.0, they were run by hand. It has all of them now.

Checks beyond the suites:

- Whole matches in goal, three minutes long, abilities 75, nine each: a robot that dives after 0.24 to 0.34 seconds and picks the right side nine times out of ten lets in 0.3 goals and stops 88 of 100 shots on target. Without touching a button it is 1.7 goals and 32 of 100.
- Reach of a dive against a hard shot from 17 metres: 2.0 metres to the side with abilities of 55, 2.8 with 75 and 3.4 with 95.
- Drills, 30 rounds each by the same robot and by nobody, middle values: shot stopping 80 and 36 points, high balls 67 and 22, one on one 58 and 20. Penalties: two of eight saved. The first pass is easy, the robot found all eight men every time. The medals were set from that and not with people.
- Outfield matches with a robot, 12 each: goals 2.8 (3.3 with 0.35.1), shots 11.0 (11.8), completed passes 84 of 100 (83). The differences are within chance.
- New goalkeepers of 63 to 72 at clubs of the Premier League play 14 to 18 of 36 league matches in the first season, somebody of 79 plays 34.
- A robot pressed random buttons through goalkeeper careers and the other modes. No impossible places, speeds or poses and no play that stands still.
- Careers from 0.35.1 (professional, academy and manager) were opened and played on, and one outfield career of this version with 0.35.1. A goalkeeper career should not be opened with an older version, it was not tried.
- One step of a match takes 3.5 ms in this version and in 0.35.1, measured side by side on a busy machine.
- Creator, hub, squad, training, abilities, people, ambitions, week, drills, feed, national team, academy, trial, set pieces, match with card and ring, skipping, penalty, corner, shoot-out, result, report, news and the farewell were rendered and inspected.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer.

# Verification for 0.35.1

The changes to waiting teams, standing players and the goalkeeper's eight seconds are covered by new checks in `ricochet`.

- All 90 suites were run headlessly with isolated saves on the final game code. 89 passed and `craft` failed. Its check for a switch of play tried 400 times for something that happens in about one of 120 tries. Measured with 300 repeats, it missed by chance 8 times with this version and 9 times with 0.34.0, whose code for it is the same. The check now tries 3,000 times, and the suite passed after that.
- A match in which nobody touches the buttons goes on now. Before, it stood still for up to a minute.
- Goals with a robot at the buttons, three-minute matches: 3.2 in 32 matches, 2.6 in 21 with 0.34.0. The margins are 0.3 and 0.35, so the difference is not certain, but it may well be a little higher.

# Verification for 0.35.0

Same machine and method as 0.26.0. All 90 suites passed headlessly with isolated saves and no logged errors. After that run the place a player is heading for was stored for a step in place of being worked out twice, and the 20 suites that play matches or drills were repeated. New suites: `ricochet` with blocked and deflected shots, charged down crosses, balls by the line, loose balls, the calm build-up, dribblers and support for the one on the ball, and `calls` with high balls and crosses by length, low crosses, one-twos, runs on request, the second presser and the ring.

Changed tests: a high ball leaves when the button is let go, and computer teams play fewer one-twos.

Checks beyond the suites, always three-minute matches:

- Between two teams of the computer, 14 matches, in brackets 0.34.0 with 12: tackles 4.6 (0.6), fouls 0.9 (0.1), throw-ins 1.1 (0.1), corners 1.4 (0.7), crosses 3.1 (2.7), one-twos 2.6 (10.3), goals 1.7 (1.9). On average 4.6 team mates of the one on the ball run forward (5.6).
- With a robot at the buttons 3.1 goals in 14 matches, in 0.34.0 2.5 in 16. The samples are small and goals differ a lot from match to match.
- Shots with nobody near go in as often as before: 56, 36 and 21 of 100 from 8, 14 and 24 metres for the player.
- A robot pressed random buttons through about 1,200 minutes of matches in all three modes and looked for impossible places, speeds and poses and for play that stands still. None were found.
- A match was played from the walk-out to the result with replays and wipes, without errors.
- A career from 0.34.0 was opened and played on, and one of this version with 0.34.0.
- One step of a match takes 2.5 to 2.8 ms on this machine, the same as 0.34.0 measured alongside.
- The wipe, the ring, a deflected shot, the goalmouth and the page Controls were rendered and inspected.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer.

# Verification for 0.34.0

Same machine and method as 0.26.0. All 88 suites pass headlessly with isolated saves and no logged errors. The full run found one fault, a goal in a match without names in the line-up. After it was fixed, `match_test`, `commentary` and the other suites that play whole matches were repeated. The suite `commentary` is largely new: who may stop whom, that a sentence ends at a recorded pause, that a conversation waits for an attack to be over, that remarks are dropped when they are no longer true, replays, the score at half-time, and a whole match in which at most seven lines in a hundred are stopped, only by a chance, and none of Cormac's remarks begins during an attack.

Checks beyond the suites:

- Every line of whole matches was logged with its time, what happened around it and whether it was stopped. In 0.33.0 10 of 92 lines a match were stopped, 6 of them with more than 0.6 seconds missing, and the two spoke 67% of the time. Now it is 1 in 353 lines in three matches played from the walk-out to the result, with replays and the page at half-time, and 47 to 54% of the time.
- A match of 12 minutes has about 350 lines. No sentence of more than four words came twice, apart from a goal of the same player. Short calls do.
- The game recorded its own sound during matches, and speech recognition listened to every line. Of the longer lines it got back 97%, in 0.33.0 90%, where several ended early. No clip stops while it is loud.
- All new recordings were checked by speech recognition when they were made.
- A robot pressed random buttons through about 260 minutes of Player Career without errors.

Not tested: how it sounds to a person, Windows itself, a physical controller, and the speed on the target computer.

# Verification for 0.33.0

Same machine and method as 0.26.0: a cloud machine with four cores and software OpenGL. All 88 suites passed headlessly with isolated saves and no logged errors. After that run three small things changed, the sleeves of the officials, their place when the camera cuts to a set piece, and a rounded number in the diary, and the suites that use them were repeated. New suites: `restarts` with the officials, cards, the walk to the tunnel, advantage in both ways, throw-ins, goal kicks and offside in which nobody moves more than a step at a time, `air` with 44 headed duels, crosses, dives, your buttons and the jump itself, and `craft` with give and go, tricks, cutbacks, switches, the held pass, goalkeepers off their line and the switch button.

Changed tests: free kicks far from goal are taken a moment later, a tap on Pass counts when the button is let go, crosses in the crossing drill can be headed away, and a cross without opponents is tested without opponents.

Checks beyond the suites:

- Goals in three-minute matches: 1.9 between two teams of the computer in 14 matches, 2.7 with a robot at the buttons in 12. In 0.32.0 the same scripts gave 1.4 and 2.6 in 9 matches each. The samples are small. Four to five headed duels a match, where there were none.
- With nobody else around, 56, 36 and 21 of 100 shots from 8, 14 and 24 metres go in for the player, and 32, 14 and 10 for the computer. In 0.32.0 it was 77, 59 and 24, and 46, 29 and 8.
- A robot pressed random buttons through about 1,900 minutes of matches in all three modes and looked for impossible places, speeds and poses and for play that stands still. None were found.
- A robot pressed about 4,500 buttons in two careers without errors.
- A career from 0.32.0 was opened and played on, and one of this version with 0.32.0.
- One step of a match takes 2.5 to 2.8 ms on this machine, 0.32.0 measured alongside 2.1 to 2.6.
- Cards, advantage, offside, throw-ins, duels, a diving header, the walk-out, the line-up, the shoot-out, the trophy and the changed pages were rendered and inspected.

Not tested: Windows itself, a physical controller, sound by ear, and the speed on the target computer.

# Verification for 0.32.0

Same machine and method as 0.26.0: a cloud machine with four cores and software OpenGL. All 85 suites passed headlessly with isolated saves and no logged errors. After that run two small things changed, the strands of hair at the temples and the place from which the ball leaves a sliding player, and the eight suites that use them were repeated. New suites: `footwork` with momentum, bends and braking, the library of steps, feet that stay where they stand, the swing of every kick, power, first-time play, tricks and shoulders, and `tackles` with every way of going in, slides that win the ball or miss it, loose balls, jumps, stumbles and falls that end on two feet, fouls with the moment afterwards, red cards, goalkeepers at the feet of a striker, the marks in the grass and vibration.

Changed tests: medals and drills with the new limits, 30 corners with fixed dice, the end of a match without a foul being sorted out at that moment, and standing players who shift their weight.

Checks beyond the suites:

- The same players and scenes measured in 0.31.0 and in this version: a foot on the ground slides 0.02 m/s instead of 1.05 (median), jerky moments fell from about 970 to 510 for a team and minute.
- Goals in three-minute matches: 1.9 between two teams of the computer and 2.6 with a robot at the buttons, 32 matches each. In 0.31.0 it was 3.7 and 3.6 in 16 matches each. In a match with the robot 2.8 fouls, 5.8 balls won in tackles and 3.8 slides, of which 1.7 win the ball, 1.0 are jumped over and 0.5 are fouls.
- A robot pressed random buttons through about 600 minutes of matches in all three modes and looked for impossible places, speeds and poses and for play that stands still. None were found.
- A robot pressed about 3,900 buttons in two careers without errors.
- Two robots, practised and casual, played the drills. One against one brings 45 to 85 points as in 0.31.0.
- Careers from 0.31.0 were opened and played on, and one of this version with 0.31.0.
- One step of a match takes 2.2 to 2.5 ms on this machine instead of 1.8.
- Tackles, falls, saves, tricks, the walk-out, the trophy, the farewell, the shoot-out, all 31 hairstyles and the beards were rendered and inspected, close and as in a match.
- The new sounds were checked by their numbers.

Not tested: Windows itself, a physical controller and its vibration, sound by ear, and the speed on the target computer.

# Verification for 0.31.0

Same machine and method as 0.26.0. All 83 suites passed headlessly on the final code with isolated saves and no logged errors. New suites: `farewell` with opponents, guests and both elevens in three worlds without anybody twice, the three gifts, comeback, saving, resting numbers, the manager afterwards and all speeches, and `farewell_match` with the page, a match against every opponent, cards, the board in minute 85, the result, the newspaper and every scene from start to end.

Checks beyond the suites:

- A robot pressed about 2,850 buttons in two careers whose last season had just ended, and went through the farewell again and again, without errors.
- Careers from 0.30.0 and 0.28.0 were opened and played on, and one of this version with 0.29.0.
- The page, all scenes, the match, the result and the last page were rendered and inspected at 1920 x 1080 in software OpenGL.
- The sponsor atlases differ from the lossless ones by less than one step of brightness on average and by 16 of 255 at most.

Not tested: Windows itself, a physical controller, and sound by ear.

# Verification for 0.30.0

Same machine and method as 0.26.0. All 81 suites passed headlessly on the final code with isolated saves and no logged errors. New suite `drills`: medals and records, the list of the squad, people and bibs in three leagues without anybody twice on the pitch, eight new drills played from the countdown to the end, what single events are worth, sessions of a week with three tries and their effect, saving, and the way through all pages with and without a career.

Checks beyond the suites:

- Two robots with real input played the new drills three or four times each. With attributes of 75 the practised one reached 66 to 123 points in finishing, 77 to 87 in the lit man, 16 lamps, 22 runs in the beep and 48 to 80 against attackers. The casual one, slower to react and always sprinting, reached 36 to 60 in the lit man and 12 runs. In the slalom sprinting knocked over cones and was slower than a steady run. Attributes matter: the practised robot averaged 68 points in finishing with 60 and 116 with 90.
- A robot pressed about 10,225 buttons in five careers and from the main menu, the last 5,125 of them on the final code, and went in and out of drills all the time, without errors.
- Careers from 0.29.0, 0.28.0 and 0.20.0 were opened and played on, and careers of this version with 0.29.0 and 0.28.0.
- Overview, introductions, all displays, results and the week were rendered and inspected at 1920 x 1080 in software OpenGL.

Not tested: Windows itself, a physical controller, and whether the limits for medals suit people.

# Verification for 0.29.0

Same machine and method as 0.26.0. All 80 suites passed headlessly on the final code with isolated saves and no logged errors. New suite `week`: 34 weeks of a calendar with short weeks and European nights, identical results without a plan, all presets, all 23 activities with their fitness, four sessions for one point, help for one match only, limits of a week, injuries of tired players, language and licence, academy, injured players, free agents, managers, and every button of the page.

In `play_styles` the sample of 48 goalkeeper passes now comes from four matches instead of one. A single match with a red card had failed it once. The rate itself is about two in a hundred.

Checks beyond the suites:

- Two seasons with each preset against none. Hard work brings about nine points more in two attributes and costs goals and two rounds with an injury, the others stay fresh.
- A robot pressed about 1,200 buttons on the page of the week in 278 rounds of three careers and about 5,900 in four other careers, without errors.
- Careers from 0.28.0 and 0.20.0 were opened and played on, and one of this version with 0.28.0.
- The pages were rendered and inspected at 1920 x 1080 in software OpenGL.

Not tested: Windows itself, a physical controller, and how tired legs feel in somebody's hands.

# Verification for 0.28.0

Same machine and method as 0.26.0. All 79 suites passed headlessly on the final code with isolated saves and no logged errors. New suite `story`: levels, points and limits of abilities, their effect on passes, shots, speed and tackles for the player and nobody else, friend, mentor, student and rival with people who leave, all 66 moments with every answer, no quotation marks for real people, scenes of the academy, ambitions, the dream club, value, hall of fame, the last season, the training routine, and every button on every page.

Checks beyond the suites:

- Goals per hundred shots from 8, 14, 18, 24 and 28 metres: 78, 59, 50, 22 and 11 without abilities, 81, 68, 50, 31 and 17 with the ones for shooting in gold.
- Four careers in England, Spain, the Netherlands and Brazil over two to three seasons: about twelve moments a season, none of them twice, eight to ten ability points in the first year.
- A robot pressed about 6,400 buttons in four careers, one of them in the academy, without errors.
- Careers from 0.27.0, 0.24.1 and 0.20.0 were opened and played on, and one of this version with 0.27.0.
- The story takes 0.3 ms a round, the hall of fame 20 ms when it is opened.
- All pages were rendered and inspected at 1920 x 1080 in software OpenGL.

Not tested: Windows itself, a physical controller, and how the abilities feel in somebody's hands.

# Verification for 0.27.0

Same machine and method as 0.26.0. All 78 suites passed headlessly on the final code with isolated saves and no logged errors. New suite `office`: aims and judgement of the board, press, training with its limits, injuries, staff and wages, scouts, refused and accepted offers, bids for listed players, the academy, warning, sack, rounds without a club, a new job abroad and in the same league with saves in between, trophies of earlier clubs, invented leagues, careers from before this version, and every button on every page.

Checks beyond the suites:

- About 100 seasons with a manager who only simulates: about one in ten ends with the sack.
- Four careers with random transfers, staff, jobs and promotions over up to 14 seasons. Every squad kept 18 different players, and every save opened.
- A robot pressed about 5,000 buttons in four careers without errors, one of them a player who retired and became manager.
- Careers from 0.26.0 and 0.24.1 were opened and played on, and one of this version with 0.26.0. A round takes as long as before (406 against 393 ms on average in the first season, 479 against 518 in the third).
- All pages were rendered and inspected at 1920 x 1080 in software OpenGL.

Not tested: Windows itself, a physical controller and the speed on the target computer.

# Verification for 0.26.0

Same machine and method as before: a cloud computer with 4 cores and no graphics card, Mesa software OpenGL, Godot 4.7.2. All 77 suites passed headlessly on the final code with isolated saves and no logged errors. New suites:

- `prizes`: 142 awards with rule, trophy, texts and real winners in order, the lists of 24 leagues, every rule with players made for it (equal numbers, newcomers, age, nation, continent, once in a career, the share of matches for the Zamora Trophy), a season with all evenings, secrets before the envelopes are open, prizes without an evening, managers, the gala of an older career and a reload.
- `evenings`: all four evenings step by step in the running game. The finalists sit in the front row, one person goes up, the prize changes hands, speech, photo wall with its picture in the album and in the news, skipping, evenings without the player, and the pages for awards.
- `suits`: every cut, cloth and neck on tall and small people, colours that are not used where they do not belong, the tailor with keyboard steps, saved suits, invalid saves, and two managers on the touchline who react to the match and stay off the pitch.

Checks beyond the suites:

- A robot pressed about 16,000 buttons in twelve careers as player, academy player and manager in nine leagues, eight of them with a player who is invited to the evenings. It found that the friendlies of a past season could not be opened, a fault since 0.24.0, which is fixed and tested now. The last four careers ran on the final code without errors.
- Every competition of every season was opened with every view, in 736 combinations each for three careers.
- Careers saved with 0.25.0 in the weeks before, during and after its gala, with 0.24.1 in Germany and with 0.20.0 were opened and played on. A career of this version was opened with 0.25.0.
- Three careers of four seasons ran with checks after each season. With the same seed all results are the same as in 0.25.0. The save grows by about 45 KB more per season before compression, a round takes as long as before.
- Evenings, photo wall, awards pages, cabinet, tailor, news in suits and managers were rendered and inspected in software OpenGL at 1920 x 1080. The two managers cost 0.05 ms of script time per frame here. This says nothing about a GTX 1650.

Not tested: Windows itself, a physical controller, the voices by ear, and the speed on the target computer.

# Verification for 0.25.0

All 74 suites passed headlessly on the final code. New suite `awards`: the value of seasons, months, the race over all leagues, nominations, every step of the gala with the speech, prizes in the cabinet, a skipped gala, managers, the goal of the year with its photograph, records that come close and fall once, and a reload. The gala was rendered and inspected in software OpenGL at 1920 x 1080.

# Verification for 0.24.1

All 73 suites passed headlessly on the final code. New suite `longrun`: fifteen summers in three leagues with squads that stay complete and leagues that keep their level, growth with 0, 1 and 3 goals a match, trimmed scores and cups, cards, tired legs and interviews with the national team, short names, no youth mail for grown-up players, and the way back with the mouse.

Checks beyond the suites:

- A robot pressed about 40,000 buttons in about thirty careers as player, academy player and manager in 12 leagues, the last nine close to the final code. No script errors. It also reported every text that was cut off on screen.
- Eleven careers were simulated for six to ten seasons, two of them on the final code, with checks of squads, attributes, tables, cups and money after each season.
- 51 complete matches with random input and checks in every frame: ball and players stay where they can be, nothing stands still, scores, scorers and statistics agree.

# Verification for 0.24.0

All 72 suites passed headlessly on the final code. New suites:

- `nations`: nine years of the calendar for 123 countries. Nobody plays twice on a day, groups meet home and away, qualified teams and hosts are at the finals, no opponents from the same group in the first knockout round, points of the ranking change hands. Squads of 23 for every country, call-ups, first cap, captain, record, retirement, academy players, managers and older careers.
- `summer`: the page, an own match, the bench, penalties in a final, the trophy, the cabinet and the way into the new season.

The older suites for tournaments of eight teams still run, because careers finish seasons that had drawn them. Complete matches for the country were played to the last whistle from the start, from the bench and with extra time and penalties. Saves from 0.20 and 0.23 were opened with this version and one of this version with 0.23. An academy career saved in round 10 with 0.23 finished its season the old way and had qualifying and a summer in the next one. A round of the career took 335 ms on average against 324 ms in 0.23 on the test machine, a cloud computer with 4 cores.

# Verification for 0.23.1

All 70 suites passed headlessly on the final code. New suite `promotion`: a hat-trick against one goal, a poor match, the talk about minutes, youth cups on the way, the offer shown once, a goal in the trial with little trust, a good trial without a goal, and older careers that receive what their matches were worth exactly once. Eight simulated academy players in four positions got their offer after 6 to 7 rounds. Growth over two seasons is unchanged.

# Verification for 0.23.0

Same machine and method as 0.22.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 69 suites passed headlessly on the final code with isolated saves and no logged errors.

New suites
- `youthcups`: 123 countries with shirt, code and flag, 30 rounds of academy mail and front pages without the first team, the Under-21 League, managers, the fictional leagues, careers that are already under way, all pages, a youth international with penalties if needed, a youth final with its trophy.
- `youthworld`: three seasons in which all 23 competitions take place and have a winner, calendars, fields, squads within the age limit, qualification, caps, prizes, size of the save.

Other checks
- Growth over two seasons with three clubs each: at 16 from 60 to 76.5–80.2 after one season (0.22.0: 75.4–77.8), at 19 from 66 to 72.0–81.4 (71.1–80.8).
- Careers in England, Brazil, Morocco and Japan without errors.
- Careers opened both ways between this version and 0.22.0 in both modes, from 0.11.0 and 0.13.0 here, and from here in 0.20.0 and 0.16.1.
- Rendered at 1920 × 1080: hub, inbox, news and academy of a 17 year old, all youth pages, a U21 World Cup match and its result.

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.22.0

Same machine and method as 0.21.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 67 suites passed headlessly on the final code with isolated saves and no logged errors.

New suite `news` checks that 32 sentences of all versions are recognised with their facts, that articles have no gaps, that every scene of the script names an existing place, view and pose, one full season in both careers with at least 16 kinds of stories and no story twice, album files with their limit and foreign files left alone, pictures and comments of posts, all pages, and the way from a hat-trick over result, interview and newspaper to the album. `life` and `rivals` were extended.

Other checks
- 16 careers in eight leagues, 24 rounds each: 84 stories every time, none unrecognised, no gaps.
- Rendered: more than 50 staged scenes with two sets of players, four computer matches with their photographs, the lift of a cup, and all pages at 1920 × 1080.
- Careers opened both ways between this version and 0.21.0 in both modes, from 0.11.0 and 0.13.0 here, and from here in 0.20.0 and 0.16.1.

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600. What a photograph costs on that computer is estimated, not measured.

# Verification for 0.21.0

Same machine and method as 0.20.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 66 suites passed headlessly on the final code with isolated saves and no logged errors.

New suite `life` checks the relations and their limits, the personality, that unknown players get no offers, three deals at most, pay, bonus and end of a deal, all purchases, gaining and losing the armband, that all 50 questions are recorded, can happen and have consequences, that big moments always and ordinary matches sometimes bring a reporter, the setting, 90 varied matches of the feed without a gap or an early repetition, own posts, saving, careers of older versions, damaged data and academy players, that team mates pass more often to a player they like, and the way from a hat-trick through result and interview back to the hub. It found that a cup match simulated in the same round replaced the match that had just been played.

Other checks
- Three seasons with a scripted star at a top club: supporters 50 to 91, team mates 50 to 79, media 30 to 78, followers 0.3 to 128 million. An 18 year old at a promoted club: 49 to 80, 49 to 75, 30 to 69 and 14 thousand to 116 million, always simulated and with fast growth.
- Careers opened both ways between this version and 0.20.0 in Player and Manager Career, from 0.11.0 and 0.13.0 here, and from here in 0.13.0 and 0.16.1.
- 61 new recordings. All of them were understood by speech recognition. Nobody has listened to them on a PC yet.
- Rendered at 1920 × 1080: hub, all four pages of Life, interview before and after an answer, banner and armband in a match, settings.

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.20.0

Same machine and method as 0.19.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 65 suites passed headlessly on the final code with isolated saves and no logged errors. `cups`, `livecup` and `club_record` were rewritten for the new competitions. `commentary` looked for a line in lower case only.

New suite `tournaments` checks
- that the first season follows the real table of 2025–26, that no club plays in two continental competitions, that everybody has one match a matchday, half of them at home, never meets the same club twice and never one from its own country in the league phase,
- that every step finds its own round in seasons of 22, 34 and 38 rounds,
- a whole season: all 26 competitions end, no level tie without a winner, the first eight skip the play-offs, the last twelve are out, league places and the cup winners qualify for the next season, archives, saving and loading,
- that cups drawn by an older version are finished the old way,
- a semi-final over two legs on the pitch with extra time and penalties, a final on neutral ground, the ceremony from start to end and the cabinet.

Other checks
- Four careers of four to five seasons in England, Brazil, Austria and the fictional world. Every competition ended, saves loaded. The cups take 620 to 770 KB of a save after that.
- A league round takes 390 ms on this machine instead of 330, the longest 755 instead of 640. Saves of a first season grow from 8.9 to 9.1 MB.
- 60 Austrian cups with new squads: 52 went to the first division. With the old squads it was 16.
- Careers opened both ways between this version and 0.19.0 in Player and Manager Career, from 0.11.0 and 0.13.0 here, and from here in 0.13.0 and 0.16.1.
- Rendered at 1920 × 1080 or half of it: hub, tables, groups, matchdays, knockout pages, scorers, past seasons, calendar, cup record, preview, score display with both legs, result, all twelve trophies, the cabinet and the ceremony for three competitions.
- 37 new recordings. The recorder keeps the best of up to three takes by speech recognition. Nobody has listened to them on a PC yet.

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600. The confetti has not been measured on a graphics card.

# Verification for 0.19.0

Same machine and method as 0.18.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 64 suites passed headlessly on the final code with isolated saves and no logged errors. Earlier complete runs found four things: line-ups without ids stopped the choice of a taker, the wall reached 2.70 m, a set piece could be left over at the end of a half, and the commentators repeated a sentence within eight lines. `youth` and `commentary` were adapted because matches now have more stoppages.

New suite `set_pieces` checks which fouls lead to what, the choice of takers, wall and distance, the resting clock, aim, bend and power from the keyboard, that the taker's foot meets the ball, blocks, landing of the wall, that the line on the screen is the way the ball goes, runs and duels at 30 corners, 20 penalties, a red card for the last man, half-time in the middle of a set piece, duties in both careers, and the three drills to their results page.

What came of set pieces on the final settings, between two real first elevens, by script:

| | tries | goal | saved | wall | missed | cleared, claimed or lost |
|---|---|---|---|---|---|---|
| Free kick from 18 to 28 m, computer | 168 | 7% | 53% | 2% | 25% | 13% |
| Free kick, aimed anywhere the wall leaves open | 128 | 8% | 76% | 3% | 13% | |
| Free kick, aimed at the top corner over the wall | 638 | 29% | 11% | 43% | 17% | |
| Penalty, computer | 200 | 75% | 22% | | 4% | |
| Penalty, aimed by the script | 200 | 69% | 31% | | 0% | |
| Corner, computer | 200 | 11% | 12% | | 11% | 66% |
| Corner, by the script | 167 | 8% | 4% | | 7% | 81% |

About a tenth of the corners ending in goals is more than in real football. It includes second balls.

Matches between real squads at 3 and 6 minutes, 37 on the final settings: 3.6 and 4.1 goals in two runs, 2 corners, 0.5 free kicks in range, 1.3 further out, 4 penalties in all, 1.1 yellow cards and 0.05 red cards, both teams together. Earlier runs with 92 matches had 3.1 to 4.3 goals. Before, the same script counted no corner in 19 matches and one free kick in six.

Recordings: 38 new clips. Speech recognition understood all of them to at least 80%. Nobody has listened to them on a PC yet.

Careers were opened both ways between this version and 0.18.0, in Player and Manager Career, from 0.11.0 and 0.13.0 here, and from here in 0.13.0 and 0.16.1. Saves with set-piece duties, takers and counted free kicks open in 0.13.0 and 0.18.0 and keep those entries.

Checked in rendered pictures at 1920 × 1080: aim, wall, run-up, jump and view for free kicks on both sides, corners taken, awaited and defended, a penalty, the training ground menu and the pages for takers in both careers.

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.18.0

Same machine and method as 0.17.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 63 suites passed headlessly with isolated saves and no logged errors. `commentary`, `replays`, `rivals`, `picker`, `settings6` and `shootout` were run again after the last recordings.

`commentary` now also checks that all 156 conversations have two speakers and complete recordings, that no story is told twice before the others, that turns are spoken in order, that a goal breaks a story off, that shouts from the second seat overlap, that a punchline gets a laugh, all ten outcomes of the predictions, the Banter setting, and that stories told are remembered between matches. Scripted 3 minute matches have about 110 lines and speech in two thirds of the time.

Recordings
- Speech recognition (Whisper base) understood every one of the 777 spoken sentences to at least 80%, nearly all of them word for word. Of the 116 shouts 113 passed as well, single cries such as "GOAL!" are written differently by the recogniser.
- Names were compared sound by sound with their pronunciation in the language of the player. Takes that were off were repeated up to five times with other spellings. About 3% stayed doubtful, mostly very short ones.
- Voice pitch in the middle: 100 Hz for Rupert at rest and 200 to 290 Hz when he shouts at a goal. In 0.17.0 it was 129 and 198.
- A sound classifier was used to pick laughs. The first attempts were only breaths and were thrown away.
- 970 of 1,056 first-team players in five leagues are known by name.
- Nobody has listened to it on a PC yet.
- In a recorded match with the crowd playing, speech recognition followed the stories as well as the calls. Relaxed talk had been too quiet at first and was raised.

The voice bank has 15.1 MB instead of 17.8. Careers are not touched by this version.

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.17.0

Same machine and method as 0.16.1: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 63 suites passed headlessly with isolated saves and no logged errors. Five of them failed in the first complete run and passed after fixes: four found that matches without line-ups broke the commentary, and `picker` had to learn that very long lists are cut until you search.

New suites
- `commentary` checks every one of the 4,745 clips against its stream, the rule that cuts surnames, first elevens of five leagues (973 of 1,056 known by name), all lines for both sides, a whole match with 84 lines, that a goal interrupts, that sentences do not repeat within eight lines, muting and pausing.
- `rivals` checks 111 fixtures against the club database and the script, the manager's message, the walk-out from tunnel to line-up and skipping it, kick-off places afterwards, a derby win with trust, news, milestone and player of the match, saving, and a full season of head to head records.

Voices and sound
- Speech recognition (Whisper base) understood 121 of 123 recorded lines word for word. The two others were a number written in digits and a long drawn out "Goal!".
- In a recorded minute of a match it also recognised most player names over the crowd. Commentary sits about 10 dB above the stands, and a goal is about 6 dB louder than normal play. Nobody has listened to the mix on a PC yet.
- Loudness of 400 random clips: within 1 dB of each other on average.
- Opening a voice stream takes 0.2 ms, at most 0.5 ms, on this machine. Frame times and draw calls are the same as in 0.16.1. Video memory grows by 11 MB because a sky is now unpacked in memory.

Careers opened both ways between this version, 0.16.1, 0.13.0 and 0.11.0 in Player and Manager Career. `tests/package.sh` built the Windows package, started it with 22 players and opened the voice bank inside it. The ZIP has 103.2 MB. GitHub refuses files above 104.8 MB, so the script stops before that.

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.16.1

Same machine and method as 0.16.0. All 61 suites passed headlessly with isolated saves and no logged errors. New suite `scoring` shoots at a goalkeeper from 8, 14 and 24 metres, takes penalties and checks that match length and the Goals setting have the right effect.

Goals a match with a scripted player who dribbles, sprints, calls for the ball and shoots at the far corner from up to 18 metres:

| Match length | 0.16.0 | 0.16.1 |
|---|---|---|
| 3 minutes | 8.9 (7 matches, up to 7-5) | 3.3 (14 matches, at most 5) |
| 6 minutes | 17.8 (4 matches, up to 11-8) | 4.6 (5 matches, at most 6) |
| 9 and 12 minutes | not measured | 3.3 (4 matches, before the last small change) |

- The scripted player scores 1.4 goals a match instead of 5.6 at 3 minutes, and 2 instead of 11.5 at 6 minutes.
- Goals per hundred free shots by the player from 8, 14 and 24 m: 74, 61 and 21. By the computer: 53, 29 and 5. Penalties: 75.
- Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.16.0

Same machine and method as 0.15.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 60 suites passed headlessly with isolated saves and no logged errors. New suite `picker` clicks with a real mouse event on both arrows and the middle of a row, opens the pop-up of every creator row with more than three choices, searches countries and picks clubs. `pad` steers a pop-up with a controller. `motion` checks all 39 clips.

- Animating 22 players takes 0.6 to 1.25 ms a frame on this machine, against 0.5 to 0.65 in 0.15.0.
- Eight computer matches: 3.9 goals and 10.8 shots a match, against 4.0 and 12.0 over twelve matches of 0.15.0.
- Twelve people at the same moment of their stride at 1.5, 3.2, 5.5 and 8.2 m/s, every new action, the grin on two faces and all kinds of pop-ups were looked at in pictures.
- Careers opened both ways between this version, 0.13.0 and 0.11.0. `tests/package.sh` built and checked the Windows package. Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.15.0

Same machine and method as 0.14.0: 4 cores without a graphics card, Mesa software OpenGL, Godot 4.7.2. All 59 suites passed headlessly with isolated saves and no logged errors. New suite `motion` checks every clip and its mirror image, that feet travel at the speed of the body, a dive that starts before the ball arrives, a caught ball in the hands until it is released, the spin move, the run after a goal and that the new action exists for keyboard and controller.

- Sole of the planted foot against ground speed: within 5% on average from 2 to 9 m/s, 17% too slow at a walk of 1.2 m/s.
- Animating 22 players takes 0.51 to 0.65 ms a frame on this machine, against 0.44 to 0.46 before.
- A broadcast frame at 1080p on High takes 574 ms in the software renderer, against 566 before. Textures take about 11 MB more.
- Six computer matches: 4.0 goals and 12.0 shots a match, against 4.2 and 12.0 in 0.13.0 with the same seeds. Interceptions fell from 3.7 to 1.7.
- Pictures of every action, all five skies, two club grounds and the practice ground were looked at in 1080p.
- Careers opened both ways between this version, 0.13.0 and 0.11.0. `tests/package.sh` built and checked the Windows package. Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.14.0

Same machine and method as 0.13.0. All 58 suites passed headlessly with isolated saves and no logged errors. `squads` checks that each of 6,575 real players appears once, opens careers with 23 of them and plays. `ratings` also checks that nobody is listed twice at a club. Careers opened both ways between this version, 0.13.0 and 0.11.0. A 38-round season with 24 leagues takes 10.3 seconds. `tests/package.sh` built and checked the Windows package. Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.13.0

Same machine and method as 0.12.0. All 58 suites passed headlessly with isolated saves and no logged errors. New suite `ratings` checks that every real player has a valid rating, that published numbers arrive unchanged, attributes, league levels and national sides. `creator` rolls 60 players for each age from 16 to 36.

- FC 26 moved on by a year against FC 27: average distance 1.51 over 4,789 men. Market estimate: 2.39 over 5,544. eFootball converted: about 2.1 over the men in both games.
- Twelve computer matches with real squads: 3.3 goals and 10.3 shots a match, against 3.5 and 11.5 with the old attributes.
- Careers opened both ways between this version and 0.8.4, 0.10.0 and 0.11.0.
- `tests/package.sh` built and checked the Windows package. Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.12.1

Same machine and method as 0.12.0. All 57 suites passed headlessly with isolated saves and no logged errors. New suite `growth` covers goals, minutes, academy, cup matches, the moving limit, the option and the result page.

Overall of a 60-rated academy striker without training, after 10 and after 37 rounds:

| Goals a match | 0.12.0 | 0.12.1 |
|---|---|---|
| 0 | 61.2, 64.4 | 61.6, 65.8 |
| 1 | 62.4, 68.9 | 64.5, 76.0 |
| 3 | 64.8, 77.1 | 70.4, 88.7 |

Careers opened both ways between this version and 0.11.0. `tests/package.sh` built and checked the Windows package. Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.12.0

Godot 4.7.2 on Linux, four CPU cores, 15 GB RAM. Menus were inspected on Mesa llvmpipe, a software renderer, at 1920 × 1080. All 56 suites passed headlessly with isolated saves and no logged errors, as did the world and registration data checks.

- New suites: `contracts` covers talks, refusals, a free transfer agreed in advance, expiry, offers outside the windows, a trial match, signing at home and abroad, scholars, managers and a save in every state. `medical` covers cover from the bench, bookings, bans, statistics, treatments, 66 simulated rounds with eleven fit players in every squad, limping after a foul and the option.
- Changed suites: `career_test` counts the matches he was available for. `international` and `pathway` switch injuries off, because they need him fit in a fixed round. `selection6` accepts a cleared ban.
- Simulated leagues average 0.5 absences per squad, 0.12 to 0.14 new injuries and 0.11 to 0.2 bans per squad and round, never more than four absences at once.
- A 38-round season with 24 leagues takes 10.5 seconds on this machine against 10.2 in 0.11.0.
- Saves: careers from 0.6.9, 0.7.0, 0.8.4, 0.9.0, 0.10.0 and 0.11.0 opened, advanced a round and opened the main pages. Careers made here, also without a club or with injured players, opened in 0.8.4, 0.9.0, 0.10.0 and 0.11.0. Those versions treat a free agent as a member of his last club and ignore injuries.
- `tests/package.sh` built the Windows x64 executable, verified the ZIP and ran a 22-player match from the extracted pack in Linux Godot.
- Match rendering did not change, so the frame rates measured for 0.11.0 were not repeated.

Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.11.0

Godot 4.7.2 on Linux, four CPU cores, 15 GB RAM. Rendering used Mesa llvmpipe, a software renderer, at 1920 × 1080. All 54 suites passed headlessly with isolated saves and no logged errors, as did the world and registration data checks.

- New suites: `season_kits` checks contrast, one idea per shirt, sponsor contracts and exclusivity for all 442 clubs over eight seasons, plus the launch screen. `play_styles` checks club reputations, the defensive line, counter-pressing, goalkeeper passes, the shout to shoot and the Tactics page. `replays` checks that a replay leaves the match untouched, the net, near misses, skipping and the setting.
- Changed suites: `roles_test`, `gameplay6`, `match_test` and `flow` follow the corrected positions, the Tactics page and automatic replays.
- Goalkeepers, 240 catches in running matches: passes straight to an opponent fell from 7 to 0, possession lost within five seconds of the release from 23 to 19. They now hold the ball for 1.7 seconds on average instead of 0.4.
- Play styles, five two-minute matches each against a balanced side: Tiki-taka 54% possession and 36 passes, Route one 40% and 24, Gegenpressing keeps its back line 14 metres and Park the bus 28 metres inside its own half, matches against Park the bus had 1.4 goals. The sample is too small to rank the styles by results.
- Player Career matches with a scripted player: pass completion stayed at 83%, answered calls were 74% against 58% before in six matches each.
- Saves: careers from 0.6.9, 0.7.0, 0.8.4, 0.9.0 and 0.10.0 opened, advanced a round, opened the main pages and started a match. Careers made here opened in 0.8.4, 0.9.0 and 0.10.0 and did the same.
- `tests/package.sh` built the Windows x64 executable, verified the ZIP and ran a 22-player match from the extracted pack in Linux Godot.

Rendering cost at the Bernabéu at night on the software renderer, 10 frames per preset. These numbers compare the two versions only and do not predict performance on a graphics card.

| Preset | 0.10.0 | 0.11.0 | Draw calls | Triangles | Video memory |
|---|---:|---:|---:|---:|---:|
| Low | 7.09 FPS | 6.95 FPS | 213 → 217 | 0.26M → 0.26M | 161 → 166 MB |
| Medium | 2.02 FPS | 1.83 FPS | 272 → 280 | 0.53M → 0.55M | 195 → 200 MB |
| High | 1.76 FPS | 1.67 FPS | 274 → 290 | 0.55M → 0.60M | 227 → 232 MB |

Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.10.0

Godot 4.7.2 on Linux, four CPU cores, 15 GB RAM. Rendering used Mesa llvmpipe, a software renderer, at 1920 × 1080. All 51 suites passed headlessly with isolated saves and no logged errors, as did four world data checks and two registration checks.

- A new career with 5,331 real players starts in 0.2 seconds, saves in 0.05 and loads in 0.2 on this machine. The save grows by about a tenth.
- New suites: `control` covers first touch, tackles, calls and led passes. `creator` steps through every option and slider, types shirt numbers, saves, reloads and repairs damaged values. `squads` checks that each real player appears once, that described looks use existing styles, national sides, search and 19 takeovers from different clubs.
- Changed suites: `registered` and `identities` follow the new squad lists. `graduates` no longer expects real players over 34 to be there two seasons later, because players retire after 36.
- Ball behaviour, three two-minute matches a run with a randomly running player: losses by the dribbler's own touch fell from 17–26 a match to 0.7–3.7, pass completion rose from 51–62% to 77–90%, answered calls rose from 18–32% to 39–77%. Goals stayed at 0.7–3.0 a match.
- Saves: careers from 0.6.9, 0.7.0, 0.8.4 and 0.9.0 opened, advanced a round, opened the main pages and started a match. Careers made here opened in 0.8.4 and 0.9.0 and did the same.
- `tests/package.sh` built the Windows x64 executable, verified the ZIP and ran a 22-player match from the extracted pack in Linux Godot.

Rendering cost at the Bernabéu at night on the software renderer, 10 frames per preset. These numbers compare the two versions only and do not predict performance on a graphics card.

| Preset | 0.9.0 | 0.10.0 | Draw calls | Triangles | Video memory |
|---|---:|---:|---:|---:|---:|
| Low | 7.48 FPS | 7.70 FPS | 211 → 213 | 0.21M → 0.26M | 155 → 161 MB |
| Medium | 2.09 FPS | 1.88 FPS | 271 → 272 | 0.42M → 0.53M | 189 → 195 MB |
| High | 1.95 FPS | 1.85 FPS | 273 → 274 | 0.44M → 0.55M | 221 → 227 MB |

Not tested: native Windows, a physical controller, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.9.0

Godot 4.7.2 on Linux, four CPU cores, 15 GB RAM. Rendering used Mesa 25.2.8 llvmpipe, a software renderer, at 1920 × 1080. All 48 suites passed headlessly with isolated saves and no logged errors, as did four world data checks and two registration checks.

- Changed tests: `club_kits`, `presentation` and `national` looked for badge and number nodes on the old player model. They now read the badge, flag, shorts cut and lettering from the kit material that is drawn. `national` also failed on 0.8.4 itself, because caps, international goals and the journal are stored on the player since 0.8.0. It now checks that exactly those three fields change.
- Saves: a fictional and a real career from 0.6.9, a career with every new look from 0.7.0, and player, academy and manager careers from 0.8.4 opened, advanced a round, opened the main pages and started a match. A career made here opened in 0.8.4 and did the same.
- `tests/screens.gd` now covers the academy, agent, loans, inbox, free agents, kit choice, club grounds and league score displays. About 80 views were inspected.
- `tests/package.sh` built the Windows x64 executable with the official 4.7.2 template, verified the ZIP and ran a 22-player match from the extracted pack in Linux Godot.

Rendering cost at the Bernabéu at night on the software renderer, 10 frames per preset. These numbers compare the two versions only and do not predict performance on a graphics card.

| Preset | 0.8.4 | 0.9.0 | Draw calls | Triangles | Video memory |
|---|---:|---:|---:|---:|---:|
| Low | 11.28 FPS | 6.79 FPS | 196 → 211 | 0.28M → 0.21M | 109 → 155 MB |
| Medium | 3.42 FPS | 1.80 FPS | 227 → 271 | 0.59M → 0.42M | 141 → 189 MB |
| High | 2.95 FPS | 1.61 FPS | 237 → 273 | 0.84M → 0.44M | 173 → 221 MB |

Not tested: native Windows, a physical controller, sound by ear, a GTX 1650 or Ryzen 5 2600.

# Verification for 0.8.4 private

Godot 4.7.2 on Linux passed challenge, selection6, flow, career_test and coach. The ten-season run covered 1,320 matches. Linux Godot loaded the Windows pack for the 22-player smoke and challenge tests. Inspected two 1080p Mesa llvmpipe captures. The report uses scripted player statistics. Native Windows untested.

# Verification for 0.8.3 private

Linux Godot 4.7.2 passed buyout, navigation, terms, pathway, inbox and career_test. Tested purchase, decline, expiry, low ratings, budget rejection, both identities and reload. Ten seasons covered 1,320 matches. The Windows pack passed a 22-player smoke check and buyout suite in Linux Godot. Inspected the 1080p Mesa llvmpipe offer capture. Native Windows remains unverified.

# Verification for 0.8.2 private

Godot 4.7.2 on Linux passed inbox, navigation, terms, pathway, coach and career_test. Ten seasons covered 1,320 matches. Directional checks reached all eleven contract controls and both inbox pages. The Windows pack passed the 22-player smoke and inbox tests in Linux Godot. Reviewed three 1080p captures with Mesa llvmpipe. Native Windows and physical controller untested.

# Verification for 0.8.1 private

Godot 4.7.2 on Linux passed terms, navigation, flow, pathway and career_test. The ten-season run simulated 1,320 matches. The Windows pack passed the 22-player smoke check and terms suite in Linux Godot. Both 1080p screenshots were inspected using Mesa llvmpipe. Native Windows and physical controller testing remain outstanding.

# Verification for 0.8.0 private

Linux Godot 4.7.2 passed pathway, pathway_awards, navigation, international, travel6, selection6, coach, academy, career_test and retirement during development. The Windows pack passed the 22-player smoke test and full loan season under Linux Godot. Reviewed five 1080p Mesa llvmpipe captures. Native Windows and physical controller untested.

# Verification for 0.7.11 private

Linux Godot 4.7.2 passed coach, selection6, academy, travel6 and navigation. The Dortmund transfer cleared an active target. The Windows pack passed the 22-player smoke test and coach suite under Linux Godot. Reviewed the 1080p llvmpipe capture. Native Windows untested.

# Verification for 0.7.10 private

Godot 4.7.2 on Linux passed agents, navigation and pad. All four market views passed directional reachability. The exported pack passed the 22-player smoke test and agents suite under Linux Godot. Inspected the 1080p Mesa llvmpipe capture. Native Windows and physical controllers untested.

# Verification for 0.7.9 private

Linux Godot 4.7.2 passed agents, graduates and career_test with isolated saves. The ten-season run simulated 1,320 matches. The exported Windows pack passed the 22-player smoke test and free-agent suite under Linux Godot. Reviewed the 1080p market capture from Mesa llvmpipe. Native Windows remains untested.

# Verification for 0.7.8 private

Linux Godot 4.7.2 passed seven targeted suites during development (graduates, academy, prospects, grounds, career_test, world6 and retirement). The exported Windows pack loaded under Linux Godot and passed the 22-player smoke test and graduates test. The Belgian scenario uses scripted opening scores and simulated league rounds. It verified 16 first-class graduates, 16 league debuts by round six, two intakes, preserved registered IDs and reload. Captured 1080p with Mesa llvmpipe. Native Windows and target hardware remain unverified.

# Verification for 0.7.7 private

23 targeted suites passed across development runs using Godot 4.7.2 on Linux. The suites were academy, cameras_test, career_test, country_transfer, flow, gameplay6, grounds, inputs, international, livecup, match_test, navigation, pad, presentation, prospects, retirement, selection6, settings6, shootout, slots6, wardrobe, world6, youth.

The final Windows export passed the embedded 22-player smoke test and the prospects, grounds and academy suites via Linux Godot. All 442 imported club keys resolved. Four senior grounds and the academy campus were rendered. The trial test plays 150 physics ticks and injects five completions before full time. Promotion, the academy transfer, growth, season rollover, cup results, penalty kicks and Golden Boot checks use scripted outcomes. An initial Golden Boot test incorrectly assumed 11 league goals would win. The saved winner had 16 and the user had 12 including the cup. The revised test drives a high-scoring season and checks the saved winner and goal total after transfer and reload. Captures are 1920×1080 with Mesa llvmpipe. No native Windows, target GPU or physical gamepad verification.

# Verification for 0.7.6 private

Fourteen targeted suites passed on Linux Godot 4.7.2 during development. Academy, grounds, youth, livecup, shootout, pad, settings6, wardrobe, club_kits, presentation, kits, international, selection6 and world6. Grounds checks every active imported profile, four senior previews, an away fixture, a double round robin, migration, missing qualification, simulation and a played cup path with injected results and scripted penalties. Windows export tested via Linux Godot loading the embedded pack. Renderer is Mesa llvmpipe. Native Windows, physical controllers and target frame rates remain unverified.

# Verification for 0.7.5 private

Godot 4.7.2 on Linux passed academy, selection6, youth, international, national, pad, livecup, presentation and world6 during development. Academy runs 180 physics ticks then injects a 2–1 result to verify separate totals, duplicate protection, reload, promotion and senior selection. Two additional simulated seasons cover a title and graduation at 18. Linux Godot loaded the exported Windows pack and passed the 22-player smoke test and academy suite. Inspected six 1080p llvmpipe captures. Native Windows and physical gamepad unverified.

# Verification for 0.7.4 private

Eight targeted suites passed across development runs on Linux Godot 4.7.2. Youth, international, national, livecup, shootout, wardrobe, country transfer and presentation. The academy test starts in Belgium, checks fitness exclusion and 22 youth players, runs 200 ticks, sets a 2–2 draw and tests trust, reload, duplicate protection and a skipped fixture. The extracted pack passed the 22-player smoke test and academy test under Linux Godot. Inspected 1080p Mesa llvmpipe captures. Native Windows and physical controllers remain untested.

# Verification for 0.7.3 private

Eight targeted suites passed across runs on Linux Godot 4.7.2. National, livecup, presentation, wardrobe, club kits, pad, shootout and country transfer. National tests check three shirt colours and flag availability for 40 teams. The AFCON case opens the bracket, previews and applies kits, checks player identity and flags, advances 150 ticks, forces a result and verifies reload. Extracted Windows pack passed the 22-player smoke test and AFCON test on Linux Godot. Inspected 1080p Mesa llvmpipe renders. Native Windows and physical gamepad testing remain open.

# Verification for 0.7.2 private

Seven targeted suites passed on Linux Godot 4.7.2. Wardrobe, kits, pad, club kits, presentation, livecup and national. Tested three shirt colours per club, synthetic controller access, clash prevention, keeper previews, applying and discarding selections, fixture reset and career lineup preservation. Captured 1080p images using Mesa llvmpipe. Extracted Windows pack passed wardrobe and 22-player smoke checks under Linux Godot. Native Windows and physical controller tests remain open.

# Verification for 0.7.1 private

Twelve targeted suites passed across development runs in Linux Godot 4.7.2. Athlete, kits, club kits, pad, navigation, practice, shootout, live cup, national, registered, flow and presentation were checked. Presentation checks all 24 palette keys, ten shirt patterns and five shorts cuts, then exercises four league layouts and their manager dashboards. A scripted score verifies label updates. The extracted Windows pack loaded 22 players in Linux Godot. Native Windows, hardware controllers and 1080p60 on the target GPU remain untested.

# Verification for 0.7.0 private

All 33 suites passed across runs on Linux Godot 4.7.2. Updated the initial slot and season-length expectations for a real league. Controlled selection form and fitness in the international test with the larger player pool. Checked 24 divisions, 442 clubs, 7,956 players, 31 brackets, controller navigation, 14-league migration, a Japan career reload and 22 shirt badges. Inspected 1080p selection screens on Mesa llvmpipe. Windows pack smoke tests use Linux Godot. Native Windows and hardware controller checks remain open.

# Verification for 0.6.9

All 32 suites passed on Linux Godot 4.7.2. The expanded club record case restores a simulated older opening-round save, compares German results after two reloads, checks eligibility and varied wages, signs with Köln and verifies pay, bonus and five club cup records. The extracted Windows pack passed that case and a 22-player smoke check in Linux Godot. Inspected 1080p scouting and contract views with Mesa llvmpipe. Native Windows, physical controllers and target GPU performance remain unverified.

# Verification for 0.6.8

All 32 suites passed across runs on Linux Godot 4.7.2. The first 29 passed in tests/run.sh. The initial club record test assumed Germany was ready for a transfer immediately after Belgian rollover. The corrected test advances one round to synchronize calendars. It passed separately, as did shootout and flow. Five records survived a move to 1. FC Köln and reload. Club scores use scripted results, including a penalty final. Verified the 22-player smoke test and club history against the extracted Windows pack with Linux Godot. Inspected both new 1080p screens on Mesa llvmpipe. Native Windows and physical controllers remain untested.

# Verification for 0.6.7

Godot 4.7.2 on Linux rendered the shootout test at 1920×1080 with Mesa llvmpipe. The test jumps to period boundaries, confirms via synthetic A, rejects a second kick, checks the ball before and after contact, finishes the shootout and reloads the bracket. The extracted Windows x64 pack passed that test headlessly in Linux Godot and loaded a 22-player match. ZIP integrity and extracted executable comparison passed. Native Windows, real controllers and target GPU performance remain unverified. Penalties.mp4 samples two scripted attempts at 20 fps from a 60 Hz simulation, without sound.

# Verification for 0.6.6

Five targeted suites passed on Godot 4.7.2 Linux. Match, livecup, national and cups ran headlessly. Shootout passed at 1080p and headlessly from the extracted Windows pack. It jumps the clock to period boundaries, tests regulation and extra-time wins, league draws, early clinches, sudden death, synthetic controller confirmation, saved winner and exclusion of kicks from international goals. The ZIP and 22-player smoke check passed. Native Windows and physical controller testing remain outstanding. The shootout clip samples one frame per scripted decision.

# Verification for 0.6.5

Seven targeted suites passed on Linux Godot 4.7.2 (national, country_transfer, international, kits, livecup, registered, travel6). The rendered DR Congo test checked 22 national players, ran 150 ticks, injected a 3–1 result and verified two goals, an assist, unchanged club squad and one cap after reload. The imported-player test moved from Madrid to Köln, retained identity, and checked European Championship and World Cup selection. Both new tests passed using the extracted Windows pack, alongside ZIP checks and a 22-player smoke test. No native Windows test. Three new 1080p images and one five-second scripted gameplay capture accompany older media.

# Verification for 0.6.4

Linux Godot 4.7.2. The development run passed 27 headless suites, including 1,320 simulated matches across ten seasons. The extra identities suite passed separately. The final extracted Windows pack passed registered, identities and livecup, a 22-player startup and migration of a 0.6.3 player career from round two through round three. All 33 outfield starts preserved the expected identity through fresh reload and had distinct starter shirt numbers. A rendered Real Madrid career exercised lineup selection, player history and the six-minute setting. No native Windows, physical controller or GTX 1650 test.

Four world data checks and two registration checks passed. Rebuilding the overlay from the cached entity JSON produced identical bytes. Captured 12 new 1920×1080 images and two scripted 1280×720 recordings at 20 fps (12 seconds and 8.7 seconds). The gallery retains previous releases’ captures.

# Verification for 0.6.3

The Linux Godot regression run passed 25 suites. The added livecup test passed separately. The extracted Windows pack passed the 22-player smoke test, international, cups and livecup. Domestic and Champions League tests ran 120 ticks each, forced a 3–1 finish and verified that no league fixture or duplicate tie was recorded. The competition test reloaded 21 brackets and verified five continental champions qualified the following season. International tests covered DR Congo senior and U18 selection and score bounds. The gallery adds 13 current 1080p captures. Native Windows play remains untested.

# Verification for 0.6.2

On Linux Godot 4.7.2, world6, travel6 and slots6 passed. The cups test advanced Anderlecht through 17 simulated brackets, reloading after each round. An initial crest node leak was fixed and the corrected test passed at 1080p and headless in the extracted pack. A player save created in 0.6.1 migrated from nine to fourteen leagues and advanced and reloaded in the new pack. The Windows ZIP and 22-player embedded smoke test passed. Native Windows remains untested.

# Verification for 0.6.1

Targeted headless suites slots6, travel6 and retirement passed on Godot 4.7.2 Linux. The retirement test reopens round 24 in a fresh instance, checks the age guard, verifies world and ledger continuity and advances the manager independently. It also passed in a rendered 1080p run and from the extracted Windows pack under Linux Godot. ZIP integrity and the 22-player smoke test passed. Native Windows testing remains outstanding.

# Verification for 0.6.0

Godot 4.7.2 on Linux, Compatibility renderer. Run `tests/run.sh` with isolated user data and `python3 -B tools/test_world.py`. The 21 original and expanded Godot suites passed in the headless run. The added 22nd suite, archive6, passed separately in the packaged headless run. All four offline world data tests passed.

- Both modes created a second career at round one and reopened the first at round two. Cancelling player setup preserved the original. Checkpoints remained separate. Version 0.5.0 saves created at season two round five loaded in the extracted new pack, advanced and reloaded at round six.
- Nine schedules passed pair and round checks. A manager signed abroad and completed 38 rounds. A player moved to Borussia Dortmund, retained appearances and reloaded while the former league progressed. Tests counted 3,168 unique active IDs in the imported leagues and 648 in the fictional world.
- Ten fictional seasons covered 1,320 active league matches, 70 transfers and 99 replacements. All eight controlled crosses reached teammates with maximum landing error 0.237 m. The practice run completed seven of eight. Four moving receptions and four uncollected long switches passed.
- Menu inputs used synthetic controller events. The 22-player match, selection, partial minutes, AI, animation, camera, display settings, kit and save suites passed. The historical directory test checked accent-insensitive lookup, empty results and paging.
- Captured 43 PNGs at 1920×1080 and two 1280×720 recordings at 20 fps. Recordings use scripted input and fixed simulation steps. The exhibition sample was extended to 720 ticks after stoppages kept a shorter sample below four match minutes.
- Cloud Mesa llvmpipe software rendering with no VSync, 24 frames per preset at 1080p. Low, medium and high measured 11.60, 3.64 and 2.54 FPS, 159, 187 and 214 draw calls, and 2.168, 2.108 and 2.132 ms per simulation tick respectively. These are short cloud samples. Native Windows, physical controllers and the target GPU have not been tested.
- `tests/package.sh` checked PE32+ x64, embedded pack, ZIP integrity, extracted bytes, boot and 120 match ticks with 22 players under Linux Godot. The extracted pack also passed migration, directory, independent career and overseas transfer checks.

---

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
