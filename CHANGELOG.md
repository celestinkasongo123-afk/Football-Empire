# Changelog

## 0.7.0

Footballers
- Replaced the assembled body parts with one skinned athlete: real anatomy, 12 face shapes, draped shirts and shorts, boots, gloves and hands. Nearby and distant models share the same rig.
- Added nine haircuts, eight hair colours, six boots and six facial hair options to the creator. Older saves keep their look and older builds can still read the original fields.
- Kits carry a sponsor or national number, crest, names, numbers, side panels, hems and sock trim in six patterns. Cloth has its own lighting and moves at speed.
- Rebuilt running, striking, tackling, goalkeeping and celebration poses on the new rig.

Match
- Added a sweeping two-tier bowl with a floodlit roof edge, LED ribbons, a denser animated crowd, flags, mown stripes and grass blades. Each venue keeps its own shape.
- Added trees, a clubhouse, masts and equipment around the practice pitch.
- Reframed all live cameras lower and closer. Replays follow the players around the ball and hide anyone blocking the lens.
- New installs start at night. Saved settings are unchanged.
- Quick matches use the named squads of both clubs.

Interface
- Redrew every screen with one shared set of panels, tables, tiles, icons and button hints.
- Player portraits are rendered from the match model on cards, line-ups, reports and transfers.
- Added a goal card, a match timeline, two-team stat bars, a cup bracket, flags for national teams and a player of the match card.
- Q and E or the bumpers move between tabs on every page that has them.

## 0.6.9

- Synchronized background leagues before the new season opener and when loading an older opening-round save. Improved overseas offer details and scouting feedback.
- Varied overseas salary offers by available funds and squad needs. Contract previews show the weekly pay change.

## 0.6.8

- Added persistent club cup records to Player Career and a news item for winning a final. Shootout scores are separate from match goals.

## 0.6.7

- Animated shootouts in the match stadium and locked out repeat kicks during playback. Centre misses now read “Over”.

## 0.6.6

- Added extra time and playable directional shootouts for live club and international knockout ties. Penalty decisions are saved with the bracket.

## 0.6.5

- Added live senior international knockout matches, national colours and scoreboard codes for 40 countries. Saved international contributions now distinguish played fixtures.

## 0.6.4

- Added partial Wikidata squad overlays, 33 existing outfield career starts, a source history panel and match shirt conflict handling.
- Added adjustable match lengths, competition labels and spacing for AI support players.

## 0.6.3

- Added playable domestic and Champions League ties, dashboard shortcuts and upcoming pairings.
- Added four continental national tournaments, previous champions qualifying for the World Cup, senior call-ups and U18 friendlies.
- Added seven sourced badges.

## 0.6.2

- Added five leagues, six German club badges, persistent domestic and international knockout results and a cup browser.

## 0.6.1

- Fixed fresh loading of careers beyond round 22 in longer leagues.
- Added retirement into management at the current club with independent saves.

## 0.6.0

- Fixed career creation reopening the existing save. Added a paginated save picker and independent autosaves, backups and manual checkpoints in both modes.
- Added a persistent multi-league world, calendar-based simulation, overseas deals, imported fixtures and results, and a searchable historical player archive.
- Added matchday selection and substitute entry, off-ball requests, defensive coordination, loose touches and goalkeeper decisions.
- Updated stadiums, weather, spectators, body movement, faces and graphics controls.

## 0.5.0

- Added dedicated controller menu handling for A, B, D-pad and left stick. A stationary pointer no longer takes focus when a screen changes.
- Reworked pass travel time, rolling resistance, loft speed and targeting for moving receivers.
- Added 36 fictional club strips, six patterns, contrasting goalkeeper and change colours, shirt number contrast and 3D kit selection.
- Added selectable Crown, Solano and Alpine leagues for new careers and cross-league exhibitions. Existing saves default to the Crown League.

## 0.4.0

- Redesigned home, career, standings, player preview, matchday and in-game overlays. Added club crests, live dashboard data and consistent directional navigation.
- Added a formation view, attribute comparisons and persistent Manager Career swaps.
- Rebuilt player head geometry, hair, eyes, kits, hands, boots and limb profiles. Added a higher-detail portrait path.
- Reworked lofted flight, crossing decisions, runner movement and bounce losses. Added an eight-attempt Crossing Practice session.
- Added tests for aerial delivery, practice, screen navigation, player meshes and squad changes. Save format remains at version 3.

## 0.3.0

- Added a 2026/27 calendar, persistent player identities, training choices, three starting stages, outfield roles, transfers, contract extensions, club budgets and player development.
- Added event-based match reports, seasonal and lifetime rankings, league honours, records, milestones and news.
- Added tactical passing and shooting, aerial actions, shielding, slide tackles, bookings, dismissals, stoppage time and manager substitutions.
- Added matchday lineups, halftime summaries, six cameras, slow-motion replay, graphics settings, improved character animation, stadium detail and synthesized atmosphere.
- Added version 3 saves with migration, backup recovery, manual checkpoints and corruption checks.

## 0.2.0

- Added a player creator with a rotatable 3D preview, appearance options and three playing styles.
- Added season objectives, progression rewards, player and manager records and save migration.
- Improved defensive pressure, marking, keeper reactions, fouls, penalties and free kicks.
- Added pre-match stadium presentation, live pause statistics and in-match tactical changes.
- Detailed the kits, faces, boots, movement, stadium, signage and playing surface.
- Added reproducible ZIP packaging, an embedded-game smoke test and GitHub downloads.

## First playable build

- Created a Godot 4 Compatibility project with Windows x64 export preset, original procedural assets and automated tests.
- Added live 11v11 matches, two cameras, AI teammates and opponents, scoreboard, radar, stats and controls.
- Added Player and Manager careers, training, lineup selection, fictional league simulation, persistent saves and historical records.
- Added offside reception checks, frame rebounds, player naming, synthesized cues and fullscreen toggle.
- Isolated test saves, removed a leaking procedural sky resource on the cloud renderer and skipped audio playback on dummy devices.
