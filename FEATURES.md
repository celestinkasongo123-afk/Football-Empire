# Football Empire 0.5.0

## Menus and players

- D-pad and left stick move focus with delayed repeat. A activates the current choice, B goes back and Start pauses live play.
- Team selection previews the two kits in 3D. Each club has its own shirt colour, trim, shorts, socks and one of six patterns. Kit selection considers the opponent, away status and goalkeeper colours. The scoreboard, radar and substitutions use match colours.

- Three illustrated home tiles open Player Career, Kick Off and Manager Career. The top bar includes Crossing Practice, Controls, Settings and Exit. Career cards show the fixture, club crests, the created player's 3D portrait, ratings, news, table and season target.
- The squad pitch has eleven starter cards and seven reserves. Select a card and move focus to compare player attributes. Manager Career allows compatible starter and reserve swaps.
- The 3D player generator builds sculpted faces with eyelids, irises, eyebrows, lips, noses and hair. Models have tapered limbs, articulated joints, individual finger shapes, boots, trim and kit graphics. The creator uses denser geometry and two lights.

## Match day

- Passes lead a moving recipient using estimated travel time, velocity and, for the controlled player, acceleration towards the current input. Ground passes slow under rolling resistance. Long ground balls and lofts are range limited to 64 metres of intended delivery.

- From an attacking flank, L or X looks for an onside central target. With no runner, it falls back to a loft. Q + L or LB + X retains the lofted through ball. The flight solver anticipates gravity, drag and spin. Receivers run to the landing zone and the ball loses speed on the bounce.
- Crossing Practice gives eight opportunities with live defenders and a goalkeeper at four distances from the centre line on each wing. Each attempt starts with movement or a loft input. Retry from the results screen.

- Single-player exhibition, Player Career and Manager Career use 11v11 play on a 105 × 68 metre pitch. The game includes matchday presentation, starting lineups, two compressed halves, added time, halftime stats, score, radar, stamina and a full-time report.
- Movement includes acceleration, fatigue, sprint, shielding, jockeying, first-touch reception and attribute-based speed. On the ball use directional, driven, lofted and through passes, normal, power, chip and finesse shots, headers and volleys. Call for a pass when a teammate has possession.
- Flight integrates gravity, drag, lateral spin, bounce, ground resistance and post or bar rebounds. Passing and shooting error consider marking pressure, facing, fatigue, attributes and foot preference.
- AI uses team shape, pressure, runs into space, overlapping fullbacks, turnover response, lane coverage and late score adjustments. Keepers track shots, close space, catch and parry. Defenders tackle standing or sliding.
- Rules include goals, own goals, throw-ins, goal kicks, corners, offside on reception, fouls, free kicks, penalty placement, cautions and second-yellow dismissals. See BUGS.md for simplifications.
- Live reports include individual ratings, goals, assists, shots, shots on target, pass accuracy, tackles, interceptions, expected goals and assists and metres covered. The timeline records goals, cards and substitutions.
- Six adjustable live cameras and a six-second slow-motion replay buffer with three replay angles. Replays restore the field, score and camera without replaying simulation events.
- Procedural kit details, body scaling, articulated locomotion, head and foot movement, tackling, goalkeeping, aerial actions and celebrations. Stadium details include changing crowd density, dugouts, technical areas, roof trusses, skyline, pitch markings, nets and floodlights. Crowd sound responds to play. Menu, step, ball, whistle, post and save cues are synthesized.
- Graphics, volume, fullscreen, frame cap and camera zoom settings persist. Keyboard, mouse menus and Xbox-layout mappings are available.

## Careers and league

- Start at 16, 18 or 25. Select AM, ST, LW, RW, CM, DM, CB, LB or RB. Position affects the formation slot, starting attributes, statistical targets and rating or award criteria. Customize name, birthplace, nation, preferred foot, build, shirt, skin, face, hair, boots, accessories, celebration and playing style. Preview the player in 3D.
- Train once per round with balanced, finishing, passing, pace or recovery sessions. Growth uses age, performance, fitness and potential. Form and manager trust respond to performance. Older players decline.
- Permanent transfer offers in rounds 1–3 and 12–14, fees and club budgets, wages and bonuses, contract extensions, player swaps, AI recruitment, standings prize money and a transfer log. Moving changes teammates and the next opponent.
- Manager Career uses the same simulation, tactical settings, team training and starting XI selection. Up to five live changes split playing time and contributions in the league ledger.
- Choose any of 36 clubs across three fictional leagues. Each career simulates 12 clubs, 216 roster places, a dated double round robin of 22 rounds, simulation, results, standings, season targets, title rewards, AI retirements and replacements with new IDs.
- Career and seasonal records, scoring streaks, milestone news and leaderboards filterable by position. Each season has five award categories with shortlists and a champions presentation.
- Separate Player and Manager autosaves with manual checkpoints, backups, checksum checks, restore actions, and migration of earlier careers.
